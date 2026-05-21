# Part 1 — Relational Design, Keys & Normalization

**CodeJudge Platform Database Assignment**

## Overview

This repository contains the Part 1 submission for the DBMS assignment based on the CodeJudge platform dataset. The goal is to understand the raw CSV data, design a normalised relational schema, identify keys and constraints, and justify all design decisions.

## Repository Structure

| File | Contents |
|---|---|
| `schema.sql` | DDL — `CREATE TABLE` statements for all 16 tables with proper types, PKs, FKs, UNIQUE, NOT NULL, and CHECK constraints |
| `schema_explanation.md` | Task 1 — What each table represents, what each column means, where data is repeated or non-normalised |
| `keys_and_relationships.md` | Tasks 2 & 3 — Entity identification, primary keys, candidate keys, alternate keys, foreign keys, composite keys, and all constraints |
| `normalization_notes.md` | Task 4 — 1NF/2NF/3NF analysis, redundancy examples, functional dependencies, and trade-offs |
| `erd.md` | Task 6 — Mermaid ERD (renders on GitHub) showing all tables, PKs, FKs, and relationships |
| `assumptions.md` | All assumptions made where the raw data was ambiguous or inconsistent |

## Dataset Summary

The dataset is a raw export from **CodeJudge**, an online coding-judge platform. It contains **16 tables** covering:

- Academic structure: `batches`, `courses`, `enrollments`
- Student management: `students`, `raw_student_import`
- Problem management: `problems`, `test_cases`
- Contest management: `contests`, `contest_problems`
- Submission & evaluation: `submissions`, `test_results`
- Attendance: `sessions`, `attendance`
- Academic workflow: `regrade_requests`, `plagiarism_flags`, `operation_requests`

## How to Run the Schema

### Option 1 — VS Code with SQLite Extension (Recommended)

1. Install the **SQLite** extension in VS Code:
   - Open Extensions (`Ctrl+Shift+X`)
   - Search for `alexcvzz.vscode-sqlite`
   - Install it

2. Open `schema.sql` in VS Code

3. Right-click in the editor → **"Run Query"** → Select or create a `.db` file

### Option 2 — Python (No extensions needed)

Run the included helper script:

```bash
python run_schema.py
```

This creates `codejudge_clean.db` in the current directory with all tables created.

### Option 3 — DB Browser for SQLite

1. Open DB Browser for SQLite
2. New Database → save as `codejudge_clean.db`
3. Go to **Execute SQL** tab
4. Paste the contents of `schema.sql` and click Run

## Key Design Decisions

- All surrogate keys (`batch_id`, `student_id`, etc.) are retained as PKs
- Natural keys (`roll_number`, `email`, `problem_code`, `course_code`, `batch_code`) are enforced as UNIQUE
- `submissions.contest_id` is nullable — representing practice submissions outside any contest
- `raw_student_import` deliberately has no FK to `batches` — it is a staging table
- All data quality issues found in the raw CSV (typos, inconsistent status values) are documented in `assumptions.md` and will be repaired in Part 3

## Normal Forms

The clean schema satisfies **3NF**:
- **1NF**: Atomic values, typed columns, no repeating groups
- **2NF**: No partial dependencies in composite-key tables
- **3NF**: No transitive dependencies — all non-key columns depend directly on their table's PK
