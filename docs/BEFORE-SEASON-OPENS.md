# Before the 2027 season opens

The deadline is Saturday, March 13, 2027. Applications are closed until these are settled.
Delete items as they're done.

- [ ] **Email sign-off: ask Pam.** Every email to students and teachers is signed "The
  Andresen Family" (`functions/lib/email.ts`). Andresen is her maiden name and no one on the
  board carries it now, so it may read strangely, or be fine. The public pages' "the Andresen
  Family of rural Chadwick" is history and isn't part of the question.
- [ ] **"Please cash or deposit it within the next two weeks": ask Dylan's parents.** Confirm
  the wording and time frame. It's in `emailCheckReminder` (`email.ts`) and the guide in
  `admin.html`, and should match the paperwork handed out with checks.
- [ ] **Delete the test applications** `test-preview-0001` and `test-preview-0002` (names start
  "TEST Preview"). They show on the live dashboard. Delete children first: `checks`,
  `change_log`, `email_log`, `recommendations` `WHERE application_id LIKE 'test-preview-%'`,
  then `applications` `WHERE id LIKE 'test-preview-%'`. The one other row, Pam's from
  2026-07-31, is hers to decide about.
- [ ] **Open applications:** set `APPLICATIONS_OPEN` to `"true"` in `wrangler.toml` `[vars]` and
  `applicationsOpen` to `true` in `assets/js/site-config.js`, in one commit. The build refuses
  a mismatch.

The 2026 applications are not migrated; the system starts fresh for 2027.
