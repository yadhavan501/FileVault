# FileVault

A simple, private file-storage website. Upload documents, keep them in your
account, and generate shareable links for anyone you choose to send them to.

Built with **Next.js** (App Router) + **Supabase** (Postgres database, auth,
and file storage).

---

## What you get

- Email/password sign up & login
- Drag-and-drop file upload (any file type: PDF, docx, images, etc.)
- Private dashboard listing only your own files
- One-click "Download" using temporary signed URLs
- "Share" button that creates a public link (`/share/<token>`) anyone can
  open to download that one file — no login required for them
- Delete files anytime
- Row-Level Security in the database so users can only ever see their own
  files, even if someone tries to query the API directly

---

## 1. Create a free Supabase project

1. Go to https://supabase.com and sign up (free tier is enough).
2. Create a new project. Pick any name/region. Save the database password
   somewhere safe (you likely won't need it again).
3. Wait ~2 minutes for the project to finish provisioning.

## 2. Run the database setup script

1. In your Supabase project, open **SQL Editor** (left sidebar) → **New query**.
2. Open the `supabase_setup.sql` file in this project, copy ALL of it, paste
   it into the SQL editor, and click **Run**.
3. This creates:
   - A `files` table (metadata: name, size, owner, path)
   - A `shares` table (share tokens, linked to a file + owner)
   - A private `user-files` storage bucket
   - Row-Level Security policies so users only see their own data
   - A `get_shared_file` function so share links work without login

## 3. Get your API keys

1. In Supabase, go to **Settings → API**.
2. Copy:
   - **Project URL**
   - **anon public** key
   - **service_role** key (keep this secret — it's only used server-side)

## 4. Configure environment variables

1. Copy `.env.local.example` to `.env.local`:
   ```bash
   cp .env.local.example .env.local
   ```
2. Fill in the three values from step 3.

## 5. Run it locally

```bash
npm install
npm run dev
```

Open http://localhost:3000 — sign up with any email/password, confirm your
email (check inbox, or disable email confirmation in Supabase under
**Authentication → Providers → Email** for faster local testing), then log
in and start uploading.

## 6. Deploy it for real (free)

The easiest option is **Vercel** (made by the Next.js team):

1. Push this project to a GitHub repo.
2. Go to https://vercel.com, sign in with GitHub, click **New Project**, and
   import your repo.
3. In the Vercel project settings, add the same 3 environment variables from
   your `.env.local`.
4. Click **Deploy**. You'll get a live URL like `https://filevault-yours.vercel.app`.
5. Optional: connect a custom domain under Vercel's **Domains** settings.

That's it — your site is live, with real persistent file storage, login, and
shareable links.

---

## Notes on security & limits

- Free Supabase tier includes 1GB of file storage and 500MB database — plenty
  for personal documents. You can upgrade later if needed.
- Share links currently never expire. To add expiry, you can extend the
  `shares` table usage (the `expires_at` column already exists) — insert with
  an `expires_at` timestamp when creating a share.
- Only you can see your files in the dashboard; share links only expose the
  single file they were created for, not your whole library.
