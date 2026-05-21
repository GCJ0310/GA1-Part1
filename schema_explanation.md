# Schema Explanation — CodeJudge Dataset

## What is this dataset?

This dataset is a raw export from **CodeJudge**, an online coding-judge platform used for teaching programming courses. The platform manages students, courses, coding problems, submissions, automated test evaluation, contests, attendance, and academic operations. All data was exported as CSV files and loaded into a flat SQLite database where every column is stored as TEXT.

-

## Table-by-Table Explanation

### 1. `batches` (6 rows)
Represents an academic batch — a cohort of students enrolled in a program together (e.g., `CSE2025A` for B.Tech CSE). Each batch has a start/end date and a status. A student belongs to exactly one batch. This table acts as the top-level grouping for students.

Key columns:
- `batch_id` — unique identifier (e.g., `B001`)
- `batch_code` — human-readable code (e.g., `CSE2025A`) — can uniquely identify a batch
- `program` — the degree program (e.g., B.Tech CSE)
- `batch_status` — whether the batch is still running

-

### 2. `courses` (10 rows)
Each row is a course offered on the platform (e.g., CS101 — Programming Fundamentals). Courses are independent of batches — students from different batches can enrol in the same course. Problems, sessions, and contests are all linked to courses.

Key columns:
- `course_id` — unique identifier (e.g., `C001`)
- `course_code` — short code (e.g., `CS101`) — naturally unique
- `credit_hours` — academic weight of the course

-

### 3. `students` (320 rows)
One row per student registered on the platform. Students are assigned to a batch at the time of admission. The `enrollment_status` column tracks whether the student is currently active, graduated, or dropped. Note: this column has a typo (`actve`) in the raw data, identified as a data quality issue.

Key columns:
- `student_id` — unique identifier (e.g., `S0001`)
- `roll_number` — institutional roll number — should be unique per student
- `email` — contact email — should be unique
- `batch_id` — connects a student to their batch

-

### 4. `enrollments` (719 rows)
This is a junction table connecting students to courses. Since a student can be enrolled in multiple courses, and a course can have many students, this is a classic many-to-many relationship resolved through an intermediate table. The `final_grade` column stores the end-of-course grade.

Key columns:
- `enrollment_id` — unique identifier
- `student_id` + `course_id` — together, these identify a unique enrolment (composite candidate key)
- `enrollment_status` — reflects whether the student is currently active in the course

-

### 5. `problems` (67 rows)
Each coding problem belongs to one course. Problems have a difficulty level, a maximum score, and can be marked active or inactive. Problems are the unit of work that students submit solutions for.

Key columns:
- `problem_id` — unique identifier
- `course_id` — FK to courses (a problem belongs to one course)
- `problem_code` — human-readable code like `CS101_P01` — unique
- `difficulty` — Easy / Medium / Hard / Very Hard
- `max_score` — maximum points achievable on the problem

-

### 6. `test_cases` (330 rows)
A problem is evaluated by running it against multiple test cases. Each test case has an input, expected output, and a point value. Some test cases are hidden (not shown to students). The total points across a problem's test cases should equal the problem's `max_score`.

Key columns:
- `test_case_id` — unique identifier
- `problem_id` — FK to problems
- `case_no` — sequential number within a problem (1, 2, 3 …)
- `points` — marks awarded if this test case passes
- `is_hidden` — whether the student can see this test case

-

### 7. `contests` (12 rows)
A contest is a timed coding event linked to a course. Students solve problems within the contest's time window. Contests have a start time, end time, and a status. Contest status values include `published`, `completed`, `scheduled`.

Key columns:
- `contest_id` — unique identifier
- `course_id` — FK to courses
- `start_time` / `end_time` — defines the active window

-

### 8. `contest_problems` (63 rows)
A contest can contain multiple problems, and a problem can appear in multiple contests — another many-to-many relationship. This table resolves it with a composite key. The `problem_order` column determines the display order within a contest.

Key columns:
- `contest_id` + `problem_id` — composite primary key
- `problem_order` — ordering within the contest

-

### 9. `submissions` (2,501 rows)
The central activity table. Each row is one submission by a student for a problem. `contest_id` can be empty — meaning the student submitted outside a contest (practice mode). The `status` column reflects the automated judge result (Accepted, Wrong Answer, etc.). The `score` column holds the points awarded.

Key columns:
- `submission_id` — unique identifier
- `student_id`, `problem_id`, `contest_id` — who submitted what, in which context
- `language` — programming language used
- `status` — automated judge verdict
- `score` / `runtime_ms` — performance metrics

-

### 10. `test_results` (9,673 rows)
For each submission, the judge runs it against every test case and stores individual results here. This is the most granular table. The sum of `awarded_points` for a submission's test results should equal the submission's `score`.

Key columns:
- `result_id` — unique identifier
- `submission_id` + `test_case_id` — identifies which test case within which submission
- `result_status` — per-test outcome (Passed, Failed, Runtime Error, etc.)
- `awarded_points` — points given for this test case

-

### 11. `sessions` (48 rows)
A session is a single class meeting (lab, lecture, tutorial, workshop) tied to a course. Sessions have a date and type. Attendance is recorded per session per student.

Key columns:
- `session_id` — unique identifier
- `course_id` — FK to courses
- `session_type` — lab / lecture / tutorial / workshop

-

### 12. `attendance` (2,352 rows)
Records whether a student was present or absent for a particular session. Each (session, student) pair should appear at most once. Attendance status values include present, absent, late, joined.

Key columns:
- `attendance_id` — unique identifier
- `session_id` + `student_id` — composite candidate key (a student can have only one attendance record per session)
- `attendance_status` — outcome of that session for that student

-

### 13. `regrade_requests` (80 rows)
Students can dispute automated grading by submitting a regrade request. Each request is linked to a specific submission and student. The `request_status` tracks its lifecycle (open → approved/rejected/closed).

Key columns:
- `request_id` — unique identifier
- `submission_id` — which submission is disputed
- `student_id` — who made the request
- `reason` — free-text explanation

-

### 14. `plagiarism_flags` (60 rows)
The platform compares submissions for code similarity. When two submissions exceed a similarity threshold, a plagiarism flag is created linking the two submission IDs with a `similarity_score` (0–100). The `flag_status` tracks the review process.

Key columns:
- `flag_id` — unique identifier
- `submission_id` + `matched_submission_id` — the two suspected submissions
- `similarity_score` — numeric similarity (e.g., 69.35)
- `flag_status` — new / confirmed / cleared / reviewing

-

### 15. `raw_student_import` (80 rows)
A staging table used during bulk student imports. Rows here are NOT yet in the `students` table. They may have errors (wrong batch codes, duplicate emails, etc.). The `import_status` tracks validation outcome. This table is intentionally denormalised — it stores `batch_code` as plain text rather than a FK because the batch may not yet exist.

Key columns:
- `raw_row_id` — unique identifier
- `import_status` — new / validated / rejected
- `import_notes` — error messages from validation

-

### 16. `operation_requests` (35 rows)
An audit/approval log for administrative database operations (UPDATE, DELETE, MERGE, DROP). Before a sensitive operation is executed, it is logged here with a reason and goes through an approval workflow. This ensures no data is changed without a recorded justification.

Key columns:
- `operation_id` — unique identifier
- `operation_type` — what kind of change is requested
- `target_table` + `target_record_id` — what record is affected
- `approval_status` — pending / approved / rejected
- `executed_at` — when it was actually executed (NULL if pending)