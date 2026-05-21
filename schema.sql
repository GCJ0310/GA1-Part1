-- -------------------------------------------------------------
-- 1. batches
--    One row per academic batch (e.g. CSE2025A).
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS batches (
    batch_id     TEXT    PRIMARY KEY,
    batch_code   TEXT    NOT NULL UNIQUE,
    program      TEXT    NOT NULL,
    start_date   DATE,
    end_date     DATE,
    batch_status TEXT    NOT NULL DEFAULT 'active'
                         CHECK (batch_status IN ('active', 'completed', 'cancelled')),
    CHECK (end_date IS NULL OR end_date >= start_date)
);

-- -------------------------------------------------------------
-- 2. courses
--    One row per course offered on the platform.
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS courses (
    course_id     TEXT     PRIMARY KEY,
    course_code   TEXT     NOT NULL UNIQUE,
    course_title  TEXT     NOT NULL,
    course_status TEXT     NOT NULL DEFAULT 'active'
                           CHECK (course_status IN ('active', 'draft', 'archived')),
    credit_hours  INTEGER  NOT NULL CHECK (credit_hours > 0)
);

-- -------------------------------------------------------------
-- 3. students
--    One row per registered student.
--    batch_id is a FK to batches — a student belongs to exactly
--    one batch.
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS students (
    student_id        TEXT  PRIMARY KEY,
    roll_number       TEXT  NOT NULL UNIQUE,
    full_name         TEXT  NOT NULL,
    email             TEXT  NOT NULL UNIQUE,
    batch_id          TEXT  NOT NULL REFERENCES batches(batch_id),
    admission_date    DATE,
    enrollment_status TEXT  NOT NULL DEFAULT 'active'
                           CHECK (enrollment_status IN
                                  ('active', 'inactive', 'graduated', 'dropped')),
    graduation_year   INTEGER
);

-- -------------------------------------------------------------
-- 4. enrollments
--    Junction table: student ↔ course (many-to-many).
--    UNIQUE(student_id, course_id) prevents double-enrolment.
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS enrollments (
    enrollment_id     TEXT  PRIMARY KEY,
    student_id        TEXT  NOT NULL REFERENCES students(student_id),
    course_id         TEXT  NOT NULL REFERENCES courses(course_id),
    enrolled_on       DATE,
    enrollment_status TEXT  NOT NULL DEFAULT 'active'
                           CHECK (enrollment_status IN
                                  ('active', 'ongoing', 'completed', 'dropped')),
    final_grade       TEXT,
    UNIQUE (student_id, course_id)
);

-- -------------------------------------------------------------
-- 5. problems
--    A coding problem belongs to one course.
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS problems (
    problem_id   TEXT     PRIMARY KEY,
    course_id    TEXT     NOT NULL REFERENCES courses(course_id),
    problem_code TEXT     NOT NULL UNIQUE,
    title        TEXT     NOT NULL,
    difficulty   TEXT     NOT NULL
                          CHECK (difficulty IN ('Easy', 'Medium', 'Hard', 'Very Hard')),
    max_score    INTEGER  NOT NULL CHECK (max_score > 0),
    created_at   DATE,
    is_active    INTEGER  NOT NULL DEFAULT 1
                          CHECK (is_active IN (0, 1))
);

-- -------------------------------------------------------------
-- 6. test_cases
--    Each problem has multiple test cases.
--    UNIQUE(problem_id, case_no) prevents duplicate case numbers.
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS test_cases (
    test_case_id           TEXT     PRIMARY KEY,
    problem_id             TEXT     NOT NULL REFERENCES problems(problem_id),
    case_no                INTEGER  NOT NULL CHECK (case_no > 0),
    input_label            TEXT,
    expected_output_label  TEXT,
    points                 INTEGER  NOT NULL DEFAULT 0 CHECK (points >= 0),
    is_hidden              INTEGER  NOT NULL DEFAULT 0
                                    CHECK (is_hidden IN (0, 1)),
    UNIQUE (problem_id, case_no)
);

-- -------------------------------------------------------------
-- 7. contests
--    A timed contest belongs to one course.
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS contests (
    contest_id     TEXT      PRIMARY KEY,
    course_id      TEXT      NOT NULL REFERENCES courses(course_id),
    contest_title  TEXT      NOT NULL,
    start_time     DATETIME,
    end_time       DATETIME,
    contest_status TEXT      NOT NULL DEFAULT 'scheduled'
                             CHECK (contest_status IN
                                    ('scheduled', 'published', 'completed', 'cancelled')),
    CHECK (end_time IS NULL OR end_time > start_time)
);

-- -------------------------------------------------------------
-- 8. contest_problems
--    Junction table: contest ↔ problem (many-to-many).
--    Composite PK (contest_id, problem_id).
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS contest_problems (
    contest_id    TEXT     NOT NULL REFERENCES contests(contest_id),
    problem_id    TEXT     NOT NULL REFERENCES problems(problem_id),
    problem_order INTEGER  NOT NULL CHECK (problem_order > 0),
    PRIMARY KEY (contest_id, problem_id)
);

