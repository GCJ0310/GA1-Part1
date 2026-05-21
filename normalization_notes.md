# Normalization Reasoning

## Overview

The raw CodeJudge dataset was exported as flat CSV files and loaded into SQLite with every column typed as TEXT. While the files are already structured as separate tables (which is good), there are several normalisation issues, repeated data patterns, and functional dependency violations present. This document analyses these and justifies the design decisions made in `schema.sql`.

---

## 1NF — First Normal Form

**Requirement:** Every column must hold atomic (single-valued) values; no repeating groups; every row must be uniquely identifiable.

### The dataset is mostly 1NF-compliant
Each table has a surrogate primary key (`student_id`, `submission_id`, etc.), and columns generally hold single values.

### Violations and Issues Found

**Issue 1 — All columns stored as TEXT**
In the raw SQLite import, `max_score`, `credit_hours`, `score`, `runtime_ms`, `memory_kb`, `similarity_score`, `case_no`, `points`, `is_hidden` are all stored as TEXT. Numeric data in text columns is a form of structural weakness — comparisons and arithmetic require casting, and invalid values (e.g., letters in a score field) cannot be caught by the DB engine.

*Fix applied in schema.sql:* Appropriate types assigned — INTEGER for counts/IDs, REAL for scores, DATE for dates, DATETIME for timestamps.

**Issue 2 — test_cases stores repeating structure per problem**
If test case data were embedded in the `problems` table as `input_1`, `output_1`, `input_2`, `output_2` … that would be a repeating group violating 1NF. The separate `test_cases` table correctly resolves this.

**Issue 3 — `raw_student_import` is not 1NF-compliant for production use**
The `batch_code` column stores the batch as a plain string (`BCA2025A`) rather than a foreign key. The same batch code can appear dozens of times in this table. This is acceptable only because it is a *staging* table — it is not intended for querying or joining.

---

## 2NF — Second Normal Form

**Requirement:** Must be in 1NF, and every non-key attribute must be fully functionally dependent on the entire primary key (no partial dependencies).

Partial dependencies only arise in tables with composite primary keys.

### Tables with composite PKs

**`contest_problems` — `(contest_id, problem_id)` is the composite PK**
- `problem_order` depends on the full composite key (the order of a problem is specific to a particular contest — it is not a property of the problem alone).
- No partial dependency. This table is in 2NF.

**`test_results` — composite candidate key `(submission_id, test_case_id)`**
- `result_status`, `runtime_ms`, `memory_kb`, `awarded_points` all depend on both the submission AND the test case.
- No partial dependency. This table is in 2NF.

**`attendance` — composite candidate key `(session_id, student_id)`**
- `attendance_status` and `marked_at` depend on both: attendance is specific to a student at a specific session.
- No partial dependency. This table is in 2NF.

**`enrollments` — composite candidate key `(student_id, course_id)`**
- `final_grade` and `enrollment_status` depend on the pair — they are not properties of the student or course alone.
- No partial dependency. This table is in 2NF.

### Example of a potential 2NF violation (avoided in our design)

If the `submissions` table included `student_full_name` and `student_email` (i.e., student data embedded alongside submission data), then those columns would be partially dependent on `student_id` alone — not on the full submission. We avoid this by keeping student data only in `students` and using FK references.

---

## 3NF — Third Normal Form

**Requirement:** Must be in 2NF, and no non-key attribute should be transitively dependent on the primary key (i.e., no A → B → C where B is non-key).

### Example 1 — `students` and `batches` (Transitive dependency resolved)

If we stored `program`, `start_date`, and `end_date` directly in the `students` table:

```
student_id → batch_id → program
student_id → batch_id → start_date
```

`program` and `start_date` are not directly about the student — they are about the batch. This is a transitive dependency. If a batch's program name changes, it would need to be updated in every student row.

*Fix:* `program`, `start_date`, `end_date` are stored only in `batches`. `students` references `batches.batch_id`.

### Example 2 — `problems` and `courses`

If `course_title` and `credit_hours` were stored in `problems`:

```
problem_id → course_id → course_title
```

`course_title` is not about the problem — it is about the course. Storing it in `problems` would create a transitive dependency.

*Fix:* Course details remain only in `courses`. `problems` references `courses.course_id`.

### Example 3 — `test_results` and `test_cases`

If `points` (the point value of the test case) were stored in `test_results`:

```
result_id → test_case_id → points
```

`points` is a property of the test case, not the result. If the point value changes, every result row would need updating.

*Fix:* `points` stays in `test_cases`. `awarded_points` in `test_results` is the actual points awarded for that submission (which may differ from the test case's full point value if partial scoring is applied).

---

## Redundancy Examples Found in Raw Data

| # | Redundancy / Issue | Table | Detail |
|---|---|---|---|
| 1 | Inconsistent status vocabulary | `contests` | `'done'` and `'completed'` used for the same state |
| 2 | Inconsistent submission status | `submissions` | `'OK'` used instead of `'Accepted'` |
| 3 | Typo in enum value | `students` | `'actve'` instead of `'active'` |
| 4 | `batch_code` denormalised | `raw_student_import` | Stored as plain text, not FK to `batches` |
| 5 | All types stored as TEXT | entire raw DB | Numeric/date columns stored as strings |

---

## Separation Improves Design — Examples

**Example 1 — Separating `test_cases` from `problems`**
Before: If test case data were columns in `problems` (e.g., `tc1_input`, `tc1_output`, `tc2_input` …), adding a new test case would require an ALTER TABLE. Querying which test cases are hidden would require scanning multiple columns. The separate `test_cases` table allows any number of test cases per problem without schema changes.

**Example 2 — Separating `enrollments` from `students` and `courses`**
Before: Embedding `course_id` and `final_grade` as repeated columns in `students` would mean a student enrolled in 5 courses needs 5 course columns — violating 1NF. The `enrollments` table allows unlimited course enrolments per student without structural changes.

---

## Normalization Level Achieved

| Normal Form | Status | Notes |
|---|---|---|
| 1NF | Achieved | Atomic values, typed columns, no repeating groups |
| 2NF | Achieved | No partial dependencies in composite-key tables |
| 3NF | Achieved | No transitive dependencies; all non-key columns depend directly on PK |
| BCNF | Approximately achieved | Every determinant in the schema is a candidate key |

---

## Trade-offs

- **`raw_student_import` is intentionally denormalised.** It is a staging table. Enforcing FK constraints here would prevent loading rows with unknown batch codes — defeating the purpose. Once validated, rows are promoted to `students`.

- **`operation_requests.target_table` is a plain text column,** not a FK. This is a deliberate design choice: the table references other tables generically. A proper FK cannot point to "any table" in relational SQL.

- **`graduation_year` in `students` is kept as a direct column** rather than normalised into a `programs` table. With only a year value (no other program-level attributes), a separate table would add complexity without benefit — this is an acceptable 3NF trade-off.
