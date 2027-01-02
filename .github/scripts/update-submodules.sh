#!/usr/bin/env bash
# Opens (or refreshes) one pull request that moves each submodule to the newest
# release tag (vMAJOR.MINOR.PATCH) of its repository.
#
#   update-submodules.sh --dry-run   only print what would change
#
# It works on the last commit and never touches the files or the index of this copy.
set -euo pipefail

BRANCH=update-submodules
BASE=main
RELEASE_TAG='^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$'

dry_run=false
case "${1:-}" in
  "") ;;
  --dry-run) dry_run=true ;;
  *) echo "Usage: $0 [--dry-run]" >&2; exit 2 ;;
esac

cd "$(git rev-parse --show-toplevel)"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Reads tag names, prints the highest release. Other tags (v1.2.0-rc1, test) are ignored.
newest_release() { { grep -E "$RELEASE_TAG" || true; } | sort -V | tail -n 1; }

export GIT_INDEX_FILE="$tmp/index"
git read-tree HEAD

rows="" marker="" names="" count=0 breaking=false

while read -r key path; do
  name=${key#submodule.}; name=${name%.path}
  url=$(git config -f .gitmodules "submodule.$name.url")
  current=$(git rev-parse "HEAD:$path")

  repo="$tmp/repo-$count-$(basename "$path")"
  # A separate environment: GIT_INDEX_FILE must not reach the other repository.
  env -u GIT_INDEX_FILE git clone --quiet --bare --filter=blob:none "$url" "$repo"

  tag=$(git -C "$repo" tag --list | newest_release)
  if [ -z "$tag" ]; then
    echo "$path: no release tag yet, left as it is"
    continue
  fi
  target=$(git -C "$repo" rev-parse "refs/tags/$tag^{commit}")
  if [ "$target" = "$current" ]; then
    echo "$path: already at $tag"
    continue
  fi

  # The fixed commit can be missing from the clone if its branch was deleted.
  git -C "$repo" cat-file -e "$current^{commit}" 2>/dev/null ||
    git -C "$repo" fetch --quiet origin "$current"
  if git -C "$repo" merge-base --is-ancestor "$target" "$current"; then
    echo "$path: newest release $tag is older than the fixed commit ${current:0:7}, left as it is"
    continue
  fi

  # The release that the fixed commit is, or is built on.
  previous=$(git -C "$repo" tag --merged "$current" | newest_release)
  from=${previous:-unreleased}
  if [ -n "$previous" ] && [ "$(git -C "$repo" rev-parse "refs/tags/$previous^{commit}")" != "$current" ]; then
    from="$previous + later commits"
  fi
  note=""
  if [ -n "$previous" ] && [ "${previous%%.*}" != "${tag%%.*}" ]; then
    breaking=true
    note="**breaking**"
  fi

  echo "$path: $from (${current:0:7}) -> $tag (${target:0:7}) $note"
  git update-index --cacheinfo "160000,$target,$path"
  rows+="| \`$path\` | $from (${current:0:7}) | $tag (${target:0:7}) | $note | [changes](${url%.git}/compare/$current...$tag) |"$'\n'
  marker+=" $path=$target"
  names+="${names:+, }$path $tag"
  count=$((count + 1))
done < <(git config -f .gitmodules --get-regexp '^submodule\..*\.path$')

if [ "$count" -eq 0 ]; then
  echo "Nothing to update."
  exit 0
fi

marker="<!-- submodule-versions:$marker -->"
if [ "$count" -eq 1 ]; then title="Update $names"; else title="Update $count submodules to their newest releases"; fi
body="$marker
New releases of the parts:

| Part | Now | New | | |
|---|---|---|---|---|
$rows"
if $breaking; then
  body+="
**A major version changed.** Check that the other parts still work with it before merging."
fi

if $dry_run; then
  printf '\n%s\n\n%s\n\nDry run: nothing was pushed.\n' "$title" "$body"
  exit 0
fi

# Pull requests of this job only, not ones from forks with the same branch name.
find_pr() { # state, jq filter
  gh pr list --head "$BRANCH" --base "$BASE" --state "$1" --limit 100 \
    --json number,body,mergedAt,isCrossRepository \
    --jq "[.[] | select(.isCrossRepository | not) | $2 | .number][0] // empty"
}
same="select(.body | contains(\"$marker\"))"

if [ -n "$(find_pr open "$same")" ]; then
  echo "The open pull request already has these versions."
  exit 0
fi
# Closed without merging means "not now": do not open the same one again every day.
if [ "${GITHUB_EVENT_NAME:-}" = schedule ] && [ -n "$(find_pr closed "select(.mergedAt == null) | $same")" ]; then
  echo "A pull request with these versions was closed without merging. Start the workflow by hand to open it again."
  exit 0
fi

export GIT_AUTHOR_NAME="github-actions[bot]" GIT_COMMITTER_NAME="github-actions[bot]"
export GIT_AUTHOR_EMAIL="41898282+github-actions[bot]@users.noreply.github.com"
export GIT_COMMITTER_EMAIL="$GIT_AUTHOR_EMAIL"
commit=$(git commit-tree "$(git write-tree)" -p HEAD -m "$title")
git push --force origin "$commit:refs/heads/$BRANCH"

pr=$(find_pr open .)
if [ -n "$pr" ]; then
  gh pr edit "$pr" --title "$title" --body "$body"
else
  gh pr create --base "$BASE" --head "$BRANCH" --title "$title" --body "$body"
  pr=$(find_pr open .)
fi

if $breaking; then
  gh label create breaking --color B60205 --description "A major version of a part changed" --force
  gh pr edit "$pr" --add-label breaking
elif gh pr view "$pr" --json labels --jq '.labels[].name' | grep -qx breaking; then
  gh pr edit "$pr" --remove-label breaking
fi
