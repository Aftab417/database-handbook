# 12 — Indexes and Performance

Without an index, `WHERE city = 'Lahore'` makes MySQL read **every row** of the table — a *full table scan*. Fine for five rows; disastrous for five million. An **index** is a separate, sorted lookup structure (a **B-tree**) that maps column values to row locations — like a book's index: instead of reading every page for "JOINs", you look it up alphabetically and jump straight there.

The trade is fundamental: **indexes make reads faster and writes slower**, because every `INSERT`, `UPDATE`, and `DELETE` must also update each index. Indexing is the art of paying that cost only where it earns its keep.

## Indexes you already have

You have been using indexes since chapter 04 without noticing:

- **`PRIMARY KEY`** — always indexed; it *is* the table's main lookup structure in InnoDB.
- **`UNIQUE`** columns — MySQL creates an index automatically (checking uniqueness without one would need a full scan per insert).
- **`FOREIGN KEY`** columns — MySQL indexes these too, so joins on them are fast.

See what a table has:

```sql
SHOW INDEX FROM students;
```

## CREATE INDEX and DROP INDEX

```sql
CREATE INDEX idx_city ON students(city);

DROP INDEX idx_city ON students;
```

Naming convention: `idx_<column>` (or `idx_<table>_<column>` in bigger projects). Index the columns that appear in your **`WHERE` clauses and `JOIN ... ON` conditions** — the *filtering* columns, not the columns you merely display.

## Unique indexes

```sql
CREATE UNIQUE INDEX idx_email ON students(email);
```

A unique index is a regular index **plus a constraint**: inserting a duplicate now fails with *"Duplicate entry"*. Declaring a column `UNIQUE` at `CREATE TABLE` time (chapter 04) and creating a unique index afterwards produce the same thing — the constraint is *implemented* by the index.

## Composite indexes

One index can cover several columns:

```sql
CREATE INDEX idx_city_marks ON students(city, marks);
```

Think of it as sorted **by city first, then by marks within each city** — like a phone book sorted by last name, then first name. That ordering gives the **leftmost prefix rule**:

| Query filters on | Uses `(city, marks)`? |
|------------------|-----------------------|
| `city` and `marks` | yes — the ideal case |
| `city` alone | yes — it's the leftmost column |
| `marks` alone | **no** — like searching a phone book by first name |

So column order matters: put the column you filter by *on its own* most often first. And a composite index on `(city, marks)` makes a separate index on `city` redundant.

## Reading EXPLAIN

Put `EXPLAIN` in front of any `SELECT` and MySQL shows its **execution plan** instead of running the query:

```sql
EXPLAIN SELECT * FROM students WHERE city = 'Lahore';
```

The three columns to read first:

| Column | Meaning |
|--------|---------|
| `type` | how the table is accessed (see below) |
| `key` | which index was actually chosen (`NULL` = none) |
| `rows` | estimated rows to examine — the number you are trying to shrink |

Common `type` values, best to worst:

| type | Meaning |
|------|---------|
| `const` | primary/unique key lookup — one row, instant |
| `ref` | index lookup on a non-unique index — a few rows |
| `range` | index scan over a range (`BETWEEN`, `>`, `LIKE 'abc%'`) |
| `index` | scans the whole index (better than the table, still a scan) |
| `ALL` | **full table scan** — the red flag on large tables |

The workflow is always the same: query slow → `EXPLAIN` it → see `type: ALL` and `key: NULL` → add an index on the filtering column → `EXPLAIN` again and watch `type` become `ref` and `rows` collapse.

## When indexes hurt (or do nothing)

- **Write-heavy tables.** Every extra index taxes every `INSERT`/`UPDATE`/`DELETE`. A logging table with six indexes spends more time indexing than logging.
- **Low-selectivity columns.** An index on a `gender` or `is_active` column that splits the table in half barely helps — MySQL may rightly ignore it and scan anyway.
- **Tiny tables.** Scanning 50 rows is faster than an index round-trip; `EXPLAIN` will show `ALL` and that is *fine* here.
- **Functions on the indexed column.** `WHERE UPPER(city) = 'LAHORE'` cannot use `idx_city` — the index stores `city`, not `UPPER(city)`. Rewrite the condition on the bare column (or add a functional index).
- **Leading-wildcard `LIKE`.** `LIKE '%bad'` cannot use the sorted order; `LIKE 'Isl%'` can.
- **Indexing everything "just in case".** Unused indexes cost storage and write speed forever and earn nothing. Add indexes in response to real, `EXPLAIN`-verified slow queries.

## Common pitfalls

- **Indexing displayed columns instead of filtering columns.** `SELECT name, email ... WHERE city = ...` needs an index on `city`, not on `name` or `email`.
- **Wrong composite order.** `(marks, city)` does nothing for `WHERE city = 'Lahore'` — leftmost prefix again.
- **Testing on tiny data.** With five rows *everything* is instant and `EXPLAIN` may ignore your index. Judge index decisions with realistic row counts.
- **Forgetting the write cost.** If bulk loads got slow after "index week", drop the ones whose `key` never appears in your `EXPLAIN` output.
- **Expecting `DROP INDEX` alone.** MySQL's syntax is `DROP INDEX idx_name ON table_name` — the table name is required.

## Try it

1. Build the table, run `EXPLAIN SELECT * FROM students WHERE city = 'Lahore'` before and after `CREATE INDEX idx_city`, and compare `type`, `key`, and `rows`.
2. Create the composite `(city, marks)` index and verify all three rows of the leftmost-prefix table above with `EXPLAIN`.
3. Try to insert a duplicate email past the unique index and read the error.
4. Write one query with `LIKE 'Isl%'` and one with `LIKE '%bad'`; confirm with `EXPLAIN` which one uses the index.
5. Generate a few thousand rows (`INSERT ... SELECT` from the table onto itself a few times, adjusting ids) and repeat exercise 1 — the `rows` difference finally becomes dramatic.
