#!/usr/bin/env bash
# Run as the normal runner user in a network namespace with only loopback.
set -euo pipefail
umask 077
here=$(cd "$(dirname "$0")" && pwd)
root=$PWD
route=${1:?route}
selector=${2:?selector}
strict=${3:-}
export NODE_ENV=production HOST=127.0.0.1 PORT=4173
export SITE_URL=http://127.0.0.1:4173 VITE_SITE_URL=http://127.0.0.1:4173
export E2E_PLAIN_HTTP=1
export VITE_CONVEX_URL=http://127.0.0.1:4899 VITE_CONVEX_SITE_URL=http://127.0.0.1:4899
export CHROME_BIN
CHROME_BIN=$(command -v google-chrome)
for key in BETTER_AUTH_SECRET TOAST_SECRET GUEST_PASSWORD GUEST_SESSION_SECRET APP_SERVER_SECRET; do
  printf -v "$key" '%s' "$(openssl rand -hex 32)"
  export "$key"
done
for revision in base candidate; do
  (
    cd "$root/$revision"
    if [[ -f .lh-fixture/index.html ]]; then
      python3 -m http.server "$PORT" --directory .lh-fixture --bind "$HOST" > /dev/null 2>&1 &
    else
      node .output/server/index.mjs > /dev/null 2>&1 &
    fi
    server=$!
    trap 'kill "$server" 2>/dev/null || true; wait "$server" 2>/dev/null || true' EXIT
    url="http://$HOST:$PORT$route"
    curl --retry 8 --retry-connrefused --retry-delay 1 --max-time 25 -fsS "$url" -o /dev/null
    kill -0 "$server"
    node "$here/audit.mjs" record "$url" "$selector" "$root/report-$revision"
  )
done
node "$here/audit.mjs" compare report-base report-candidate "$strict"
