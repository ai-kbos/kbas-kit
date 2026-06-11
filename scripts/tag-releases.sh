#!/usr/bin/env bash
# Create annotated release tags for aisdlc.
# Usage: ./scripts/tag-releases.sh [--push]
#
# History: this repo was extracted with a single initial commit. Tags v1.0.0–v1.2.0
# are retroactive markers on that commit (documented in ROLLOUT.md §12).
# v1.3.0+ tags the commit that matches repo-root VERSION at release time.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PUSH="${1:-}"
INITIAL_COMMIT="$(git -C "$ROOT" rev-list --max-parents=0 HEAD)"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
HEAD="$(git -C "$ROOT" rev-parse HEAD)"

tag_if_missing() {
  local tag="$1" commit="$2" message="$3"
  if git -C "$ROOT" rev-parse "$tag" >/dev/null 2>&1; then
    echo "ok    : $tag already exists → $(git -C "$ROOT" rev-parse "$tag")"
  else
    git -C "$ROOT" tag -a "$tag" "$commit" -m "$message"
    echo "created: $tag → $commit"
  fi
}

echo "Initial commit: $INITIAL_COMMIT"
echo "HEAD:           $HEAD"
echo "VERSION file:   $VERSION"
echo ""

tag_if_missing "v1.0.0" "$INITIAL_COMMIT" "Release 1.0.0 — initial meta-skills, 9 role skills, question bank (retroactive tag on extracted repo history)."
tag_if_missing "v1.1.0" "$INITIAL_COMMIT" "Release 1.1.0 — full SDLC actor set, waivers, role packs (retroactive tag on extracted repo history)."
tag_if_missing "v1.2.0" "$INITIAL_COMMIT" "Release 1.2.0 — artifact ids, versioning, counters.json (retroactive tag on extracted repo history)."

if [[ "$HEAD" != "$INITIAL_COMMIT" ]]; then
  if git -C "$ROOT" rev-parse "v${VERSION}" >/dev/null 2>&1; then
    existing="$(git -C "$ROOT" rev-parse "v${VERSION}")"
    if [[ "$existing" != "$HEAD" ]]; then
      git -C "$ROOT" tag -d "v${VERSION}"
      echo "moved : deleted v${VERSION} from $existing (will recreate on HEAD)"
    fi
  fi
  tag_if_missing "v${VERSION}" "$HEAD" "Release ${VERSION} — see ROLLOUT.md §12 and repo-root VERSION."
else
  echo "note  : HEAD is still the initial commit; v${VERSION} points at launch snapshot. Re-run after committing release changes to move it to HEAD."
  if ! git -C "$ROOT" rev-parse "v${VERSION}" >/dev/null 2>&1; then
    tag_if_missing "v${VERSION}" "$HEAD" "Release ${VERSION} — public repo launch snapshot (see ROLLOUT.md §12)."
  fi
fi

echo ""
echo "Tags:"
git -C "$ROOT" tag -l 'v*' | sort -V

if [[ "$PUSH" == "--push" ]]; then
  git -C "$ROOT" push origin --tags
  echo "pushed all tags to origin"
fi
