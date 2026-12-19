#!/usr/bin/env bash
# update.sh - keep your crDroid build up to date.
#   bash scripts/update.sh                  check: compare your source tree with GitHub (changes nothing)
#   bash scripts/update.sh build            if something is new: sync -> prepare -> build -> publish (run in tmux!)
#   bash scripts/update.sh build --force    build even if nothing is new
# Exit code of "check": 0 = nothing new, 10 = updates available, 1 = error.
# "publish" only runs if OTA_URL and OTA_UPLOAD are set in config.env.
set -uo pipefail
. "$(dirname "$0")/lib.sh"
init_log update
MODE=check; FORCE=0
for a in "$@"; do case $a in check|build) MODE=$a ;; --force) FORCE=1 ;; *) echo "Unknown option: $a"; exit 1 ;; esac; done
need_src

# Sources to watch:  path in tree | GitHub repository | branch
# 1) fixed crDroid repositories (all other crDroid changes come with a manifest update)
WATCH="
.repo/manifests|crdroidandroid/android|$CRDROID_BRANCH
vendor/lineage|crdroidandroid/android_vendor_crdroid|$CRDROID_BRANCH
build/make|crdroidandroid/android_build|$CRDROID_BRANCH
frameworks/base|crdroidandroid/android_frameworks_base|$CRDROID_BRANCH
packages/apps/Settings|crdroidandroid/android_packages_apps_Settings|$CRDROID_BRANCH
packages/apps/Updater|crdroidandroid/android_packages_apps_Updater|$CRDROID_BRANCH
"
# 2) every GitHub project of our local manifest (device tree, kernel, kernel modules, MediaTek, Xiaomi).
#    Without revision: $LINEAGE_BRANCH. Projects pinned to a commit never change and are skipped.
WATCH+=$(python3 -I - "$MANIFEST" "$LINEAGE_BRANCH" <<'PY'
import re, sys, xml.etree.ElementTree as ET
for p in ET.parse(sys.argv[1]).getroot().iter("project"):
    if p.get("remote") != "github": continue
    rev = p.get("revision", sys.argv[2])
    if re.fullmatch(r"[0-9a-f]{40}", rev): continue
    print(f'{p.get("path")}|{p.get("name")}|{rev.removeprefix("refs/heads/")}')
PY
)

check() {  # sets NEW = number of sources with new commits
  NEW=0
  local path repo branch here there
  while IFS='|' read -r path repo branch; do
    [ -n "$path" ] || continue
    if [ "$path" = .repo/manifests ]; then here=$(git -C "$SRC/$path" rev-parse -q --verify HEAD 2>/dev/null)
    else
      # synced upstream state without our patches (set by repo); HEAD as fallback
      here=$(git -C "$SRC/$path" rev-parse -q --verify "refs/remotes/m/$CRDROID_BRANCH" 2>/dev/null \
             || git -C "$SRC/$path" rev-parse -q --verify HEAD 2>/dev/null)
    fi
    there=$(GIT_TERMINAL_PROMPT=0 git ls-remote "https://github.com/$repo" "refs/heads/$branch" 2>/dev/null | cut -f1)
    if [ -z "$there" ]; then log "  ?    $path: $repo not reachable"; continue; fi
    if [ "$here" = "$there" ]; then log "  =    $path"
    else
      NEW=$((NEW+1))
      if [ -n "$here" ]; then log "  NEW  $path: https://github.com/$repo/compare/${here:0:12}...${there:0:12}"
      else log "  NEW  $path (local state unknown): https://github.com/$repo/commits/$branch"; fi
    fi
  done <<< "$WATCH"
  local vl vo
  vl=$(sed -n 's/^CR_VERSION := //p' "$SRC/vendor/lineage/config/version.mk" 2>/dev/null)
  vo=$(curl -fsSL "https://raw.githubusercontent.com/crdroidandroid/android_vendor_crdroid/$CRDROID_BRANCH/config/version.mk" 2>/dev/null | sed -n 's/^CR_VERSION := //p')
  log "  crDroid version: local ${vl:-?}, GitHub ${vo:-?}$( [ -n "$vl" ] && [ -n "$vo" ] && [ "$vl" != "$vo" ] && echo '  <- NEW VERSION')"
}

log "=== update ($MODE) ==="
[ -f "$KNOWN_GOOD_MARK" ] && log "note: the tree is pinned to known-good state $(cat "$KNOWN_GOOD_MARK"); 'build' switches to the latest state"
log "comparing $SRC with GitHub ..."
check
if [ "$MODE" = check ]; then
  if [ "$NEW" = 0 ]; then log "Nothing new."; exit 0; fi
  log "$NEW source(s) with new commits. Build with:  bash scripts/update.sh build   (inside tmux)"
  exit 10
fi
if [ "$NEW" = 0 ] && [ $FORCE = 0 ] && [ ! -f "$KNOWN_GOOD_MARK" ]; then log "Nothing new - no build (use --force to build anyway)."; exit 0; fi

# ---------- 1) sync ----------
bash "$CCB_SCRIPTS/04-sync.sh" || die "sync failed - see $LOG_DIR/04-sync.log"
log "check after the sync:"
check
[ "$NEW" = 0 ] || warn "$NEW source(s) still differ after the sync - the build continues."

# ---------- 2) prepare, 3) build ----------
bash "$CCB_SCRIPTS/06-prepare.sh" || die "prepare failed (does a patch no longer apply?) - see $LOG_DIR/06-prepare.log.
       Building a tested state instead:  bash scripts/04-sync.sh --known-good <tag>  (tags: git tag -l)"
bash "$CCB_SCRIPTS/07-build.sh" || die "build failed - see $LOG_DIR/07-build.log"

# ---------- 4) publish ----------
if [ -n "$OTA_URL" ] && [ -n "$OTA_UPLOAD" ]; then
  bash "$CCB_SCRIPTS/08-publish.sh" || die "publish failed - see $LOG_DIR/08-publish.log"
  log "=== DONE: new build on your OTA server - on the phone: Updater -> check for updates ==="
else
  log "=== DONE: new build in $BUILDS_DIR (no OTA server configured - flash it manually, docs/flash.md) ==="
fi
