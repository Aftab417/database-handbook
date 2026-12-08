# 11 — Built-in Functions

Chapter 06 covered **aggregate functions** (`COUNT`, `SUM`, `AVG`...), which collapse *many rows into one value*. This chapter covers **row functions**: they take values from **one row** and return one value **for that row** — the result has just as many rows as the input. MySQL ships hundreds of them; the ones below cover 95% of daily work.

## The worked dataset

The usual `students` table, with one twist: **Taha's city is `NULL`** — that's what makes the NULL-handling section visible.

```sql
INSERT INTO students(id, name, email, marks, city)
VALUES
(1, 'Aftab', 'aftab@gmail.com', 100, 'Islamabad'),
(2, 'Ali', 'ali@gmail.com', 96, 'Karachi'),
(3, 'Kashif', 'kashif@gmail.com', 81, 'Lahore'),
(4, 'Zakria', 'zakria@gmail.com', 78, 'Lahore'),
(5, 'Taha', 'taha@gmail.com', 92, NULL);
```

## String functions

| Function | What it does | Example | Result |
|----------|--------------|---------|--------|
| `CONCAT(a, b, ...)` | joins strings | `CONCAT(name, '!', city)` | `'Aftab!Islamabad'` |
| `UPPER(s)` / `LOWER(s)` | change case | `UPPER('Ali')` | `'ALI'` |
| `SUBSTRING(s, start, len)` | cut a piece (**1-based**) | `SUBSTRING('Kashif', 1, 3)` | `'Kas'` |
| `TRIM(s)` | strip spaces both ends | `TRIM('  hi  ')` | `'hi'` |
| `LENGTH(s)` | length in **bytes** | `LENGTH('Aftab')` | `5` |
| `CHAR_LENGTH(s)` | length in **characters** | `CHAR_LENGTH('Aftab')` | `5` |
| `REPLACE(s, from, to)` | substitute text | `REPLACE(email, 'gmail.com', 'collage.edu')` | `'ali@collage.edu'` |

Two details worth memorizing:

- **Positions start at 1.** `SUBSTRING(name, 0, 3)` returns an empty string, not the first three letters — SQL is not Python.
- **`LENGTH` counts bytes.** For plain ASCII they agree, but multi-byte characters (Urdu, emoji, accented letters) make `LENGTH` larger than `CHAR_LENGTH`. When you mean "how many characters", say `CHAR_LENGTH`.

## Numeric functions

| Function | What it does | Example | Result |
|----------|--------------|---------|--------|
| `ROUND(x)` | nearest integer | `ROUND(89.4)` | `89` |
| `ROUND(x, d)` | round to `d` decimals | `ROUND(2.567, 2)` | `2.57` |
| `CEIL(x)` | always round **up** | `CEIL(4.2)` | `5` |
| `FLOOR(x)` | always round **down** | `FLOOR(4.8)` | `4` |
| `ABS(x)` | distance from zero | `ABS(-15)` | `15` |
| `MOD(a, b)` | remainder of `a / b` | `MOD(10, 3)` | `1` |

`MOD` is the classic even/odd test: `MOD(id, 2) = 0` picks the even ids. Note that in MySQL plain `/` is *real* division (`10 / 3 = 3.3333`); integer division has its own operator, `10 DIV 3 = 3`.

## Date and time functions

| Function | What it does | Example result |
|----------|--------------|----------------|
| `NOW()` | current date **and time** | `2026-08-01 14:30:05` |
| `CURDATE()` | current date only | `2026-08-01` |
| `DATE_FORMAT(d, fmt)` | display a date your way | `'01 August 2026'` |
| `DATEDIFF(d1, d2)` | days between (**d1 minus d2**) | `DATEDIFF('2026-01-01','2025-12-25')` → `7` |
| `DATE_ADD(d, INTERVAL n unit)` | shift a date | `DATE_ADD(CURDATE(), INTERVAL 7 DAY)` |

The `DATE_FORMAT` codes you'll actually use: `%d` day (01–31), `%M` full month name, `%m` month number, `%Y` four-digit year, `%H:%i` hour:minute. Case matters — `%m` and `%M` are different things.

`DATE_ADD` takes any unit (`DAY`, `WEEK`, `MONTH`, `YEAR`); a negative interval (or `DATE_SUB`) goes backwards.

## NULL handling — IFNULL and COALESCE

`NULL` poisons most expressions (chapter 06's comparisons, and see the pitfall below), so you often want a fallback:

```sql
SELECT name, IFNULL(city, 'Unknown') AS city FROM students;
```

| name | city |
|-------|-----------|
| Aftab | Islamabad |
| Taha | Unknown |

- **`IFNULL(value, fallback)`** — two slots: the value, or the fallback if it is `NULL`.
- **`COALESCE(v1, v2, v3, ...)`** — any number of slots; returns the **first non-NULL**. `IFNULL` is just the two-argument special case; `COALESCE` is standard SQL and works in every database.

## Conditional — IF and CASE

**`IF(condition, then, else)`** handles a two-way split; **`CASE`** handles many branches, checked top to bottom, first match wins:

```sql
SELECT name, marks,
    CASE
        WHEN marks >= 90 THEN 'A'
        WHEN marks >= 80 THEN 'B'
        ELSE 'C'
    END AS grade
FROM students;
```

| name | marks | grade |
|--------|-------|-------|
| Aftab | 100 | A |
| Ali | 96 | A |
| Kashif | 81 | B |
| Zakria | 78 | C |
| Taha | 92 | A |

Because branches run in order, `WHEN marks >= 90` catching first means the `>= 80` branch only ever sees 80–89. Reversing the order (`>= 80` first) would grade everyone above 80 a 'B' — order the conditions from most to least specific. Without an `ELSE`, non-matching rows get `NULL`.

## Common pitfalls

- **`CONCAT` with a `NULL` argument returns `NULL`** — Taha's `CONCAT(name, ' from ', city)` is `NULL`, not `'Taha from '`. Wrap nullable columns: `CONCAT(name, ' from ', IFNULL(city, '?'))` (or use `CONCAT_WS`, which skips NULLs).
- **0-based thinking.** `SUBSTRING(..., 0, 3)` silently returns `''`. Start at 1.
- **`DATEDIFF` argument order.** It is *first minus second*; swapped arguments give a negative number, which an unlucky `WHERE ... > 0` then filters out.
- **`WHERE city = NULL` matches nothing.** Functions aside, the only correct NULL tests are `IS NULL` / `IS NOT NULL`.
- **Functions in `WHERE` disable indexes.** `WHERE UPPER(name) = 'ALI'` forces a full scan even if `name` is indexed — more on this in chapter 12.

## Try it

1. Produce `'ALI <ali@gmail.com>'`-style labels for every student using `CONCAT`, `UPPER`, and the email column.
2. Show each student's marks rounded to the nearest ten (hint: divide by 10, `ROUND`, multiply back).
3. Print today's date as `Friday, 01 August 2026` (look up `%W` in the `DATE_FORMAT` docs).
4. Add a `signup_date DATE` column, backfill some dates, and list students who signed up in the last 90 days using `DATE_ADD` or `DATEDIFF`.
5. Rewrite the `CASE` grading with the branches in the wrong order and predict every grade before running it.
