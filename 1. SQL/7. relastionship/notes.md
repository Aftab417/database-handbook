# 07 — Relationships and Foreign Keys

Real data rarely lives in one table. Students belong to classes, orders belong to customers, posts have authors. Relational databases model these connections with **foreign keys**, and the shape of the connection falls into one of three patterns: **1:1**, **1:N**, or **M:N**.

## What is a foreign key?

A **foreign key (FK)** is a column (or set of columns) in one table that **references the primary key of another table**. The DBMS then enforces **referential integrity**: you cannot insert a row pointing at a parent that doesn't exist, and you cannot silently orphan children by deleting their parent.

- The referenced table is the **parent** (e.g. `class`).
- The referencing table is the **child** (e.g. `student`, which carries `class_id`).

```sql
CREATE DATABASE IF NOT EXISTS collage;
USE collage;

CREATE TABLE class (
    class_id INT PRIMARY KEY,
    class_name VARCHAR(50)
);

INSERT INTO class (class_id, class_name)
VALUES (1, 'first year'), (2, 'second year');

CREATE TABLE student (
    student_id INT PRIMARY KEY,
    name VARCHAR(50),
    class_id INT,
    FOREIGN KEY (class_id) REFERENCES class(class_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);

INSERT INTO student (student_id, name, class_id)
VALUES
(21, 'Aftab', 1),
(22, 'Ali',   1),
(23, 'Ahmad', 2);
```

Now `INSERT INTO student VALUES (24, 'Sara', 9);` **fails** — there is no class 9. That's the FK doing its job.

Syntax details that bite (both were bugs in the original rough notes):

- Multiple `FOREIGN KEY` clauses in one `CREATE TABLE` are separated by a **comma**, like any other column/constraint entry.
- An `INSERT` must supply values matching its column list exactly — `(22, 'Ali', , 11)` with an empty slot is a syntax error; use `NULL` explicitly if the value is unknown.

## The three relationship types

### One-to-many (1:N) — the workhorse

One class has many students; each student belongs to exactly one class. **The FK lives on the "many" side** (`student.class_id`). The example above is 1:N. Almost every relationship you model will be this one.

### One-to-one (1:1)

One student has one ID card. Structurally it's a 1:N where the FK is additionally constrained to be **UNIQUE**, so each parent can be referenced at most once:

```sql
CREATE TABLE id_card (
    card_id INT PRIMARY KEY,
    student_id INT UNIQUE,                -- UNIQUE turns 1:N into 1:1
    issue_date DATE,
    FOREIGN KEY (student_id) REFERENCES student(student_id)
);
```

Used to split off optional or sensitive columns, or very wide rows.

### Many-to-many (M:N)

One student takes many courses; one course has many students. **No FK on either table can express this** — putting `course_id` on `student` would limit each student to one course. The fix is a third table, a **junction table** (also called a join/bridge/associative table), holding one row per (student, course) pair:

```sql
CREATE TABLE course (
    course_id INT PRIMARY KEY,
    course_name VARCHAR(50)
);

INSERT INTO course (course_id, course_name)
VALUES (11, 'Biology'), (12, 'Math'), (13, 'Computer');

CREATE TABLE student_course (
    student_id INT,
    course_id INT,
    PRIMARY KEY (student_id, course_id),   -- composite PK: each pair only once
    FOREIGN KEY (student_id) REFERENCES student(student_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    FOREIGN KEY (course_id) REFERENCES course(course_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

INSERT INTO student_course (student_id, course_id)
VALUES
(21, 11), (21, 12),   -- Aftab takes Biology and Math
(22, 13),             -- Ali takes Computer
(23, 11);             -- Ahmad takes Biology
```

The **composite primary key** `(student_id, course_id)` prevents enrolling the same student in the same course twice. An M:N is really just **two 1:N relationships meeting in the middle**.

| Relationship | Where the FK lives | Example |
|--------------|--------------------|---------|
| 1:1 | either side, with `UNIQUE` | student — id_card |
| 1:N | the "many" side | class — students |
| M:N | a junction table with two FKs | students — courses |

## ON DELETE / ON UPDATE actions

What should happen to child rows when their parent's key is deleted or changed? You declare it on the FK:

| Action | On parent delete... |
|--------|---------------------|
| `RESTRICT` / `NO ACTION` | **refuse** the delete while children exist (MySQL default; the two are equivalent in MySQL) |
| `CASCADE` | delete the child rows too |
| `SET NULL` | keep the children, set their FK column to `NULL` (column must allow NULL) |
| `SET DEFAULT` | in the standard, set the FK to its default — **rejected by MySQL's InnoDB engine**, so avoid it in MySQL |

`ON UPDATE` takes the same actions, applied when the parent's *key value* changes. `ON UPDATE CASCADE` quietly rewrites the children's FK to match — harmless and handy, though with `AUTO_INCREMENT` keys the parent key rarely changes anyway.

Choosing:

- `CASCADE` when children are meaningless without the parent (order items of a deleted order, junction rows).
- `SET NULL` when children should survive the parent (posts whose author deleted their account become "anonymous").
- `RESTRICT` when a delete with existing children is probably a mistake and should be a conscious, two-step action. When in doubt, `RESTRICT` — it's the safe default.

```sql
FOREIGN KEY (class_id) REFERENCES class(class_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
```

## Common pitfalls

- **Creating the child table first.** The parent (`class`, `course`) must exist before an FK can reference it. Order your `CREATE TABLE` statements parent-first (and drop child-first).
- **Type mismatch.** The FK column and the referenced PK must have matching types — `INT` referencing `BIGINT`, or mismatched `UNSIGNED`, fails with errno 150/3780.
- **Missing comma between constraint clauses**, or leaving a value slot empty in an `INSERT` instead of writing `NULL`.
- **Cascade chains.** `ON DELETE CASCADE` on several linked tables means one `DELETE` can silently fan out across the schema. Know your chains before enabling it everywhere.
- **Forgetting the composite PK on junction tables** — without it, duplicate enrollments creep in.

## Try it

1. Build `class`, `student`, `course`, and `student_course` exactly as above.
2. Try inserting a student with `class_id = 9` and read the FK error.
3. `DELETE FROM class WHERE class_id = 1;` — check which students disappeared (CASCADE) and explain why.
4. Rebuild `student` with `ON DELETE SET NULL` and repeat step 3; compare the outcome.
