# የብረት ሱቅ · የገንዘብ አስተዳደር

A small Amharic-first money-management app for a metal shop. It tracks sales (without stock), expenses, customer/supplier balances, cash and bank balances, and simple reports. Sale prices are snapshotted per sale, so editing a suggested item price never changes historical sales.

## Run locally

1. Install Node.js 20 or newer.
2. Create a Supabase project.
3. In Supabase **Authentication → Providers/Settings**, enable email/password sign-in and disable public signups. Create the shop owner's account yourself in the Supabase dashboard (no public registration is provided by this app).
4. For a new Supabase project, run `supabase/schema.sql` once in **SQL Editor**. If the project already has the earlier schema installed, run `supabase/harden-financial-writes.sql` once instead to remove broad writes, lock financial mutations behind RPCs, and add supplier-debt totals.
5. Copy `.env.example` to `.env`, and fill in the project's URL and its **publishable/anon key**. Never use the service-role key in the browser.
6. Run `npm install`, then `npm run dev`. Use `npm run build` to verify a production build.

The SQL creates owner-scoped tables with RLS. Sale, expense, and debt-payment writes use PostgreSQL functions so the ledger/account balance update happens in one database transaction. The app has no inventory quantity or stock tracking.

## Current scope

- Owner email/password login; no registration screen.
- Dashboard, sales, item defaults (cost and suggested price only), expenses, debt lists/payments, accounts, and monthly report.
- Daily totals on the dashboard and monthly totals in Reports.
- Profit is shown only when all sales in the period have cost data. Opening supplier obligations can be entered in Supplier Debts.

## Manual smoke test after Supabase setup

1. Add a cash account and a bank account; verify their opening balances.
2. Add an item with a purchase cost and suggested price. Add a customer and record cash, credit, and partial sales at different custom prices.
3. Confirm cash sales increase the selected account by the paid amount, credits only increase customer debt, and the sale rows retain the actual price.
4. Record a partial customer payment and a supplier payment; confirm each balance and payment history table changes once and debt payments do not add a sale.
5. Record a daily/monthly/salary expense against an account; verify the account is reduced and the expense remains in its date/category.
6. Sign in as another test user (if temporarily enabled) and verify RLS prevents access to the owner's data. Disable public signups before production use.

The real Supabase integration cannot be live-tested until project credentials and the SQL migration are configured.

## Deploy to GitHub Pages

This repository is published as a GitHub **project site** at `https://musio09.github.io/mus/`. Vite is configured with `base: '/mus/'`, so the compiled JavaScript and CSS are loaded from the project path.

1. In GitHub, open **Settings → Pages** and set **Build and deployment → Source** to **GitHub Actions**. Do not select the branch/folder publisher: this workflow builds the site and publishes only `dist/`.
2. Open **Settings → Secrets and variables → Actions → Variables**, then add:
   - `VITE_SUPABASE_URL`: the Supabase project URL.
   - `VITE_SUPABASE_ANON_KEY`: the Supabase publishable/anon key. This key is intended for browser use; database RLS must remain enabled.
3. Never add a Supabase service-role key. These variables are injected while building; if omitted, the app builds but displays its Supabase setup instructions rather than a blank screen.
4. Merge changes into `main` or manually run **Actions → Deploy GitHub Pages → Run workflow** on `main`. The workflow runs tests, builds the Vite app, uploads only `dist/`, and deploys it.
5. In Supabase **Authentication → URL Configuration**, add `https://musio09.github.io/mus/` as a redirect URL (and configure the site URL as appropriate for the Supabase project). Then verify `https://musio09.github.io/mus/` after the Pages workflow completes.

GitHub Pages does not publish the repository README or source files as the site through this workflow. The deployment source is exclusively the generated `dist/` artifact.
