-- Andresen Scholarships application database (Cloudflare D1 / SQLite).
-- Apply with:  npm run db:init:local   (local)  /  npm run db:init:remote  (production)

CREATE TABLE IF NOT EXISTS applications (
  id            TEXT PRIMARY KEY,
  scholarship   TEXT NOT NULL,            -- 'ag' | 'memorial'
  status        TEXT NOT NULL DEFAULT 'submitted',  -- 'submitted' | 'in_review' | 'awarded' | 'not_awarded'
  created_at    TEXT NOT NULL,            -- ISO 8601 timestamp

  -- Board review (admin dashboard; see migrations/0002_board_review.sql)
  score         INTEGER,                  -- board score, 1–5
  board_notes   TEXT,                     -- shared board notes
  phone_reviewed_at TEXT,                 -- shared phone confirmed as different students (0004)

  -- General information
  full_name     TEXT NOT NULL,
  phone         TEXT,
  email         TEXT NOT NULL,
  address       TEXT,
  high_school   TEXT,
  college       TEXT,
  date_accepted TEXT,
  major         TEXT,
  parent_names  TEXT,

  -- Academic information
  gpa           TEXT,
  class_rank    TEXT,
  class_size    TEXT,
  act_sat       TEXT,
  awards        TEXT,
  activities    TEXT,

  -- Financial information
  financing_plan     TEXT,
  work_during_school TEXT,               -- 'Yes' | 'No'
  other_scholarships TEXT,               -- 'Yes' | 'No'
  pct_parents        TEXT,
  parent_income      TEXT,               -- income bracket
  num_dependents     TEXT,
  dependent_ages     TEXT,
  parent_occupations TEXT,

  -- Uploaded file keys (objects live in R2)
  transcript_key    TEXT,
  essay_key         TEXT,
  applicant_sig_key TEXT,
  parent_sig_key    TEXT
);

CREATE INDEX IF NOT EXISTS idx_applications_created_at ON applications(created_at);

CREATE TABLE IF NOT EXISTS recommendations (
  id             TEXT PRIMARY KEY,
  application_id TEXT NOT NULL REFERENCES applications(id),
  teacher_name   TEXT NOT NULL,
  teacher_email  TEXT NOT NULL,
  token          TEXT NOT NULL UNIQUE,   -- random, unguessable; used in the teacher link
  status         TEXT NOT NULL DEFAULT 'pending',  -- 'pending' | 'submitted'
  rec_file_key   TEXT,
  rec_text       TEXT,
  created_at     TEXT NOT NULL,
  submitted_at   TEXT
);

CREATE INDEX IF NOT EXISTS idx_recommendations_application ON recommendations(application_id);
CREATE INDEX IF NOT EXISTS idx_recommendations_token ON recommendations(token);

-- Board operations (see migrations/0004_operations.sql)

-- Every email the system tries to send, one row per message. Answers "did we
-- already tell this student?" and shows the board a failed teacher request.
-- outcome: 'sending' (reserved, not finished) | 'accepted' (Resend took it — not
-- proof of delivery) | 'failed' | 'logged' (demo mode, never sent).
CREATE TABLE IF NOT EXISTS email_log (
  id             TEXT PRIMARY KEY,
  application_id TEXT,                    -- null for mail not about one application
  kind           TEXT NOT NULL,           -- e.g. 'teacher_request', 'applicant_confirmation'
  recipients     TEXT NOT NULL,           -- comma-separated
  subject        TEXT NOT NULL,
  outcome        TEXT NOT NULL,
  provider_id    TEXT,                    -- Resend message id, when accepted
  error          TEXT,
  created_at     TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_email_log_application ON email_log(application_id, created_at);

-- Board edits, one row per save. `changes` is JSON: [{"field","before","after"}].
-- entity: 'application' | 'recommendation' | 'check'. The earliest `before` for a
-- field is what the applicant originally submitted.
CREATE TABLE IF NOT EXISTS change_log (
  id             TEXT PRIMARY KEY,
  application_id TEXT NOT NULL,
  entity         TEXT NOT NULL,
  entity_id      TEXT NOT NULL,
  changes        TEXT NOT NULL,
  reason         TEXT,
  created_at     TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_change_log_application ON change_log(application_id, created_at);

-- Scholarship checks, entered by hand from the family's own bank records. A
-- replacement is a new row pointing at the check it replaces; the old row is kept.
-- status: 'issued' | 'handed_out' | 'cleared' | 'lost' | 'void'
CREATE TABLE IF NOT EXISTS checks (
  id                TEXT PRIMARY KEY,
  application_id    TEXT NOT NULL REFERENCES applications(id),
  amount_cents      INTEGER NOT NULL,
  payee             TEXT,
  check_number      TEXT,
  status            TEXT NOT NULL DEFAULT 'issued',
  issued_on         TEXT,                 -- YYYY-MM-DD
  handed_out_on     TEXT,
  cleared_on        TEXT,                 -- the bank's clearing date, if known
  confirmed_on      TEXT,                 -- when the board saw it on a statement
  replaces_check_id TEXT REFERENCES checks(id),
  note              TEXT,
  created_at        TEXT NOT NULL,
  updated_at        TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_checks_application ON checks(application_id);
