#!/bin/sh
# Boots the Spree storefront on Railway. The image was built with placeholder addresses; this
# writes the deploy's into a fresh copy of the build on every boot, then starts Next.
set -e

die() { echo "== $*" >&2; exit 1; }

[ -n "$SPREE_API_URL" ] || die "SPREE_API_URL must be the Spree service's address (the template sets it)."
[ -n "$SPREE_PUBLISHABLE_KEY" ] || die "SPREE_PUBLISHABLE_KEY must be the key the Spree service created (the template sets both)."
BACKEND_HOST="${SPREE_HOST%%[:/]*}"
[ -n "$BACKEND_HOST" ] || die "SPREE_HOST must be the public host of the Spree service (the template sets it)."
STORE_URL="${NEXT_PUBLIC_SITE_URL:-https://${RAILWAY_PUBLIC_DOMAIN:-localhost:$PORT}}"
STORE_URL="${STORE_URL%/}"

esc() { printf '%s' "$1" | tr -d '"\\<>`' | sed -e 's/[#&]/\\&/g'; }

rm -rf /app && cp -r /app.dist /app
cd /app
script="s#spree-backend-url\.invalid#$(esc "$BACKEND_HOST")#g"
script="$script;s#https://spree-storefront-url\.invalid#$(esc "$STORE_URL")#g"
script="$script;s#pk_spree_stripe_placeholder#$(esc "$NEXT_PUBLIC_STRIPE_PUBLISHABLE_KEY")#g"
script="$script;s#spree_paypal_placeholder#$(esc "$NEXT_PUBLIC_PAYPAL_CLIENT_ID")#g"
grep -rlE 'spree-(backend|storefront)-url\.invalid|pk_spree_stripe_placeholder|spree_paypal_placeholder' . \
  | while read -r f; do sed -i "$script" "$f"; done

node /wait-for-spree.js

echo "== storefront: $STORE_URL   Spree: https://$SPREE_HOST"
exec node server.js
