# Entity Relationship Diagram

The diagram below uses Mermaid ERD syntax. It renders automatically on GitHub.

```mermaid
erDiagram

    batches {
        TEXT batch_id PK
        TEXT batch_code UK
        TEXT program
        DATE start_date
        DATE end_date
        TEXT batch_status
    }

    courses {
        TEXT course_id PK
        TEXT course_code UK
        TEXT course_title
        TEXT course_status
        INTEGER credit_hours
    }

    students {
        TEXT student_id PK
        TEXT roll_number UK
        TEXT full_name
        TEXT email UK
        TEXT batch_id FK
        DATE admission_date
        TEXT enrollment_status
        INTEGER graduation_year
    }

    enrollments {
        TEXT enrollment_id PK
        TEXT student_id FK
        TEXT course_id FK
        DATE enrolled_on
        TEXT enrollment_status
        TEXT final_grade
    }

    problems {
        TEXT problem_id PK
        TEXT course_id FK
        TEXT problem_code UK
        TEXT title
        TEXT difficulty
        INTEGER max_score
        DATE created_at
        INTEGER is_active
    }

    test_cases {
        TEXT test_case_id PK
        TEXT problem_id FK
        INTEGER case_no
        TEXT input_label
        TEXT expected_output_label
        INTEGER points
        INTEGER is_hidden
    }

    contests {
        TEXT contest_id PK
        TEXT course_id FK
        TEXT contest_title
        DATETIME start_time
        DATETIME end_time
        TEXT contest_status
    }

    contest_problems {
        TEXT contest_id FK
        TEXT problem_id FK
        INTEGER problem_order
    }

    submissions {
        TEXT submission_id PK
        TEXT student_id FK
        TEXT problem_id FK
        TEXT contest_id FK
        TEXT language
        DATETIME submitted_at
        TEXT status
        REAL score
        INTEGER runtime_ms
    }

    test_results {
        TEXT result_id PK
        TEXT submission_id FK
        TEXT test_case_id FK
        TEXT result_status
        INTEGER runtime_ms
        INTEGER memory_kb
        REAL awarded_points
    }

    sessions {
        TEXT session_id PK
        TEXT course_id FK
        TEXT session_title
        DATE session_date
        TEXT session_type
    }

    attendance {
        TEXT attendance_id PK
        TEXT session_id FK
        TEXT student_id FK
        TEXT attendance_status
        DATETIME marked_at
    }

    regrade_requests {
        TEXT request_id PK
        TEXT submission_id FK
        TEXT student_id FK
        DATETIME requested_at
        TEXT reason
        TEXT request_status
        DATETIME resolved_at
    }

    plagiarism_flags {
        TEXT flag_id PK
        TEXT submission_id FK
        TEXT matched_submission_id FK
        REAL similarity_score
        TEXT flag_status
        DATETIME created_at
    }

    raw_student_import {
        TEXT raw_row_id PK
        TEXT roll_number
        TEXT full_name
        TEXT email
        TEXT batch_code
        TEXT admission_date
        TEXT import_status
        TEXT import_notes
    }

    operation_requests {
        TEXT operation_id PK
        TEXT requested_by
        TEXT operation_type
        TEXT target_table
        TEXT target_record_id
        DATETIME requested_at
        TEXT reason
        TEXT approval_status
        DATETIME executed_at
    }

    %% ── Relationships ──────────────────────────────────────────

    batches        ||--o{ students          : "has"
    courses        ||--o{ enrollments       : "offered in"
    students       ||--o{ enrollments       : "enrolled"
    courses        ||--o{ problems          : "contains"
    problems       ||--o{ test_cases        : "evaluated by"
    courses        ||--o{ contests          : "hosts"
    contests       ||--o{ contest_problems  : "includes"
    problems       ||--o{ contest_problems  : "appears in"
    students       ||--o{ submissions       : "submits"
    problems       ||--o{ submissions       : "answered by"
    contests       |o--o{ submissions       : "within (optional)"
    submissions    ||--o{ test_results      : "produces"
    test_cases     ||--o{ test_results      : "evaluated in"
    courses        ||--o{ sessions          : "schedules"
    sessions       ||--o{ attendance        : "recorded in"
    students       ||--o{ attendance        : "attends"
    submissions    ||--o{ regrade_requests  : "disputed by"
    students       ||--o{ regrade_requests  : "raises"
    submissions    ||--o{ plagiarism_flags  : "flagged as"
```

---

## Relationship Legend

| Symbol | Meaning |
|---|---|
| `\|\|` | Exactly one (mandatory) |
| `o\|` | Zero or one (optional) |
| `\|\|--o{` | One-to-many (mandatory on left, many on right) |
| `o{` | Zero or many |

## Key Structural Notes

- **`enrollments`** resolves the many-to-many between `students` and `courses`
- **`contest_problems`** resolves the many-to-many between `contests` and `problems`
- **`submissions.contest_id`** is optional (`o|`) — a submission can exist outside a contest (practice mode)
- **`plagiarism_flags`** has two separate FK references into `submissions` — one for each side of the flagged pair
- **`raw_student_import`** and **`operation_requests`** are administrative tables with no FK links to core entities
