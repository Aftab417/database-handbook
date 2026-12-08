# 08 — JOINs

A **JOIN** combines rows from two or more tables based on a related column — usually a foreign key (chapter 07) matching a primary key. Since relationships split data across tables, JOINs are how you put it back together for reading.

## The worked dataset

All examples below use this tiny dataset. Note the deliberate loose ends: **Ahmad has no class** (`class_id` is `NULL`) and **class 3 has no students** — they're what make the join types differ.

```sql
CREATE DATABASE IF NOT EXISTS collage;
USE collage;

CREATE TABLE class (
    class_id INT PRIMARY KEY,
    class_name VARCHAR(50)
);

CREATE TABLE student (
    student_id INT PRIMARY KEY,
    name VARCHAR(50),
    class_id INT,
    FOREIGN KEY (class_id) REFERENCES class(class_id)
);

INSERT INTO class (class_id, class_name)
VALUES (1, 'first year'), (2, 'second year'), (3, 'third year');

INSERT INTO student (student_id, name, class_id)
VALUES
(21, 'Aftab', 1),
(22, 'Ali',   1),
(23, 'Ahmad', NULL);   -- not assigned to any class
```

## INNER JOIN — matching rows only

Returns only rows that have a match **in both tables**.

```sql
SELECT s.student_id, s.name, c.class_name
FROM student s
INNER JOIN class c ON s.class_id = c.class_id;
```

| student_id | name | class_name |
|------------|-------|------------|
| 21 | Aftab | first year |
| 22 | Ali | first year |

Ahmad (no class) and third year (no students) both vanish. `s` and `c` are **table aliases** — with two tables in play, prefix columns (`s.name`) so it's unambiguous where each comes from.

## LEFT JOIN — all of the left table

Returns **all rows of the left table**, plus matching rows of the right table; where there is no match, the right side's columns are `NULL`.

```sql
SELECT s.student_id, s.name, c.class_name
FROM student s
LEFT JOIN class c ON s.class_id = c.class_id;
```

| student_id | name | class_name |
|------------|-------|------------|
| 21 | Aftab | first year |
| 22 | Ali | first year |
| 23 | Ahmad | NULL |

"Left" = the table before the `JOIN` keyword. Classic use: "show all students, *with* their class if they have one" — or, filtered with `WHERE c.class_id IS NULL`, "find students without a class".

## RIGHT JOIN — all of the right table

Mirror image: **all rows of the right table**, matches from the left, `NULL` where none.

```sql
SELECT s.student_id, s.name, c.class_name
FROM student s
RIGHT JOIN class c ON s.class_id = c.class_id;
```

| student_id | name | class_name |
|------------|-------|-------------|
| 21 | Aftab | first year |
| 22 | Ali | first year |
| NULL | NULL | second year |
| NULL | NULL | third year |

Every `RIGHT JOIN` can be rewritten as a `LEFT JOIN` with the tables swapped; many teams standardize on `LEFT JOIN` only, for readability.

## FULL (OUTER) JOIN — everything from both sides

All rows from both tables, matched where possible. **MySQL has no `FULL OUTER JOIN` keyword** — emulate it as `LEFT JOIN` results `UNION` `RIGHT JOIN` results (the `UNION` removes the doubly-matched middle rows):

```sql
SELECT s.student_id, s.name, c.class_name
FROM student s
LEFT JOIN class c ON s.class_id = c.class_id
UNION
SELECT s.student_id, s.name, c.class_name
FROM student s
RIGHT JOIN class c ON s.class_id = c.class_id;
```

| student_id | name | class_name |
|------------|-------|-------------|
| 21 | Aftab | first year |
| 22 | Ali | first year |
| 23 | Ahmad | NULL |
| NULL | NULL | second year |
| NULL | NULL | third year |

Note it must be one `LEFT` **and one `RIGHT`** — two identical LEFT JOINs unioned together (an easy copy-paste slip, present in the original rough notes) just gives you the LEFT JOIN back.

## CROSS JOIN — every combination

No `ON` condition: pairs **every** row of one table with **every** row of the other (the Cartesian product). 3 students × 3 classes = 9 rows.

```sql
SELECT s.name, c.class_name
FROM student s
CROSS JOIN class c;
```

Rarely wanted directly (sizes explode fast), but useful for generating combinations — e.g. every (size, color) variant of a product.

## SELF JOIN — a table joined with itself

Some relationships point back into the same table: an employee's manager is also an employee. Join the table to itself using **two different aliases**:

```sql
CREATE TABLE employee (
    emp_id INT PRIMARY KEY,
    name VARCHAR(50),
    manager_id INT   -- references employee.emp_id
);

INSERT INTO employee VALUES
(1, 'Sara', NULL), (2, 'Bilal', 1), (3, 'Hina', 1);

SELECT e.name AS employee, m.name AS manager
FROM employee e
LEFT JOIN employee m ON e.manager_id = m.emp_id;
```

| employee | manager |
|----------|---------|
| Sara | NULL |
| Bilal | Sara |
| Hina | Sara |

## Joining three or more tables

Chain JOIN clauses; each new table needs its own `ON` condition. With the `course` and `student_course` tables from chapter 07, "who takes what" is a double hop through the junction table:

```sql
SELECT s.name, c.class_name, cr.course_name
FROM student s
INNER JOIN class class_tbl   ON s.class_id = class_tbl.class_id
INNER JOIN student_course sc ON s.student_id = sc.student_id
INNER JOIN course cr         ON sc.course_id = cr.course_id;
```

Mixing types is fine too — e.g. `LEFT JOIN` the optional class but `INNER JOIN` required enrollment rows.

## Choosing a join

| You want... | Use |
|-------------|-----|
| only rows that match on both sides | `INNER JOIN` |
| all left rows, matches where they exist | `LEFT JOIN` |
| all right rows, matches where they exist | `RIGHT JOIN` (or swap and use LEFT) |
| everything from both sides | LEFT `UNION` RIGHT (no FULL JOIN in MySQL) |
| every combination | `CROSS JOIN` |
| rows related to other rows in the same table | self join with two aliases |

## Common pitfalls

- **Forgetting the `ON` clause** (or joining on the wrong columns) turns your join into an accidental Cartesian product — row counts explode.
- **Filtering the outer side in `WHERE`.** `LEFT JOIN class c ... WHERE c.class_name = 'first year'` silently discards the NULL rows, turning your LEFT JOIN into an INNER JOIN. Conditions on the right table belong in the `ON` clause if you want to keep unmatched left rows.
- **Ambiguous column errors.** If both tables have `class_id`, a bare `class_id` in `SELECT` fails — always prefix with the alias.
- **Emulated FULL JOIN with two identical halves.** One side must be `LEFT`, the other `RIGHT`.

## Try it

1. Build the dataset and run all six join types; check each result against the tables above before running.
2. Write the "students without a class" query using `LEFT JOIN ... WHERE ... IS NULL`.
3. Using chapter 07's junction table, list each course with a count of enrolled students — including courses with zero (hint: LEFT JOIN from `course`, `COUNT(sc.student_id)`).
