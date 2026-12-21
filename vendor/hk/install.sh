#!/usr/bin/env bash
# Vendor the pinned hk binary into this repository (vendor/hk/bin/hk).
#
# Usage:
#   vendor/hk/install.sh
#         fetch and verify the pinned binary only (idempotent: skips the
#         download when vendor/hk/bin/hk already reports the pinned version)
#   vendor/hk/install.sh --install-hooks
#         additionally wire hk as this repo's git hooks: removes legacy
#         .git/hooks symlinks to ../../.hooks/<hook> (the .hooks/<hook>
#         scripts themselves stay in place, untouched), then runs
#         `hk install` per-repo — never --global, never --force, and global
#         git config is only ever read, never written
#   vendor/hk/install.sh --help
#
# The pin (version, tarball url, sha256) lives in vendor/hk/manifest.toml and
# is read with python3 tomllib. The binary lands in vendor/hk/bin/, which is
# git-ignored: manifest + installer are the tracked source of truth, the
# binary is rebuilt per-machine. No hk source is ever cloned.

set -euo pipefail

log() { printf '\033[1;34mLOG\033[0m %s\n' "$*" >&2; }
ok() { printf '\033[1;32mOK\033[0m %s\n' "$*" >&2; }
warn() { printf '\033[1;33mWARN\033[0m %s\n' "$*" >&2; }
err() { printf '\033[1;31mERR\033[0m %s\n' "$*" >&2; }

usage() {
	printf 'usage: vendor/hk/install.sh [--install-hooks]\n'
	printf '  (no args)         vendor the pinned hk binary to vendor/hk/bin/hk\n'
	printf '  --install-hooks   also wire hk as this repo git hooks (per-repo)\n'
}

tmpdir=""
cleanup() {
	if [[ -n "$tmpdir" ]]; then
		rm -rf "$tmpdir"
	fi
}
trap cleanup EXIT

install_binary() {
	log "downloading $name $version ($asset)"
	tmpdir="$(mktemp -d "${TMPDIR:-/tmp}/hk-install.XXXXXXXX")"
	if ! curl -fsSL --retry 3 -o "$tmpdir/$asset" "$url"; then
		err "download failed: $url"
		exit 1
	fi
	log "verifying sha256 of $asset"
	local actual=""
	if command -v shasum >/dev/null 2>&1; then
		actual="$(shasum -a 256 "$tmpdir/$asset" | awk '{print $1}')" || {
			err "sha256 computation failed"; exit 1
		}
	elif command -v sha256sum >/dev/null 2>&1; then
		actual="$(sha256sum "$tmpdir/$asset" | awk '{print $1}')" || {
			err "sha256 computation failed"; exit 1
		}
	else
		err "no sha256 tool found (need shasum or sha256sum)"
		exit 1
	fi
	if [[ "$actual" != "$sha256" ]]; then
		err "sha256 mismatch for $asset — nothing installed"
		err "  expected: $sha256"
		err "  actual:   $actual"
		exit 1
	fi
	mkdir -p "$tmpdir/extract"
	if ! tar -xzf "$tmpdir/$asset" -C "$tmpdir/extract"; then
		err "failed to extract $asset"
		exit 1
	fi
	local src=""
	while IFS= read -r -d '' candidate; do
		src="$candidate"
		break
	done < <(find "$tmpdir/extract" -type f -name "$binary" -print0)
	if [[ -z "$src" ]]; then
		err "no '$binary' binary found inside $asset"
		exit 1
	fi
	mkdir -p "$INSTALL_DIR"
	local staged=""
	staged="$INSTALL_DIR/.hk.$$.tmp"
	if ! install -m 0755 "$src" "$staged"; then
		err "failed to stage $binary into $INSTALL_DIR"
		exit 1
	fi
	mv -f "$staged" "$HK_BIN"
	local ver=""
	ver="$("$HK_BIN" --version 2>&1 || true)"
	case "$ver" in
	*"$version"*) ok "vendored $name $version: $HK_BIN" ;;
	*)
		err "installed binary does not report version $version: $ver"
		exit 1
		;;
	esac
}