-- -------------------------------------------------------------
-- 9. submissions
--    One row per code submission by a student.
--    contest_id is nullable — NULL means a practice submission.
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS submissions (
    submission_id TEXT      PRIMARY KEY,
    student_id    TEXT      NOT NULL REFERENCES students(student_id),
    problem_id    TEXT      NOT NULL REFERENCES problems(problem_id),
    contest_id    TEXT      REFERENCES contests(contest_id),  -- NULL = practice
    language      TEXT      NOT NULL,
    submitted_at  DATETIME  NOT NULL,
    status        TEXT      NOT NULL
                            CHECK (status IN (
                                'Accepted', 'Wrong Answer', 'Time Limit Exceeded',
                                'Runtime Error', 'Compilation Error', 'Pending')),
    score         REAL      NOT NULL DEFAULT 0 CHECK (score >= 0),
    runtime_ms    INTEGER   CHECK (runtime_ms >= 0)
);

-- -------------------------------------------------------------
-- 10. test_results
--     One row per (submission, test_case) pair.
--     UNIQUE(submission_id, test_case_id) prevents duplicates.
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS test_results (
    result_id      TEXT     PRIMARY KEY,
    submission_id  TEXT     NOT NULL REFERENCES submissions(submission_id),
    test_case_id   TEXT     NOT NULL REFERENCES test_cases(test_case_id),
    result_status  TEXT     NOT NULL
                            CHECK (result_status IN (
                                'Passed', 'Failed', 'Runtime Error',
                                'Time Limit Exceeded', 'Skipped')),
    runtime_ms     INTEGER  CHECK (runtime_ms >= 0),
    memory_kb      INTEGER  CHECK (memory_kb >= 0),
    awarded_points REAL     NOT NULL DEFAULT 0 CHECK (awarded_points >= 0),
    UNIQUE (submission_id, test_case_id)
);

-- -------------------------------------------------------------
-- 11. sessions
--     A class session (lab / lecture / tutorial / workshop)
--     belongs to one course.
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS sessions (
    session_id    TEXT  PRIMARY KEY,
    course_id     TEXT  NOT NULL REFERENCES courses(course_id),
    session_title TEXT  NOT NULL,
    session_date  DATE  NOT NULL,
    session_type  TEXT  NOT NULL
                        CHECK (session_type IN
                               ('lab', 'lecture', 'tutorial', 'workshop'))
);

-- -------------------------------------------------------------
-- 12. attendance
--     One row per (session, student).
--     UNIQUE(session_id, student_id) prevents duplicate records.
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS attendance (
    attendance_id     TEXT      PRIMARY KEY,
    session_id        TEXT      NOT NULL REFERENCES sessions(session_id),
    student_id        TEXT      NOT NULL REFERENCES students(student_id),
    attendance_status TEXT      NOT NULL
                                CHECK (attendance_status IN
                                       ('present', 'absent', 'late', 'joined')),
    marked_at         DATETIME,
    UNIQUE (session_id, student_id)
);

-- -------------------------------------------------------------
-- 13. regrade_requests
--     A student can request a regrade for a submission.
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS regrade_requests (
    request_id     TEXT      PRIMARY KEY,
    submission_id  TEXT      NOT NULL REFERENCES submissions(submission_id),
    student_id     TEXT      NOT NULL REFERENCES students(student_id),
    requested_at   DATETIME  NOT NULL,
    reason         TEXT,
    request_status TEXT      NOT NULL DEFAULT 'open'
                             CHECK (request_status IN
                                    ('open', 'approved', 'rejected', 'closed')),
    resolved_at    DATETIME
);

-- -------------------------------------------------------------
-- 14. plagiarism_flags
--     Flags a pair of submissions with a similarity score.
--     CHECK ensures a submission is never matched with itself.
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS plagiarism_flags (
    flag_id               TEXT      PRIMARY KEY,
    submission_id         TEXT      NOT NULL REFERENCES submissions(submission_id),
    matched_submission_id TEXT      NOT NULL REFERENCES submissions(submission_id),
    similarity_score      REAL      NOT NULL CHECK (similarity_score BETWEEN 0 AND 100),
    flag_status           TEXT      NOT NULL DEFAULT 'new'
                                    CHECK (flag_status IN
                                           ('new', 'confirmed', 'cleared',
                                            'reviewing', 'pending')),
    created_at            DATETIME  NOT NULL,
    CHECK (submission_id != matched_submission_id)
);

-- -------------------------------------------------------------
-- 15. raw_student_import
--     Staging / bulk-import table.  Intentionally denormalised —
--     batch_code is stored as text (not FK) because incoming rows
--     may reference unknown batches.  Cleaned rows are promoted
--     to the students table after validation.
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS raw_student_import (
    raw_row_id     TEXT  PRIMARY KEY,
    roll_number    TEXT,
    full_name      TEXT,
    email          TEXT,
    batch_code     TEXT,           -- denormalised; no FK by design
    admission_date TEXT,
    import_status  TEXT  DEFAULT 'new'
                         CHECK (import_status IN ('new', 'validated', 'rejected')),
    import_notes   TEXT
);

-- -------------------------------------------------------------
-- 16. operation_requests
--     Audit / approval log for administrative DB operations.
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS operation_requests (
    operation_id     TEXT      PRIMARY KEY,
    requested_by     TEXT      NOT NULL,
    operation_type   TEXT      NOT NULL
                               CHECK (operation_type IN
                                      ('INSERT', 'UPDATE', 'DELETE', 'MERGE', 'DROP')),
    target_table     TEXT      NOT NULL,
    target_record_id TEXT,
    requested_at     DATETIME  NOT NULL,
    reason           TEXT,
    approval_status  TEXT      NOT NULL DEFAULT 'pending'
                               CHECK (approval_status IN
                                      ('pending', 'approved', 'rejected')),
    executed_at      DATETIME
);
