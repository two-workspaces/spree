#!/bin/bash
# Boots Spree on Railway: takes over the volume, checks settings and memory, prepares the
# database, sets the shop up once, then starts the web server (with its jobs inside).
set -e
cd /rails
export PORT="${PORT:-3000}"
log() { echo "== $*"; }

as_rails() { HOME=/tmp setpriv --reuid=1000 --regid=1000 --clear-groups "$@"; }

# A page that says what to fix, with a green healthcheck, instead of a crash loop. /api answers
# 503 with a header the Storefront service recognises.
notice() {
  log "$1: $2"
  NOTICE_TITLE="$1" NOTICE_BODY="$2" exec setpriv --reuid=1000 --regid=1000 --clear-groups \
    ruby /railway/railway-notice.rb
}

# Needs ~420 MB idle and more while it sets up and resizes images. memory.max is missing on some
# Railway replicas, and then there is no reliable way to tell a small service, so it starts.
# MEMORY_CHECK=false skips this.
limit=$(cat /sys/fs/cgroup/memory.max 2>/dev/null || echo max)
if [[ "$limit" =~ ^[0-9]+$ ]] && [ "${MEMORY_CHECK:-true}" != "false" ] && [ "$limit" -lt 900000000 ]; then
  notice "Spree needs 1 GB of memory" "This service is limited to $((limit / 1048576)) MB. In Railway, open the Spree service's Settings, raise its memory to at least 1 GB (the Free plan stops at 0.5 GB), and redeploy. Nothing was started and no data was changed."
fi

missing=""
for v in DATABASE_URL SECRET_KEY_BASE ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY \
         ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT \
         ADMIN_EMAIL ADMIN_PASSWORD SPREE_PUBLISHABLE_KEY; do
  [ -n "${!v}" ] || missing="$missing $v"
done
[ -z "$missing" ] || notice "A variable is empty" "Set these on the Spree service and redeploy:$missing. The template generates all of them."
[[ "$SPREE_PUBLISHABLE_KEY" =~ ^pk_[A-Za-z0-9]{20,}$ ]] || notice "SPREE_PUBLISHABLE_KEY is not valid" "It must be pk_ followed by at least 20 letters and digits, the same on the Spree and Storefront services."
[ ${#ADMIN_PASSWORD} -ge 8 ] || notice "ADMIN_PASSWORD is too short" "Set ADMIN_PASSWORD on the Spree service to at least 8 characters and redeploy."

mkdir -p storage && chown 1000:1000 storage
rm -f tmp/pids/server.pid

for i in $(seq 1 60); do
  as_rails bundle exec ruby -rpg -e 'PG.connect(ENV["DATABASE_URL"]).close' 2>/tmp/pg-error && break
  [ "$i" -lt 60 ] || { cat /tmp/pg-error; log "Postgres is not reachable with DATABASE_URL"; exit 1; }
  [ $((i % 5)) -ne 1 ] || log "waiting for Postgres ($(tail -n1 /tmp/pg-error | cut -c1-160))"
  sleep 3
done

as_rails ./bin/rails db:prepare
as_rails ./bin/rails runner /railway/railway-setup.rb

log "Spree: https://${SPREE_HOST:-localhost:$PORT}   Dashboard: https://${SPREE_HOST:-localhost:$PORT}/dashboard"
# Both stacks: Railway's private network is IPv6 (older environments) or IPv4 and IPv6.
exec env HOME=/tmp setpriv --reuid=1000 --regid=1000 --clear-groups ./bin/rails server -b '::'