install_hooks_in_repo() {
	local git_dir=""
	if ! git_dir="$(git -C "$REPO_ROOT" rev-parse --absolute-git-dir 2>/dev/null)"; then
		err "$REPO_ROOT is not a git repository — cannot wire hooks"
		exit 1
	fi
	local hooks_dir=""
	hooks_dir="$git_dir/hooks"
	local global_hooks_path=""
	global_hooks_path="$(git config --global core.hooksPath 2>/dev/null || true)"
	if [[ -n "$global_hooks_path" ]]; then
		warn "global core.hooksPath is set ($global_hooks_path); git may look for hooks there instead of this repo — per-repo hook.<name>.command entries are unaffected"
	fi
	# Two phases: validate every hook target first, change nothing on any
	# refusal; only then remove legacy symlinks and run hk install.
	local conflict=0
	local to_remove=()
	local hook hook_path target resolved
	for hook in pre-commit pre-push; do
		hook_path="$hooks_dir/$hook"
		if [[ -L "$hook_path" ]]; then
			target="$(readlink "$hook_path")"
			resolved="$(if cd "$hooks_dir" && cd "$target" 2>/dev/null; then pwd; fi)"
			if [[ "$target" == "../../.hooks/$hook" || "$resolved" == "$REPO_ROOT/.hooks/$hook" ]]; then
				to_remove+=("$hook_path")
			else
				err "refusing: $hook_path is a symlink to '$target', which is not the legacy .hooks/$hook"
				conflict=1
			fi
		elif [[ -e "$hook_path" ]]; then
			# Heuristic: a file mentioning hk is treated as an hk-generated shim
			# and left for `hk install` to handle or refuse on its own terms; a
			# file with no hk reference is assumed to be a hand-written hook.
			if grep -q hk "$hook_path" 2>/dev/null; then
				log "$hook_path looks like an hk shim; hk install will handle it"
			else
				err "refusing: $hook_path is a non-hk hook file; rename or remove it, then re-run"
				conflict=1
			fi
		fi
	done
	if [[ "$conflict" -ne 0 ]]; then
		err "hooks left untouched; nothing changed"
		exit 1
	fi
	local p=""
	for p in ${to_remove[@]+"${to_remove[@]}"}; do
		rm -- "$p"
		ok "removed legacy hook symlink: $p (the .hooks/ script itself is untouched)"
	done
	log "running per-repo hk install"
	if ! (cd "$REPO_ROOT" && "$HK_BIN" install); then
		err "hk install failed; inspect with: git config --local --get-regexp '^hook\\.'"
		exit 1
	fi
	ok "hk hooks installed (legacy .hooks/pre-commit and .hooks/pre-push scripts remain in-tree, untouched)"
	log "local hook config:"
	git -C "$REPO_ROOT" config --local --get-regexp '^hook\.' || warn "no local hook.* config reported"
}

# --- main --------------------------------------------------------------------

if [[ $# -gt 1 ]]; then
	err "too many arguments: $*"
	usage >&2
	exit 2
fi

install_hooks=false
case "${1:-}" in
"") ;;
--install-hooks) install_hooks=true ;;
-h | --help)
	usage
	exit 0
	;;
*)
	err "unknown argument: ${1:-}"
	usage >&2
	exit 2
	;;
esac

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || true)"
if [[ -z "$REPO_ROOT" ]]; then
	REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
fi

MANIFEST="$REPO_ROOT/vendor/hk/manifest.toml"
if [[ ! -f "$MANIFEST" ]]; then
	err "manifest not found: $MANIFEST"
	err "run this script from a checkout that contains vendor/hk/manifest.toml"
	exit 1
fi
if ! command -v python3 >/dev/null 2>&1; then
	err "python3 is required to parse $MANIFEST"
	exit 1
fi

manifest_fields=""
if ! manifest_fields="$(python3 - "$MANIFEST" <<'PY'
import sys
import tomllib

with open(sys.argv[1], "rb") as fh:
    data = tomllib.load(fh)
required = ("name", "version", "target", "asset", "url", "sha256", "binary")
missing = [key for key in required if not isinstance(data.get(key), str) or not data[key]]
if missing:
    sys.exit("manifest missing fields: " + ", ".join(missing))
for key in required:
    print(key + "\t" + data[key])
PY
)"; then
	err "failed to parse manifest: $MANIFEST"
	exit 1
fi

name=""
version=""
target=""
asset=""
url=""
sha256=""
binary=""
while IFS=$'\t' read -r key value; do
	case "$key" in
	name) name="$value" ;;
	version) version="$value" ;;
	target) target="$value" ;;
	asset) asset="$value" ;;
	url) url="$value" ;;
	sha256) sha256="$value" ;;
	binary) binary="$value" ;;
	esac
done <<<"$manifest_fields"

os="$(uname -s)"
arch="$(uname -m)"
host_target=""
case "${os}-${arch}" in
Darwin-arm64) host_target="aarch64-apple-darwin" ;;
Darwin-x86_64) host_target="x86_64-apple-darwin" ;;
Linux-aarch64) host_target="aarch64-unknown-linux-gnu" ;;
Linux-x86_64) host_target="x86_64-unknown-linux-gnu" ;;
esac
if [[ -z "$host_target" || "$host_target" != "$target" ]]; then
	err "host $os/$arch does not match the manifest target"
	err "  manifest expects: $target"
	err "  this host maps to: ${host_target:-<unsupported>}"
	exit 1
fi

INSTALL_DIR="$REPO_ROOT/vendor/hk/bin"
HK_BIN="$INSTALL_DIR/$binary"
if [[ -x "$HK_BIN" ]]; then
	existing_ver="$("$HK_BIN" --version 2>/dev/null || true)"
	case "$existing_ver" in
	*"$version"*)
		ok "$name $version already vendored: $HK_BIN"
		;;
	*)
		warn "vendored binary reports '${existing_ver:-no version}'; re-installing $version"
		install_binary
		;;
	esac
else
	install_binary
fi

if [[ "$install_hooks" == true ]]; then
	install_hooks_in_repo
fi
