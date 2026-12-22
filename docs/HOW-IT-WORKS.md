# Why it works the way it does

Only what the code doesn't say for itself: reasons, decisions already made, and traps.

## Applying

- **One application per student, to one scholarship.** A repeat email address in the same
  season (July to June) is refused before any upload, so no orphaned files. A repeat under a
  new email is the board's call: keep the first, mark the later one Not awarded with a note.
- **A shared phone number is allowed**, because siblings share phones. The dashboard flags the
  group until the board presses *They're different students*. A later match raises it again.
- **The parent/guardian signature is optional; the applicant's is required.**
- **Typed signatures exist for keyboard and screen-reader users**, who can't draw on a canvas.
  They render into the same canvas, so storage sees one kind. Don't simplify this away.
- **The financial section is wanted.** It was removed 2026-08-01 and restored 2026-12-03 at
  Pam's request: it's part of the scholarship's history, and the board has passed over
  applicants who plainly didn't need the money.
- **Drafts save in the browser and expire after 14 days**, since school computers are shared.
  `clear()` must also stop autosaving, or the `pagehide` handler writes the draft back.
  Browsers can't restore files, so the banner asks applicants to attach them again.

## The board's dashboard

- **Email history: "accepted" means Resend took it, not that it arrived.** The dashboard says
  "Sent" with that caveat. `sendEmail()` logs every attempt and never throws.
- **Resending has a two-minute double-click guard** (`reserveEmailSend()`). Failed sends don't
  count against it.
- **Correcting a teacher's email replaces the token**, so the old link dies. Correcting details
  only saves; it never sends email. Academic answers are deliberately not editable.
- **When a recommendation arrives, the applicant is told the teacher's name only**, never the
  text or the link.
- **Checks are entered by hand, and a status is a note.** Nothing contacts a bank. The current
  check is the one nothing replaces, and only it counts, so a replacement is never a second
  award. The rules live in `summarizeChecks()`. Delete is for entry mistakes only.
- **Dashboard inputs are 16px on phones on purpose.** iPhone Safari zooms into anything smaller
  and stays zoomed.

## Contact address and email

`scholarships@andresen-scholarships.org` is on every page and is the Reply-To on every email.
Cloudflare Email Routing forwards it to a trustee's inbox; no code is involved. Changing it
means both `wrangler.toml` blocks, the footers and the routing rule (SETUP.md §5b).

- **Never test it by mailing from the inbox it forwards to.** Gmail discards the returning copy
  as a duplicate, with no bounce, so it looks lost. Test from another address, and check
  Email Routing's Activity Log first.
- **No DMARC record, deliberately** (2026-08-15). DKIM and SPF are right, and nobody is going to
  impersonate a trust this size. Ignore Cloudflare's nag unless bulk mail starts.

## Domains

`www` redirects to the bare domain through a Cloudflare Redirect Rule, not this repo. "Preserve
query string" must stay on, or a teacher's `recommend.html?token=…` link breaks.
`preview.andresen-scholarships.org` follows only the branch named `preview`.

## Turnstile (the bot check)

The site key in `apply.html` and the `TURNSTILE_SECRET` in the dashboard must come from the same
widget, or every applicant is refused. Verified on production and preview 2026-08-15.

To retest after changing either, open applications on preview only, load `/apply`, and POST just
its `cf-turnstile-response` value to `/api/apply`. "Bot verification failed" means a mismatch; a
list of required-field errors means it works. Nothing is stored or emailed. A token works once
and lasts about five minutes. Close preview again afterwards. Local development skips the check.

## Planned: email anyone from the dashboard

Dylan wants to email applicants, teachers or one-offs from `admin.html`, free-form and from
templates. Wording and workflow are undecided, so don't lock them in. Already settled: use
`sendEmail()` with a new `EmailKind`, send one message per recipient so nobody sees anyone
else's address, use `contactEmail(env)` for Reply-To, and keep it behind the admin middleware.
