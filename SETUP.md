# Setup

Things you (the human) need to do outside the codebase. Everything code-side is already wired.

## 1. Supabase project

1. Go to <https://supabase.com/dashboard>, create a new project (free tier).
   - Region: closest to Knoxville — `us-east-1` or `us-east-2`.
   - Save the database password somewhere.
2. Wait for the project to finish provisioning (~2 min).
3. **Project Settings → API** — copy:
   - **Project URL** → `VITE_SUPABASE_URL`
   - **anon public** key → `VITE_SUPABASE_ANON_KEY`
4. Locally: `cp .env.example .env.local` and paste the two values in.

## 2. Apply the schema

Easiest path (no CLI):

1. **SQL Editor** in the Supabase dashboard → **New query**
2. Paste the entire contents of `supabase/migrations/0001_init.sql`
3. Click **Run**

CLI path (optional, better for future migrations):

```bash
npm i -g supabase
supabase login
supabase link --project-ref <your-ref>
supabase db push
```

## 3. Seed the first admin

The whitelist tables drive who gets `organizer` / `admin` roles when they sign in for the first time. Seed yourself as admin so you can promote everyone else from the UI later.

In the **SQL Editor**:

```sql
insert into admin_whitelist (email) values ('jmcmicha@vols.utk.edu');
```

Then when you sign in for the first time, the trigger flips your `users_meta.role` to `admin` automatically.

## 4. Google OAuth (players' one-tap sign-in)

1. <https://console.cloud.google.com/> → create a new project (name: "KDGA Dubs" or whatever).
2. **APIs & Services → OAuth consent screen** — pick **External**, fill in the minimum: app name, your email, dev-contact email. Save.
3. **APIs & Services → Credentials → Create Credentials → OAuth client ID**
   - Application type: **Web application**
   - **Authorized JavaScript origins**:
     - `http://localhost:5173` (dev)
     - your deployed URL, e.g. `https://mickidymick.github.io`
   - **Authorized redirect URIs** — Supabase gives you the exact URL. Get it in the next step and come back.
4. In Supabase: **Authentication → Providers → Google** → enable.
   - Copy the **Callback URL (for OAuth)** shown there.
   - Paste it as an Authorized redirect URI in the Google console.
   - Copy the Google **Client ID** and **Client secret** back into Supabase, save.

## 5. Magic-link email

Supabase's built-in email works out of the box on free tier but is throttled to a few emails per hour with a generic "@supabase.co" sender.

For a real deployment later, hook up a real SMTP provider (Resend, Postmark, SendGrid — all have generous free tiers). **Authentication → Emails → SMTP Settings**.

Not urgent — the built-in sender is fine for testing.

## 6. GitHub Pages deploy

1. **Settings → Pages** on the repo → **Build and deployment → Source: GitHub Actions**.
2. **Settings → Secrets and variables → Actions → New repository secret**:
   - `VITE_SUPABASE_URL` = your project URL
   - `VITE_SUPABASE_ANON_KEY` = your anon key
3. (Optional) **Variables** tab → `VITE_BASE_PATH`:
   - If the site lives at `https://mickidymick.github.io/dg-app/`, set this to `/dg-app/` (the default).
   - If you buy a custom domain and set it as a `CNAME`, set this to `/`.

Push to `main` and the deploy workflow (`.github/workflows/deploy.yml`) will run.

## 7. Add your Supabase site URL

After the first successful deploy:

- Supabase → **Authentication → URL Configuration**
  - **Site URL**: `https://mickidymick.github.io/dg-app/` (or your custom domain)
  - **Additional Redirect URLs**: `http://localhost:5173/**` for dev

## 8. Run it locally

```bash
npm install
npm run dev
```

<http://localhost:5173>

## 9. Regenerating typed database client (optional)

Whenever the schema changes:

```bash
npx supabase gen types typescript --project-id <your-ref> > src/lib/database.types.ts
```

## Ongoing

- Everything mentioned in this file only needs to be done **once** per environment (dev / prod).
- Migrations after `0001_init.sql` go in `supabase/migrations/000N_*.sql` and can be applied via SQL editor or `supabase db push`.
