#!/usr/bin/env bash
# Commits a gh-pages checkout, pushes it, and waits until GitHub Pages serves
# that commit.
#
# Several deploys can push at once. Each one changes only its own folder, so a
# rebase and retry is enough; no lock is needed.
#
# Waiting for the Pages build makes the deployment's "success" mean the site
# is live, not just that a push happened.
set -euo pipefail

pages_dir="${1:?Usage: scripts/publish-pages.sh PAGES_DIR MESSAGE}"
message="${2:?}"

cd "$pages_dir"
git config user.name "github-actions[bot]"
git config user.email "41898283+github-actions[bot]@users.noreply.github.com"

git add -A
if git diff --cached --quiet; then
  echo "Nothing changed on gh-pages"
else
  git commit --quiet --message "$message"
  for attempt in 1 2 3 4 5; do
    if git push --quiet origin HEAD:gh-pages; then
      break
    fi
    if [[ $attempt == 5 ]]; then
      echo "::error::Could not push to gh-pages after $attempt attempts"
      exit 1
    fi
    echo "Push rejected; rebasing onto the latest gh-pages (attempt $attempt)"
    git pull --quiet --rebase origin gh-pages
  done
fi

commit=$(git rev-parse HEAD)
echo "Waiting for GitHub Pages to serve ${commit:0:7}"
for _ in $(seq 1 60); do
  read -r status built_commit < <(
    gh api "repos/${GITHUB_REPOSITORY}/pages/builds/latest" --jq '[.status, .commit] | @tsv'
  )
  if [[ $status == built ]]; then
    git fetch --quiet origin gh-pages
    if git merge-base --is-ancestor "$commit" "$built_commit" 2>/dev/null; then
      echo "GitHub Pages is serving ${built_commit:0:7}"
      exit 0
    fi
  elif [[ $status == errored ]]; then
    echo "::error::GitHub Pages build errored for ${built_commit:0:7}"
    exit 1
  fi
  sleep 5
done

echo "::error::GitHub Pages did not serve ${commit:0:7} within 5 minutes"
exit 1
