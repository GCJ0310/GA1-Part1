# Assumptions

This document records all assumptions made during Part 1 (Relational Design, Keys & Normalization). Wherever the raw CSV data was ambiguous, inconsistent, or silent on a design decision, an assumption was made and documented here.

---

## A1 — Surrogate Keys Retained

**Assumption:** The existing surrogate IDs (`student_id`, `submission_id`, etc.) are treated as primary keys, even though natural keys (e.g., `roll_number`, `email`, `problem_code`) could serve as primary keys.

**Reason:** Surrogate keys are shorter, never change, and are safer for FK references. Natural keys like email can change over a student's lifecycle. The surrogate IDs already exist in the raw data, so retaining them avoids schema disruption.

---

## A2 — `contest_id` Nullable in `submissions`

**Assumption:** `submissions.contest_id` is allowed to be NULL.

**Reason:** In the raw data, 203 out of 2,501 submissions have an empty `contest_id` string. These represent practice submissions made outside any contest. A NULL FK is used to represent "no associated contest" rather than storing an empty string.

---

## A3 — Inconsistent Status Values Are Data Quality Issues, Not Schema Variants

**Assumption:** The following inconsistencies are data quality bugs, not intentional separate states:

| Table | Raw Value | Correct Value |
|---|---|---|
| `students` | `'actve'` | `'active'` |
| `contests` | `'done'` | `'completed'` |
| `submissions` | `'OK'` | `'Accepted'` |
| `regrade_requests` | `'done'` | `'closed'` |

**Reason:** Context makes clear these are the same states. They will be corrected in Part 3 (Data Integrity Audit). The clean schema CHECK constraints use the canonical values.

---

## A4 — `raw_student_import` Has No FK to `batches`

**Assumption:** `raw_student_import.batch_code` is stored as plain text with no FK constraint to `batches`.

**Reason:** Staging tables receive unvalidated external input. Several rows in `raw_student_import` reference batch codes (`BCA2025A`, `AIML2025A`) that do not exist in the `batches` table. Adding a FK would cause import failures. The validation step (tracked via `import_status`) is responsible for resolving batch codes before promotion to `students`.

---

## A5 — `is_active` and `is_hidden` Stored as INTEGER (0/1)

**Assumption:** Boolean flags are stored as INTEGER with CHECK (value IN (0,1)) rather than as TEXT 'true'/'false'.

**Reason:** SQLite has no native BOOLEAN type. INTEGER 0/1 is the SQLite convention and is compatible with all drivers. The raw CSV stores these as `'1'`/`'0'` strings, confirming this interpretation.

---

## A6 — `credit_hours` is an Integer

**Assumption:** `credit_hours` is an INTEGER (e.g., 3, 4) not a decimal.

**Reason:** All observed values in the raw data (`'3'`, `'4'`) are whole numbers. Academic credit hours are conventionally integers.

---

## A7 — `operation_requests` Uses Generic Text References

**Assumption:** `target_table` and `target_record_id` in `operation_requests` are plain TEXT columns with no FK constraint.

**Reason:** This table logs operations across any table in the database. SQL does not support a FK that dynamically references different tables. The text-based reference is the standard approach for generic audit logs.

---

## A8 — `test_results.result_status` Canonical Values

**Assumption:** The values `'Correct'` and `'Passed'` found in the raw data both mean a test case passed. The canonical value in the clean schema is `'Passed'`. Similarly, `'Failed'` is retained. `'Correct'` will be treated as a data quality issue in Part 3.

---

## A9 — `similarity_score` is a Percentage (0–100)

**Assumption:** `plagiarism_flags.similarity_score` represents a percentage between 0 and 100, not a 0–1 fraction.

**Reason:** All observed values (e.g., `69.35`, `74.41`) are in the range 0–100, consistent with a percentage representation.

---

## A10 — `graduation_year` is a 4-digit Year

**Assumption:** `graduation_year` in `students` stores the expected graduation year as a 4-digit integer (e.g., 2025, 2026).

**Reason:** All observed values are 4-digit years. Stored as INTEGER for arithmetic comparisons (e.g., filtering students graduating this year).
