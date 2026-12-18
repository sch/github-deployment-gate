#!/usr/bin/env bash
# Builds the demo site for the checked-out commit into OUT_DIR.
#
# The build contains no environment-specific settings. deploy.sh adds
# config.js at deploy time, so one build can be promoted from rc to production
# unchanged, the way wallaby's S3 build is.
set -euo pipefail

out_dir="${1:?Usage: scripts/build.sh OUT_DIR}"

version=$(cat VERSION)
sha=$(git rev-parse HEAD)
subject=$(git log -1 --format=%s | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g')
built_at=$(date -u +%Y-%m-%dT%H:%M:%SZ)
build_run="${GITHUB_SERVER_URL:-https://github.com}/${GITHUB_REPOSITORY:-local}/actions/runs/${GITHUB_RUN_ID:-0}"

mkdir -p "$out_dir"

jq -n \
  --arg version "$version" \
  --arg sha "$sha" \
  --arg builtAt "$built_at" \
  --arg buildRun "$build_run" \
  '{version: $version, sha: $sha, builtAt: $builtAt, buildRun: $buildRun}' \
  > "$out_dir/build.json"

cat > "$out_dir/index.html" <<HTML
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Demo site ${version}</title>
  <style>
    body { font-family: system-ui, sans-serif; margin: 3rem auto; max-width: 40rem; padding: 0 1rem; color: #1f2328; }
    .env { display: inline-block; padding: 0.25rem 0.75rem; border-radius: 999px; font-weight: 600; background: #eaeef2; }
    .env[data-env="production"] { background: #dafbe1; color: #116329; }
    .env[data-env="rc"] { background: #fff8c5; color: #7d4e00; }
    .env[data-env="staging"] { background: #ddf4ff; color: #0550ae; }
    .env[data-env="preview"] { background: #fbefff; color: #8250df; }
    dl { display: grid; grid-template-columns: max-content 1fr; gap: 0.5rem 1.5rem; }
    dt { color: #59636e; }
    dd { margin: 0; }
    code { font-size: 0.9em; }
  </style>
</head>
<body>
  <p><span class="env" id="env">not deployed</span></p>
  <h1>Demo site ${version}</h1>
  <h2>Build</h2>
  <p>Built once per commit. The same files are promoted between environments.</p>
  <dl>
    <dt>Version</dt><dd>${version}</dd>
    <dt>Commit</dt><dd><code>${sha:0:7}</code> ${subject}</dd>
    <dt>Built at</dt><dd>${built_at}</dd>
    <dt>Build run</dt><dd><a href="${build_run}">${build_run##*/}</a></dd>
  </dl>
  <h2>Deployment</h2>
  <p>Written by the deploy job into <code>config.js</code>.</p>
  <dl>
    <dt>Environment</dt><dd id="deploy-env">-</dd>
    <dt>Deployed from</dt><dd id="deploy-ref">-</dd>
    <dt>Deployed at</dt><dd id="deploy-at">-</dd>
    <dt>Deploy run</dt><dd id="deploy-run">-</dd>
  </dl>
  <script src="config.js"></script>
  <script>
    const config = window.deployConfig;
    if (config) {
      const env = document.getElementById("env");
      env.textContent = config.environment;
      env.dataset.env = config.environment;
      document.getElementById("deploy-env").textContent = config.environment;
      document.getElementById("deploy-ref").textContent = config.ref;
      document.getElementById("deploy-at").textContent = config.deployedAt;
      const link = document.createElement("a");
      link.href = config.runUrl;
      link.textContent = config.runUrl.split("/").pop();
      document.getElementById("deploy-run").replaceChildren(link);
    }
  </script>
</body>
</html>
HTML

echo "Built ${version} (${sha:0:7}) into ${out_dir}"
