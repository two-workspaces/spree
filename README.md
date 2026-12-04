# Deploy and Host Spree on Railway

[![Deploy on Railway](https://railway.com/button.svg)](https://railway.com/new/template/spree-ecommerce?referralCode=sLjDXb&utm_medium=integration&utm_source=button&utm_campaign=spree)

[Spree](https://github.com/spree/spree) is an open-source ecommerce platform on Ruby on Rails: products and variants, stock, promotions, markets and currencies, shipping, customers, orders and wholesale, managed in its dashboard and sold through REST APIs. This template runs Spree 6.0.7 on Railway as a working shop: the server with the dashboard and background jobs, Spree's official Next.js storefront and Postgres, with sample products on the first boot.

This is a community template, not made or supported by the Spree authors.

## About Hosting Spree

Deploy, then give the first boot a minute or two: the Spree service creates the database and the demo shop before it answers, and the storefront waits for it. Product images are resized in the background for about ten minutes after that.

- **Dashboard:** open the Spree service's domain at `/dashboard` and sign in with `ADMIN_EMAIL` (set it to your email before deploying) and the generated `ADMIN_PASSWORD`, both on the service's Variables tab.
- **Storefront:** the Storefront service's domain, with search, customer accounts, cart and one-page checkout.
- **APIs:** the Store API and Admin API under `/api/v3` on the Spree service.

**Memory:** the Spree service needs 1 GB (Railway's Free plan stops at 0.5 GB; there it shows a page saying so instead of crashing). In testing at 1 GB it used about 500 to 600 MB, with a peak of about 710 MB while resizing images. The storefront used about 115 MB and Postgres about 105 MB.

**The demo data:** 38 products with images, sample customers and two orders. Spree's sample wholesale customer normally has the password `spree123`; here it gets a random one nobody knows. Set `SPREE_SEED_DEMO=false` on the Spree service before the first deploy to start empty.

**Payments:** the demo shop offers "Check", an offline method that charges nobody, so you can place test orders. Before you sell anything, hide it in the dashboard and add a real provider. Stripe is bundled: add it in the dashboard, and set `NEXT_PUBLIC_STRIPE_PUBLISHABLE_KEY` on the Storefront service. With `SPREE_SEED_DEMO=false` the shop starts without a payment method.

**Email:** set `SMTP_HOST` and the other SMTP variables on the Spree service for the emails Spree sends itself. Order emails in the storefront's design are sent by the storefront through Resend, from a webhook you create in the dashboard: see the [storefront's README](https://github.com/spree/storefront).

**Your data:** products, customers and orders are in the Postgres service's volume. Images and files are on the Spree service's volume at `/rails/storage`. Redeploys keep both. Keep the three `ACTIVE_RECORD_ENCRYPTION_` variables as they are: without them, encrypted settings can't be read.

**Custom domains:** for the server, add the domain to the Spree service (port 3000) and set its `SPREE_HOST` to the domain without `https://`. For the shop, add it to the Storefront service (port 3001), set `NEXT_PUBLIC_SITE_URL` there, and add the address to the allowed origins in the dashboard.

## Common Use Cases

- An online shop you own, with no platform fee per order
- A headless commerce backend for your own web or mobile storefront
- Selling in several markets, languages and currencies from one catalog
- Retail and wholesale from the same products, with customer-group prices
- Trying out Spree 6 with real data before customizing it

## Dependencies for Spree Hosting

- Postgres 17 (included)
- A payment provider such as Stripe, before taking real payments
- An SMTP server, and Resend for the storefront's emails (optional)

### Deployment Dependencies

- [Spree on GitHub](https://github.com/spree/spree)
- [Spree documentation](https://spreecommerce.org/docs)
- [Spree's Next.js storefront](https://github.com/spree/storefront)
- [Template source](https://github.com/two-workspaces/spree)

### Implementation Details

- **Services:** Spree (server, dashboard, APIs and background jobs), Storefront (Next.js) and Postgres 17. Postgres is reachable only on Railway's private network, and there is no Redis: Spree 6 keeps jobs and cache in Postgres.
- **Jobs in one process:** the stock image forks five extra processes for background jobs and idles at about 900 MB. This template runs the same workers as threads in the web process, at about 420 MB before the demo data.
- **Images:** the server is the official `ghcr.io/spree/spree` image with a Railway entrypoint. The storefront is built by this repo's GitHub Actions from Spree's own repository at a pinned commit, so a deploy pulls finished images instead of building on Railway.
- **One image for every domain:** the storefront is built with placeholder addresses, and each boot writes your deploy's values into a fresh copy.
- **Interrupted first boot:** setup is recorded in the database, so a first boot that was cut off continues on the next one.
- **Fresh content:** the storefront caches pages for minutes to hours and expects webhooks to clear them. Here the cache lasts about a minute, so edits in the dashboard show up by themselves.
- **License:** Spree is BSD-3-Clause; its storefront and this template's source are MIT.

## Why Deploy Spree on Railway?

Railway is a singular platform to deploy your infrastructure stack. Railway will host your infrastructure so you don't have to deal with configuration, while allowing you to vertically and horizontally scale it.

By deploying Spree on Railway, you are one step closer to supporting a complete full-stack application with minimal burden. Host your servers, databases, AI agents, and more on Railway.
