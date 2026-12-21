// ai-journal plugin: keep a contemporaneous record of user thoughts in ai-journal.
// The prompt hook journals each user message at once via `ai-journal opencode-prompt`;
// when a session goes idle the turn context is flushed via `ai-journal opencode-turn`.
// Every hook/handler is defensive: errors are logged, never thrown.
import { spawn, spawnSync } from "node:child_process";
import { homedir } from "node:os";
import * as fs from "node:fs";
import * as path from "node:path";

const STATE_FILE = path.join(homedir(), ".local/state/ai-journal/opencode-plugin-state.json");
const DEDUPE_MS = 2000;
const MAX_IDS = 300;
// The journal binary's summarizer spawns standalone opencode servers with
// AI_JOURNAL_CHILD=1 in their environment; those servers are fresh processes
// that inherit it, so any process carrying the variable must never journal.
// Their prompts are recognizable by the dispatch prefix the summarizer builds.
const CHILD_ENV = "AI_JOURNAL_CHILD";
const CONTEXT_MARKER = "USER MESSAGE (context only):";
// Top-level sessions run the primary agents; these names only ever identify
// subagent children. Skipped only when the agent field is present.
const SUBAGENT_AGENTS = new Set(["explore", "fast", "medium", "heavy", "general"]);

const isJournalChild = () => Boolean(process.env[CHILD_ENV]);
const isSummarizerText = (text) =>
  typeof text === "string" && text.startsWith(CONTEXT_MARKER);
const isChildSession = (session) => {
  if (!session || typeof session !== "object") return false;
  const parent = session.parentID ?? session.parentId ?? session.parent?.id;
  return typeof parent === "string" && parent.length > 0;
};
const isSubagentSession = (session) => {
  const agent = session?.agent;
  return typeof agent === "string" && SUBAGENT_AGENTS.has(agent.toLowerCase());
};
// A session we never journal: a child of another session, or one running a
// subagent-only agent.
const skipSession = (session) => isChildSession(session) || isSubagentSession(session);

