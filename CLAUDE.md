# Andresen Scholarships

Website and application system for the Harold A. and Marilyn Kay Andresen Charitable
Trust, replacing JotForm from the 2027 season. Pam Slagh (Dylan's mother) is trustee; the
board is family. Two $1,500 scholarships, Ag and Memorial, about 40 applicants a year:
don't design for scale.

Static HTML plus TypeScript Cloudflare Pages Functions, D1 (records), R2 (uploads) and
Resend (email).

- [docs/BEFORE-SEASON-OPENS.md](docs/BEFORE-SEASON-OPENS.md): open items before applications
  go public. Check it whenever season-opening work comes up.
- [docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md): why features behave as they do, decisions
  already made, and email/DNS/Turnstile notes. Read the relevant part before changing one.
- [SETUP.md](SETUP.md): first-time setup. [README.md](README.md): how the `preview` branch works.

## Publishing

- Pushing to `main` publishes this site. Large visual redesigns get a pull request so Dylan
  can review them. For anything else, ask him whether it can go straight to `main`.
- Cloudflare runs `npm run build` (`scripts/build.mjs`, set in its dashboard for every
  branch) and serves only `dist/`. A failed check leaves the current site up. A new kind of
  public file at the repo root has to be allowed in that script.
- This repo is public on GitHub. No secrets or personal details.

## Things that will bite you

- **Preview uses production's database, files and email key.** Dylan chose this. Name test
  rows as tests, clean them up, and send test mail only to him.
- **Nothing is inherited between `[vars]` and `[env.preview]` in `wrangler.toml`.** A var or
  binding added to one must be added to the other, or preview silently loses it.
- **`wrangler.toml` `[vars]` override dashboard plaintext variables.** `BOARD_EMAILS` is
  absent on purpose: an empty entry would send board notifications to nobody. It and the
  secrets (`ADMIN_PASSWORD`, `SESSION_SECRET`, `RESEND_API_KEY`, `TURNSTILE_SECRET`) live
  only in the Cloudflare dashboard, set separately for Production and Preview.
- **Opening or closing applications takes two edits:** `APPLICATIONS_OPEN` in
  `wrangler.toml` (the real gate) and `applicationsOpen` in `assets/js/site-config.js`. To
  test an open form, flip only `[env.preview.vars]`; pages correct themselves from
  `/api/config`.
- **Required fields live in two places:** `apply.html` and `REQUIRED_FIELDS` in
  `functions/lib/validation.ts`. The server is the real gate. A new field also needs its
  `.field-error` paragraph.
- **Family financial answers are the most sensitive data here.** Keep `privacy.html` true if
  what's collected, or who sees it, changes.
- **Email sends for real** unless `DEMO_MODE="true"` or `RESEND_API_KEY` is missing. Local
  development uses `.dev.vars`.
- `db:migrate:remote` can fail with a Cloudflare import error. Run each statement separately
  with `wrangler d1 execute andresen-scholarships --remote --command "…"`.
- In PowerShell use `npm.cmd` and `npx.cmd`; the bare names are blocked by script policy.
