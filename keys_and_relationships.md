# Entities, Relationships, Keys & Constraints

## Task 2 — Entity Identification

Each entity below is a distinct real-world concept that requires its own table. Combining them would cause update anomalies and repeated data.

---

### `batches`
**Why separate:** A batch is an independent academic cohort with its own start/end dates and program. Multiple students share one batch; merging batch data into `students` would repeat program name and dates for every student in the same batch.

| Aspect | Value |
|---|---|
| Primary Key | `batch_id` |
| Candidate Keys | `batch_id`, `batch_code` |
| Alternate Key | `batch_code` (unique, not chosen as PK) |
| Foreign Keys | — |
| Composite Key | — |
| UNIQUE | `batch_code` |
| NOT NULL | `batch_code`, `program`, `batch_status` |

---

### `courses`
**Why separate:** Courses exist independently of students. Many students can enrol in the same course across different batches and semesters. Embedding course data inside enrolments would repeat course title and credit hours for every enrolment.

| Aspect | Value |
|---|---|
| Primary Key | `course_id` |
| Candidate Keys | `course_id`, `course_code` |
| Alternate Key | `course_code` |
| Foreign Keys | — |
| Composite Key | — |
| UNIQUE | `course_code` |
| NOT NULL | `course_code`, `course_title`, `course_status`, `credit_hours` |
| CHECK | `credit_hours > 0`, `course_status IN (...)` |

---

### `students`
**Why separate:** Each student is an independent actor in the system. Student identity (name, email, roll number) must be stored once and referenced everywhere else. Duplicating it in every submission or attendance record would be a severe normalisation violation.

| Aspect | Value |
|---|---|
| Primary Key | `student_id` |
| Candidate Keys | `student_id`, `roll_number`, `email` |
| Alternate Keys | `roll_number`, `email` |
| Foreign Keys | `batch_id` → `batches(batch_id)` |
| Composite Key | — |
| UNIQUE | `roll_number`, `email` |
| NOT NULL | `roll_number`, `full_name`, `email`, `batch_id`, `enrollment_status` |
| CHECK | `enrollment_status IN ('active', 'inactive', 'graduated', 'dropped')` |

---

### `enrollments`
**Why separate:** This is a many-to-many resolution table between students and courses. A student can be enrolled in multiple courses; a course has many students. Without this junction table, we would need repeated columns in either `students` or `courses`.

| Aspect | Value |
|---|---|
| Primary Key | `enrollment_id` |
| Candidate Keys | `enrollment_id`, `(student_id, course_id)` |
| Composite Candidate Key | `(student_id, course_id)` — a student can only enrol once per course |
| Foreign Keys | `student_id` → `students`, `course_id` → `courses` |
| UNIQUE | `(student_id, course_id)` |
| NOT NULL | `student_id`, `course_id`, `enrollment_status` |
| CHECK | `enrollment_status IN (...)` |

---

### `problems`
**Why separate:** Problems are independent content units. They are reused across contests, have their own scoring and difficulty, and are maintained separately from any student activity. Embedding problem data in submissions would repeat title and max_score thousands of times.

| Aspect | Value |
|---|---|
| Primary Key | `problem_id` |
| Candidate Keys | `problem_id`, `problem_code` |
| Alternate Key | `problem_code` |
| Foreign Keys | `course_id` → `courses(course_id)` |
| UNIQUE | `problem_code` |
| NOT NULL | `course_id`, `problem_code`, `title`, `difficulty`, `max_score`, `is_active` |
| CHECK | `difficulty IN ('Easy', 'Medium', 'Hard', 'Very Hard')`, `max_score > 0`, `is_active IN (0,1)` |

---

### `test_cases`
**Why separate:** Each problem has multiple test cases evaluated independently. Storing test cases as columns within `problems` (e.g., `input1`, `input2`) would violate 1NF. A separate table allows any number of test cases per problem.

| Aspect | Value |
|---|---|
| Primary Key | `test_case_id` |
| Candidate Keys | `test_case_id`, `(problem_id, case_no)` |
| Composite Candidate Key | `(problem_id, case_no)` |
| Foreign Keys | `problem_id` → `problems(problem_id)` |
| UNIQUE | `(problem_id, case_no)` |
| NOT NULL | `problem_id`, `case_no`, `points`, `is_hidden` |
| CHECK | `points >= 0`, `is_hidden IN (0,1)`, `case_no > 0` |

---

### `contests`
**Why separate:** A contest is a timed event with its own status, time window, and course context. Contests are independent of individual problems — the same problem can appear in multiple contests.

| Aspect | Value |
|---|---|
| Primary Key | `contest_id` |
| Foreign Keys | `course_id` → `courses(course_id)` |
| NOT NULL | `course_id`, `contest_title`, `contest_status` |
| CHECK | `contest_status IN (...)`, `end_time > start_time` |

---

### `contest_problems`
**Why separate:** This is the many-to-many junction between contests and problems. A contest has many problems; a problem can appear in many contests. The composite PK prevents the same problem being added twice to the same contest.

| Aspect | Value |
|---|---|
| Primary Key | Composite `(contest_id, problem_id)` |
| Foreign Keys | `contest_id` → `contests`, `problem_id` → `problems` |
| NOT NULL | both FK columns, `problem_order` |
| CHECK | `problem_order > 0` |

---

### `submissions`
**Why separate:** A submission is a distinct event — a student's attempt at a problem at a specific time. It connects students, problems, and optionally contests. Submissions are the most-written table (2,501 rows) and grow continuously.

