# Spree's official Next.js storefront, built once for every deploy. Next prerenders pages from the
# Store API, so the build needs a running Spree with the sample data: .github/workflows/image.yml
# starts one on the host network (SPREE_HOST set to the placeholder below).
FROM node:22-bookworm-slim AS build
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl \
 && rm -rf /var/lib/apt/lists/* \
 && npm install -g pnpm@10.33.4
WORKDIR /src
# spree/storefront has no version tags: main on 2026-12-02, for Spree 6.0.6 and newer.
ARG STOREFRONT_COMMIT=13989d52b5eebc9a3badab546a5a701aa7d84f4a
RUN curl -fsSL --retry 20 --retry-delay 15 --retry-all-errors \
      "https://codeload.github.com/spree/storefront/tar.gz/${STOREFRONT_COMMIT}" \
    | tar xz --strip-components=1
# If upstream changed its Next config, stop here so the upgrade checks the edits below.
COPY upstream/next.config.ts /tmp/upstream-next.config.ts
RUN cmp next.config.ts /tmp/upstream-next.config.ts \
 || { echo "upstream next.config.ts changed: check the sed below and update upstream/"; exit 1; }
# The image proxy must not reach private addresses. Pages are cached for 10 minutes or a day and
# upstream expects webhooks to clear them; a minute instead, so dashboard edits show by themselves.
RUN sed -i 's/dangerouslyAllowLocalIP: true/dangerouslyAllowLocalIP: false/' next.config.ts \
 && grep -q 'dangerouslyAllowLocalIP: false' next.config.ts \
 && grep -rlE 'cacheLife\("(hours|tenMinutes)"\)' src | xargs sed -i -E 's/cacheLife\("(hours|tenMinutes)"\)/cacheLife("minutes")/' \
 && ! grep -rnE 'cacheLife\("(hours|days|tenMinutes|max)"\)' src --include=*.ts --include=*.tsx
# Vercel's analytics scripts only exist on Vercel: every page would request two that 404.
RUN f=src/components/layout/DocumentShell.tsx \
 && sed -i -E '/@vercel\/(analytics|speed-insights)\/next/d; /<(Analytics|SpeedInsights) \/>/d' "$f" \
 && ! grep -nE 'vercel|Analytics|SpeedInsights' "$f"
# The payment keys are placeholders at build time and often empty at boot. Left as plain constants
# the bundler drops the "not configured" branch, and Stripe throws on the empty key. A regex
# replace isn't folded, so the check happens in the browser.
RUN sed -i -E 's/= process\.env\.NEXT_PUBLIC_STRIPE_PUBLISHABLE_KEY;/= (process.env.NEXT_PUBLIC_STRIPE_PUBLISHABLE_KEY ?? "").replace(\/[^\\w-]\/g, "");/' src/lib/utils/stripe.ts \
 && grep -qF '.replace(/[^\w-]/g, "");' src/lib/utils/stripe.ts \
 && sed -i -E 's/= process\.env\.NEXT_PUBLIC_PAYPAL_CLIENT_ID \?\? "";/= (process.env.NEXT_PUBLIC_PAYPAL_CLIENT_ID ?? "").replace(\/[^\\w-]\/g, "");/' src/lib/utils/payment-gateway.ts \
 && grep -qF '.replace(/[^\w-]/g, "");' src/lib/utils/payment-gateway.ts
RUN pnpm install --frozen-lockfile
ARG BUILD_API_URL=http://localhost:3000
ARG BUILD_PUBLISHABLE_KEY=pk_onlyforthisbuildonlyforthisbuild
ENV NODE_ENV=production NEXT_TELEMETRY_DISABLED=1 \
    SPREE_IMAGES_URL=https://spree-backend-url.invalid \
    NEXT_PUBLIC_SITE_URL=https://spree-storefront-url.invalid \
    NEXT_PUBLIC_STRIPE_PUBLISHABLE_KEY=pk_spree_stripe_placeholder \
    NEXT_PUBLIC_PAYPAL_CLIENT_ID=spree_paypal_placeholder
RUN SPREE_API_URL="$BUILD_API_URL" SPREE_PUBLISHABLE_KEY="$BUILD_PUBLISHABLE_KEY" pnpm run build \
 && cp -r public .next/standalone/ && cp -r .next/static .next/standalone/.next/ \
 && ! grep -rlF "$BUILD_PUBLISHABLE_KEY" .next/standalone/.next

FROM node:22-bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends tini ca-certificates \
 && rm -rf /var/lib/apt/lists/*
ENV NODE_ENV=production NEXT_TELEMETRY_DISABLED=1 PORT=3001 HOSTNAME=::
COPY --from=build /src/.next/standalone /app.dist
COPY railway-entrypoint.sh wait-for-spree.js /
RUN chmod +x /railway-entrypoint.sh
EXPOSE 3001
ENTRYPOINT ["tini", "--", "/railway-entrypoint.sh"]
