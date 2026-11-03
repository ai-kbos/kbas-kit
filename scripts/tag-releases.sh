#!/usr/bin/env bash
# Create annotated release tags for aisdlc.
# Usage: ./scripts/tag-releases.sh [--push] [--fix-wrong]
#
# History: this repo was extracted with a single initial commit. Tags v1.0.0–v1.2.0
# are retroactive markers on that commit (documented in ROLLOUT.md §12).
# v1.3.0+ tags the commit where repo-root VERSION first matched that release (see
# `git log -- VERSION`). v2.4.0 has no distinct commit (shipped with 2.5.0 in one bump).

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PUSH=""
FIX_WRONG=false
for arg in "$@"; do
  case "$arg" in
    --push) PUSH=1 ;;
    --fix-wrong) FIX_WRONG=true ;;
    *) echo "Unknown arg: $arg" >&2; exit 1 ;;
  esac
done

INITIAL_COMMIT="$(git -C "$ROOT" rev-list --max-parents=0 HEAD)"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
HEAD="$(git -C "$ROOT" rev-parse HEAD)"

tag_commit() {
  local tag="$1"
  git -C "$ROOT" rev-parse --verify "${tag}^{commit}" 2>/dev/null || return 0
}

tag_if_missing() {
  local tag="$1" commit="$2" message="$3"
  local existing_commit
  existing_commit="$(tag_commit "$tag")"
  if [[ -n "$existing_commit" ]]; then
    if [[ "$existing_commit" == "$commit" ]]; then
      echo "ok    : $tag → $commit"
      return
    fi
    if [[ "$FIX_WRONG" == true ]]; then
      git -C "$ROOT" tag -d "$tag" >/dev/null 2>&1 || true
      echo "moved : deleted $tag (was $existing_commit)"
    else
      echo "warn  : $tag → $existing_commit (expected $commit; re-run with --fix-wrong)"
      return
    fi
  fi
  git -C "$ROOT" tag -a "$tag" "$commit" -m "$message"
  echo "created: $tag → $commit"
}

echo "Initial commit: $INITIAL_COMMIT"
echo "HEAD:           $HEAD"
echo "VERSION file:   $VERSION"
echo ""

tag_if_missing "v1.0.0" "$INITIAL_COMMIT" "Release 1.0.0 — initial meta-skills, 9 role skills, question bank (retroactive tag on extracted repo history)."
tag_if_missing "v1.1.0" "$INITIAL_COMMIT" "Release 1.1.0 — full SDLC actor set, waivers, role packs (retroactive tag on extracted repo history)."
tag_if_missing "v1.2.0" "$INITIAL_COMMIT" "Release 1.2.0 — artifact ids, versioning, counters.json (retroactive tag on extracted repo history)."

echo "Backfill from VERSION history:"
while IFS= read -r commit; do
  [[ -z "$commit" ]] && continue
  ver="$(tr -d '[:space:]' < <(git -C "$ROOT" show "$commit:VERSION" 2>/dev/null) || true)"
  [[ -z "$ver" ]] && continue
  tag="v${ver}"
  tag_if_missing "$tag" "$commit" "Release ${ver} — see ROLLOUT.md §12 and repo-root VERSION at this commit."
done < <(git -C "$ROOT" log --reverse --format='%H' -- VERSION)

# HEAD must match current VERSION tag (recreate if release commit moved)
current_tag="v${VERSION}"
current_at="$(tag_commit "$current_tag")"
if [[ "$current_at" != "$HEAD" ]]; then
  if [[ -n "$current_at" ]]; then
    if [[ "$FIX_WRONG" == true ]]; then
      git -C "$ROOT" tag -d "$current_tag" >/dev/null 2>&1 || true
      echo "moved : deleted $current_tag (was $current_at)"
    else
      echo "warn  : $current_tag → $current_at (HEAD is $HEAD; re-run with --fix-wrong)"
    fi
  fi
  if [[ "$FIX_WRONG" == true ]] || [[ -z "$current_at" ]]; then
    if [[ -z "$(tag_commit "$current_tag")" ]]; then
      git -C "$ROOT" tag -a "$current_tag" "$HEAD" -m "Release ${VERSION} — see ROLLOUT.md §12 and repo-root VERSION."
      echo "created: $current_tag → $HEAD"
    fi
  fi
fi

echo ""
echo "Tags:"
git -C "$ROOT" tag -l 'v*' | sort -V

if [[ -n "$PUSH" ]]; then
  git -C "$ROOT" push origin --tags
  echo "pushed all tags to origin"
fi