| Aspect | Value |
|---|---|
| Primary Key | `submission_id` |
| Foreign Keys | `student_id` → `students`, `problem_id` → `problems`, `contest_id` → `contests` (nullable) |
| NOT NULL | `student_id`, `problem_id`, `language`, `submitted_at`, `status`, `score` |
| CHECK | `status IN (...)`, `score >= 0`, `runtime_ms >= 0` |
| Note | `contest_id` is nullable — NULL means a practice submission outside any contest |

---

### `test_results`
**Why separate:** Each submission is evaluated against every test case individually. Storing per-test results in `submissions` would require an unknown number of columns — a 1NF violation. This table captures one result per (submission, test_case) pair.

| Aspect | Value |
|---|---|
| Primary Key | `result_id` |
| Candidate Keys | `result_id`, `(submission_id, test_case_id)` |
| Composite Candidate Key | `(submission_id, test_case_id)` |
| Foreign Keys | `submission_id` → `submissions`, `test_case_id` → `test_cases` |
| UNIQUE | `(submission_id, test_case_id)` |
| NOT NULL | `submission_id`, `test_case_id`, `result_status`, `awarded_points` |
| CHECK | `result_status IN (...)`, `awarded_points >= 0` |

---

### `sessions`
**Why separate:** Sessions are scheduled class events independent of students. Each session has a date and type. Without a separate table, attendance records would need to embed session date and type repeatedly.

| Aspect | Value |
|---|---|
| Primary Key | `session_id` |
| Foreign Keys | `course_id` → `courses(course_id)` |
| NOT NULL | `course_id`, `session_title`, `session_date`, `session_type` |
| CHECK | `session_type IN ('lab', 'lecture', 'tutorial', 'workshop')` |

---

### `attendance`
**Why separate:** Attendance is a many-to-many relationship between sessions and students, with a status and timestamp. The UNIQUE constraint on `(session_id, student_id)` ensures a student can only have one attendance record per session.

| Aspect | Value |
|---|---|
| Primary Key | `attendance_id` |
| Composite Candidate Key | `(session_id, student_id)` |
| Foreign Keys | `session_id` → `sessions`, `student_id` → `students` |
| UNIQUE | `(session_id, student_id)` |
| NOT NULL | `session_id`, `student_id`, `attendance_status` |
| CHECK | `attendance_status IN ('present', 'absent', 'late', 'joined')` |

---

### `regrade_requests`
**Why separate:** A regrade request is a workflow entity with its own status lifecycle. Embedding it in `submissions` would complicate the submissions table and prevent storing multiple regrade attempts per submission.

| Aspect | Value |
|---|---|
| Primary Key | `request_id` |
| Foreign Keys | `submission_id` → `submissions`, `student_id` → `students` |
| NOT NULL | `submission_id`, `student_id`, `requested_at`, `request_status` |
| CHECK | `request_status IN ('open', 'approved', 'rejected', 'closed')` |

---

### `plagiarism_flags`
**Why separate:** Plagiarism detection produces a relationship between two submissions. This cannot be stored in `submissions` itself without self-referential complexity. The CHECK `submission_id != matched_submission_id` prevents a submission being flagged against itself.

| Aspect | Value |
|---|---|
| Primary Key | `flag_id` |
| Foreign Keys | `submission_id` → `submissions`, `matched_submission_id` → `submissions` |
| NOT NULL | both submission FKs, `similarity_score`, `flag_status`, `created_at` |
| CHECK | `similarity_score BETWEEN 0 AND 100`, `submission_id != matched_submission_id` |

---

### `raw_student_import`
**Why separate:** This is a staging table for bulk imports — rows here are unvalidated and may not yet conform to the `students` schema. It deliberately lacks FK constraints because incoming `batch_code` values may not exist in `batches` yet.

| Aspect | Value |
|---|---|
| Primary Key | `raw_row_id` |
| Foreign Keys | None (intentional — staging table) |
| CHECK | `import_status IN ('new', 'validated', 'rejected')` |
| Note | Not normalised by design; data is promoted to `students` after validation |

---

### `operation_requests`
**Why separate:** Administrative DB operations require an approval audit trail. This table provides that workflow — every pending change is logged before execution. It is not linked to a specific entity table via FK because it references any table generically via `target_table` and `target_record_id` as text.

| Aspect | Value |
|---|---|
| Primary Key | `operation_id` |
| NOT NULL | `requested_by`, `operation_type`, `target_table`, `requested_at`, `approval_status` |
| CHECK | `operation_type IN ('INSERT','UPDATE','DELETE','MERGE','DROP')`, `approval_status IN (...)` |

---

## Relationships Summary

| Relationship | Type | Resolved Via |
|---|---|---|
| student — batch | Many-to-one | FK `students.batch_id` |
| student — course | Many-to-many | `enrollments` junction table |
| problem — course | Many-to-one | FK `problems.course_id` |
| test_case — problem | Many-to-one | FK `test_cases.problem_id` |
| contest — course | Many-to-one | FK `contests.course_id` |
| contest — problem | Many-to-many | `contest_problems` junction table |
| submission — student | Many-to-one | FK `submissions.student_id` |
| submission — problem | Many-to-one | FK `submissions.problem_id` |
| submission — contest | Many-to-one (nullable) | FK `submissions.contest_id` |
| test_result — submission | Many-to-one | FK `test_results.submission_id` |
| test_result — test_case | Many-to-one | FK `test_results.test_case_id` |
| session — course | Many-to-one | FK `sessions.course_id` |
| attendance — session | Many-to-one | FK `attendance.session_id` |
| attendance — student | Many-to-one | FK `attendance.student_id` |
| regrade_request — submission | Many-to-one | FK `regrade_requests.submission_id` |
| plagiarism_flag — submission (×2) | Many-to-one (×2) | Two FKs into `submissions` |