export default {
  id: "ai-journal",
  async setup(ctx) {
    // A standalone summarizer server inherits AI_JOURNAL_CHILD=1 from the
    // journal binary: install no hooks and subscribe to nothing at all.
    if (isJournalChild()) return () => {};
    const bin =
      ctx?.options?.journalBin || ctx?.options?.journal || path.join(homedir(), ".local/bin/ai-journal");

    // Synchronous variant for the idle flush: the one-shot CLI may exit
    // milliseconds later, so wait for the journal write to land.
    function spawnJournalSync(mode, payload) {
      try {
        const input = Array.isArray(payload)
          ? payload.map((r) => JSON.stringify(r)).join("\n") + "\n"
          : JSON.stringify(payload);
        const r = spawnSync(bin, [mode], { input: input, timeout: 15000 });
        if (r.error) {
          console.error("[ai-journal] sync spawn failed:", String(r.error.message || r.error));
        } else if (r.status !== 0) {
          console.error("[ai-journal] sync exit", r.status, String(r.stderr || "").slice(0, 500));
        }
      } catch (err) {
        console.error("[ai-journal] spawnJournalSync failed:", String(err));
      }
    }
    // the journal binary's stdin. EPIPE and spawn errors are logged, never thrown.
    function spawnJournal(mode, payload) {
      try {
        const child = spawn(bin, [mode], { stdio: ["pipe", "ignore", "pipe"], detached: false });
        let stderr = "";
        if (child.stderr) {
          child.stderr.on("data", (d) => {
            stderr += String(d);
          });
          child.stderr.on("error", () => {});
        }
        child.on("error", (err) => {
          console.error("[ai-journal] spawn failed:", String(err && err.message ? err.message : err));
        });
        child.on("close", (code) => {
          if (code !== 0) console.error("[ai-journal] exit", code, stderr.slice(0, 500));
        });
        if (child.stdin) {
          child.stdin.on("error", () => {});
          const body = Array.isArray(payload)
            ? payload.map((r) => JSON.stringify(r)).join("\n") + "\n"
            : JSON.stringify(payload);
          try {
            child.stdin.write(body);
          } catch (err) {
            console.error("[ai-journal] stdin write failed:", String(err));
          }
          try {
            child.stdin.end();
          } catch (err) {
            console.error("[ai-journal] stdin end failed:", String(err));
          }
        }
      } catch (err) {
        console.error("[ai-journal] spawnJournal failed:", String(err));
      }
    }

    // Persisted seen-ids so restarts never re-journal history. Loaded once here.
    const seen = new Map();
    try {
      const raw = fs.readFileSync(STATE_FILE, "utf8");
      const obj = JSON.parse(raw);
      if (obj && typeof obj === "object") {
        for (const k of Object.keys(obj)) {
          if (Array.isArray(obj[k])) seen.set(k, new Set(obj[k].filter((v) => typeof v === "string")));
        }
      }
    } catch {
      // No state yet; start empty.
    }
    function persist() {
      try {
        const obj = {};
        for (const [k, v] of seen) obj[k] = Array.from(v).slice(-MAX_IDS);
        fs.mkdirSync(path.dirname(STATE_FILE), { recursive: true });
        fs.writeFileSync(STATE_FILE, JSON.stringify(obj));
      } catch (err) {
        console.error("[ai-journal] persist failed:", String(err));
      }
    }

    // Session lookup with a cache populated only by successful fetches, so a
    // failed or missing lookup is retried on the next event instead of
    // sticking as a cached null.
    const sessionCache = new Map();
    async function getSession(sessionID) {
      try {
        if (sessionCache.has(sessionID)) return sessionCache.get(sessionID);
        const raw = await ctx.session.get({ sessionID });
        // Shape varies across versions: the session may be wrapped in a
        // {session: {...}} envelope.
        const s = raw?.session ?? raw ?? null;
        if (s && typeof s === "object") sessionCache.set(sessionID, s);
        return s;
      } catch {
        return null;
      }
    }

    function markSeen(sessionID, ids) {
      if (!ids.length) return;
      let set = seen.get(sessionID);
      if (!set) {
        set = new Set();
        seen.set(sessionID, set);
      }
      const before = set.size;
      for (const id of ids) set.add(id);
      if (set.size !== before) persist();
    }

    async function flush(sessionID) {
      try {
        if (isJournalChild()) return; // summarizer child: never journal
        if (!sessionID) return;
        const session = await getSession(sessionID);
        if (skipSession(session)) return; // child/subagent session: skip
        try {
          // The event stream is server-wide: only flush sessions that belong
          // to this instance. Skip only when both directory and project are
          // known and both mismatch (worktree-safe); unknown means allow.
          const locDir = ctx?.location?.directory;
          const locProj = ctx?.location?.project?.id;
          if (
            session?.directory && locDir && session.directory !== locDir &&
            session?.projectID && locProj && session.projectID !== locProj
          ) return;
        } catch {}
        let result = null;
        try {
          result = await ctx.session.context({ sessionID });
        } catch (err) {
          console.error("[ai-journal] context failed:", String(err));
          return;
        }
        const items = Array.isArray(result) ? result : result?.messages || result?.items || [];
        if (!items.length) return; // nothing to mark; try again next idle
        const norm = items.map((item) => {
          // session.context shapes vary across versions: info may be the item
          // itself or nested under info/message; role/id/time/parts likewise.
          const info = item?.info ?? item?.message ?? item;
          const role = info?.role ?? item?.role ?? item?.message?.role ??
            ((info?.type === "user" || info?.type === "assistant") ? info.type :
             (item?.type === "user" || item?.type === "assistant") ? item.type : undefined);
          const id = info?.id ?? item?.id;
          const created = info?.time?.created ?? item?.time?.created;
          const parts = item?.parts ?? info?.parts ?? item?.message?.parts ?? [];
          return { item, info, role, id, created, parts };
        });
        if (norm.every((n) => typeof n.created === "number")) {
          norm.sort((a, b) => a.created - b.created);
        }
        const ids = norm.map((n) => (typeof n.id === "string" ? n.id : null));
        // Merge persisted seen-ids (other processes may have flushed since).
        try {
          const raw = fs.readFileSync(STATE_FILE, "utf8");
          const obj = JSON.parse(raw);
          if (obj && typeof obj === "object" && Array.isArray(obj[sessionID])) {
            let set = seen.get(sessionID);
            if (!set) {
              set = new Set();
              seen.set(sessionID, set);
            }
            for (const v of obj[sessionID]) if (typeof v === "string") set.add(v);
          }
        } catch {}
        const seenSet = seen.get(sessionID) || new Set();
        const firstTime = !seen.has(sessionID);
        // On first sight of a session (e.g. after install/restart), never dump
        // history: only consider items from the last user message onward.
        let startIdx = 0;
        if (firstTime) {
          startIdx = norm.length;
          for (let i = norm.length - 1; i >= 0; i--) {
            if (norm[i].role === "user") {
              startIdx = i;
              break;
            }
          }
        }
        const skippedIds = [];
        for (let i = 0; i < startIdx; i++) {
          if (ids[i] && !seenSet.has(ids[i])) skippedIds.push(ids[i]);
        }
        const records = [];
        const recordIds = [];
        for (let i = startIdx; i < norm.length; i++) {
          const { info, parts, role, created } = norm[i];
          const id = ids[i];
          if (id && seenSet.has(id)) continue; // already journaled by an earlier flush
          if (role !== "user" && role !== "assistant") {
            if (id) skippedIds.push(id);
            continue;
          }
          if (
            role === "assistant" &&
            (info?.summary === true ||
              ["title", "summary", "compaction"].includes(
                String(info?.agent ?? norm[i].item?.agent ?? "").toLowerCase()
              ))
          ) {
            if (id) skippedIds.push(id); // aux reply: mark seen, don't send
            continue;
          }
          const list = Array.isArray(parts) ? parts : [];
          let text = list
            .filter(
              (p) =>
                p?.type === "text" &&
                !p?.synthetic &&
                !p?.ignored &&
                typeof p?.text === "string" &&
                p.text.trim()
            )
            .map((p) => p.text)
            .join("\n\n");
          if (!text && role === "user") {
            const dt = typeof info?.text === "string" ? info.text : item?.text;
            if (typeof dt === "string" && dt.trim()) text = dt;
          }
          if (!text && role === "assistant" && id) {
            text = takeCachedText(sessionID, id); // fallback: parts from events
          }
          if (!text) {
            if (id) skippedIds.push(id);
            continue;
          }
          if (role === "user" && isSummarizerText(text)) {
            if (id) skippedIds.push(id); // summarizer dispatch text: mark seen, don't send
            continue;
          }
          const rec = {
            sessionID,
            cwd: session?.directory || info?.path?.cwd || norm[i].item?.cwd || ctx?.location?.directory || "",
            role,
            text,
          };
          try {
            if (typeof created === "number") {
              rec.ts = new Date(created).toISOString();
            }
          } catch {
            // Leave ts out; ai-journal defaults it.
          }
          records.push(rec);
          if (id) recordIds.push(id);
          // Items without an id are sent but cannot be persisted as seen.
        }
        if (records.length) spawnJournalSync("opencode-turn", records);
        markSeen(sessionID, skippedIds.concat(recordIds));
        try {
          const m = partCache.get(sessionID);
          if (m) for (const mid of skippedIds.concat(recordIds)) m.delete(mid);
        } catch {}
      } catch (err) {
        console.error("[ai-journal] flush failed:", String(err));
      }
    }

    // Prompt hook: journal the user's message the moment it is sent.
    const recentPrompts = new Map();
    try {
      await ctx.session.hook("prompt", async (event) => {
        try {
          if (isJournalChild()) return; // summarizer child: never journal
          const sessionID = event?.sessionID;
          const text = event?.prompt?.text ?? event?.text;
          if (!sessionID || typeof text !== "string" || !text.trim()) return;
          if (isSummarizerText(text)) return; // dispatch-shaped prompt: skip
          const session = await getSession(sessionID);
          if (skipSession(session)) return; // child/subagent session: skip
          const key = sessionID + "\n" + text;
          const now = Date.now();
          for (const [k, ts] of recentPrompts) {
            if (now - ts > DEDUPE_MS) recentPrompts.delete(k);
          }
          if (recentPrompts.has(key)) return;
          recentPrompts.set(key, now);
          spawnJournal("opencode-prompt", {
            sessionID,
            cwd: session?.directory || ctx?.location?.directory || "",
            text,
          });
        } catch (err) {
          console.error("[ai-journal] prompt hook failed:", String(err));
        }
      });
    } catch (err) {
      console.error("[ai-journal] prompt hook unavailable:", String(err));
    }

    // Fallback text accumulation: session.context() messages carry no parts,
    // so harvest assistant text from part-level events. Bounded per session,
    // cleared for a session after each flush. Last snapshot wins per part.
    const partCache = new Map();
    function cachePartText(sessionID, messageID, partID, text) {
      try {
        if (!sessionID || !messageID || typeof text !== "string" || !text.trim()) return;
        let m = partCache.get(sessionID);
        if (!m) {
          if (partCache.size > 50) return;
          m = new Map();
          partCache.set(sessionID, m);
        }
        let e = m.get(messageID);
        if (!e) {
          if (m.size > 200) return;
          e = { byPart: new Map() };
          m.set(messageID, e);
        }
        e.byPart.set(partID || "text", text);
      } catch {}
    }
    function takeCachedText(sessionID, messageID) {
      try {
        const m = partCache.get(sessionID);
        if (!m) return "";
        const e = m.get(messageID);
        if (!e) return "";
        return Array.from(e.byPart.values()).join("\n\n");
      } catch {
        return "";
      }
    }

    // Flush turns whenever a session goes idle. Unknown type names are ignored
    // by the runtime, so listing candidates is safe.
    const controller = new AbortController();
    try {
      if (ctx?.event?.subscribe) {
        const signal = controller.signal;
        void (async () => {
          try {
            for await (const event of ctx.event.subscribe({
              signal,
              types: [
                "session.idle",
                "session.execution.succeeded",
                "session.status",
                "message.updated",
                "message.part.updated",
                "message.part.created",
                "session.text.ended",
                "session.message.content.updated",
                "part.updated",
                "part.created",
              ],
            })) {
              try {
                const data = event?.data ?? event?.properties ?? event;
                const sid = data?.sessionID ?? event?.sessionID;
                const mid = data?.assistantMessageID ?? data?.messageID ?? data?.message?.id ?? data?.part?.messageID ?? event?.messageID;
                // Shape 1: session.text.ended carries the text directly (string
                // or a part-like object with a .text field).
                if (mid) {
                  const t0 = data?.text;
                  const t1 =
                    typeof t0 === "string" ? t0 : t0 && typeof t0.text === "string" ? t0.text : null;
                  if (t1 && t1.trim()) {
                    cachePartText(sid, mid, data?.ordinal ?? data?.part?.id, t1);
                  }
                }
                const part = data?.part ?? data?.message?.part ?? (data?.type === "text" ? data : null);
                if (part && (part.type === "text" || part?.part?.type === "text")) {
                  const p = part.type === "text" ? part : part.part;
                  const pmid = mid ?? p?.messageID ?? p?.message?.id;
                  cachePartText(sid, pmid, p?.id, p?.text);
                }
                if (event?.type === "session.status" && data?.status?.type && data.status.type !== "idle") {
                  continue;
                }
                if (sid) await flush(sid);
              } catch (err) {
                console.error("[ai-journal] event handler failed:", String(err));
              }
            }
          } catch (err) {
            if (!signal.aborted) console.error("[ai-journal] event loop failed:", String(err));
          }
        })();
      }
    } catch (err) {
      console.error("[ai-journal] event subscribe failed:", String(err));
    }

    return () => {
      try {
        controller.abort();
      } catch {
        // Ignore cleanup errors.
      }
    };
  },
};
