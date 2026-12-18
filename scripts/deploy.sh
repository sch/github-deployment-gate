#!/usr/bin/env bash
# Deploys a built site into one folder of the gh-pages checkout.
#
# Each folder on GitHub Pages stands in for a real host:
#   production/ -> website.com
#   rc/         -> rc.website.com
#   staging/    -> staging.website.com
#   pr-N/       -> a pull request preview
#
# Like wallaby's configure-netlify.sh, this adds the environment's settings
# at deploy time by writing config.js. The build itself is not changed.
set -euo pipefail

site_dir="${1:?Usage: scripts/deploy.sh SITE_DIR PAGES_DIR FOLDER ENVIRONMENT}"
pages_dir="${2:?}"
folder="${3:?}"
environment="${4:?}"

script_dir=$(cd "$(dirname "$0")" && pwd)
run_url="${GITHUB_SERVER_URL}/${GITHUB_REPOSITORY}/actions/runs/${GITHUB_RUN_ID}"
version=$(jq -r .version "$site_dir/build.json")
sha=$(jq -r .sha "$site_dir/build.json")

rm -rf "${pages_dir:?}/${folder:?}"
cp -R "$site_dir" "$pages_dir/$folder"

config=$(jq -n \
  --arg environment "$environment" \
  --arg ref "${DEPLOY_REF:?DEPLOY_REF not set}" \
  --arg deployedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --arg runUrl "$run_url" \
  '{environment: $environment, ref: $ref, deployedAt: $deployedAt, runUrl: $runUrl}')
echo "window.deployConfig = ${config};" > "$pages_dir/$folder/config.js"

"$script_dir/publish-pages.sh" "$pages_dir" \
  "Deploy ${version} (${sha:0:7}) to ${environment} at /${folder}/"
