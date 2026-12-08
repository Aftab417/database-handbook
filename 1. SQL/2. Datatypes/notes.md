# 02 — SQL Data Types

Every column in a table has a **data type** that declares what kind of values it can hold. Choosing the right type matters: it controls how much storage a value takes, what operations are valid on it (you can't sum text), and what garbage the database will reject for you.

## Numeric types

### Integers

| Type | Storage | Range (signed) | Typical use |
|------|---------|----------------|-------------|
| `TINYINT` | 1 byte | -128 to 127 | flags, tiny counters |
| `SMALLINT` | 2 bytes | -32,768 to 32,767 | small counts |
| `INT` / `INTEGER` | 4 bytes | about -2.1 billion to 2.1 billion | ids, most whole numbers |
| `BIGINT` | 8 bytes | about ±9.2 quintillion | very large ids, big counters |

`INT` and `INTEGER` are the same type. Add `UNSIGNED` to shift the range to non-negative values only (e.g. `INT UNSIGNED` goes up to about 4.2 billion) — useful for ids that can never be negative.

### Decimal and floating-point

- **`DECIMAL(p, s)`** — *exact* fixed-point number. `p` is total digits, `s` is digits after the decimal point. `DECIMAL(10, 2)` holds up to 99999999.99. **Always use `DECIMAL` for money.**
- **`FLOAT`** and **`DOUBLE`** — *approximate* binary floating-point (4 and 8 bytes). Fast and compact, fine for scientific or sensor data, but they cannot represent values like 0.1 exactly.

```sql
price   DECIMAL(10, 2),   -- exact: money, grades, percentages
weight  DOUBLE            -- approximate: measurements
```

## Text (string) types

| Type | Behavior |
|------|----------|
| `CHAR(n)` | **Fixed** length; always stores exactly `n` characters, padding with spaces. Good for codes of known length (`CHAR(2)` country codes). |
| `VARCHAR(n)` | **Variable** length up to `n` characters; stores only what you insert. The default choice for names, emails, titles. |
| `TEXT` | Long free-form text (articles, descriptions), up to 65,535 bytes. |

Note: unlike `VARCHAR(n)`, **`TEXT` does not take a length limit** — instead MySQL provides sized variants: `TINYTEXT`, `TEXT`, `MEDIUMTEXT`, `LONGTEXT` (up to 4 GB). `TEXT` columns also can't have `DEFAULT` values and are clumsier to index, so prefer `VARCHAR` unless the content is genuinely long.

```sql
name  VARCHAR(50),
bio   TEXT
```

## Date and time types

| Type | Format | Example | Use |
|------|--------|---------|-----|
| `DATE` | `YYYY-MM-DD` | `2026-08-01` | birthdays, admission dates |
| `TIME` | `HH:MM:SS` | `14:30:00` | durations, times of day |
| `DATETIME` | `YYYY-MM-DD HH:MM:SS` | `2026-08-01 14:30:00` | event timestamps you control |
| `TIMESTAMP` | same format | `2026-08-01 14:30:00` | row created/updated tracking |
| `YEAR` | `YYYY` | `2026` | just a year |

(The correct spelling is `TIMESTAMP`, not "TIMESTEMP".)

**`DATETIME` vs `TIMESTAMP`:** `TIMESTAMP` is stored in UTC and converted to the session time zone on read; `DATETIME` is stored exactly as given, with no time zone logic. `TIMESTAMP` also has a limited range (1970–2038). A very common pattern:

```sql
created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
```

Date values are written as quoted strings: `'2026-08-01'`.

## Boolean

MySQL has no true boolean storage type — **`BOOLEAN` / `BOOL` are aliases for `TINYINT(1)`**. `TRUE` is stored as `1` and `FALSE` as `0`.

```sql
is_active BOOLEAN DEFAULT TRUE
```

Both `WHERE is_active = TRUE` and `WHERE is_active = 1` work.

## Binary data (files)

**`BLOB`** (Binary Large OBject) stores raw bytes — images, PDFs, audio. Like `TEXT` it comes in sizes: `TINYBLOB`, `BLOB`, `MEDIUMBLOB`, `LONGBLOB`.

In practice, storing big files inside the database is usually a mistake: it bloats the database and slows backups. The common pattern is to store the file on disk or object storage (like S3) and keep only its **path or URL** in a `VARCHAR` column.

## Extras

- **`JSON`** — MySQL has a native `JSON` type that validates the document on insert and supports functions like `JSON_EXTRACT()`. Good for flexible, semi-structured attributes.
- **`ENUM('a', 'b', 'c')`** — a MySQL type that restricts a column to a fixed list of string values, e.g. `status ENUM('pending', 'paid', 'shipped')`.
- **UUID** — MySQL has **no dedicated UUID column type**. Generate one with the `UUID()` function and store it as `CHAR(36)` (readable) or `BINARY(16)` (compact).
- **`XML`, `ARRAY`** — these exist in *other* databases (SQL Server has `XML`, PostgreSQL has arrays) but **not in MySQL**. In MySQL, use `JSON` for both jobs, or model a list as a separate related table (chapter 07).

## Choosing a type: quick rules

- Whole numbers: `INT`; huge ranges: `BIGINT`; never-negative: add `UNSIGNED`.
- Money and anything requiring exactness: `DECIMAL`, never `FLOAT`.
- Short text: `VARCHAR(n)` with a sensible limit; long text: `TEXT`.
- Points in time: `DATETIME` (or `TIMESTAMP` for auto-maintained audit columns); date only: `DATE`.
- Yes/no: `BOOLEAN`.
- Files: store a path/URL, not a `BLOB`, unless you have a specific reason.

## Common pitfalls

- **Using `FLOAT`/`DOUBLE` for money.** Floating-point rounding will eventually make totals come out wrong by a cent. Use `DECIMAL(10, 2)`.
- **`VARCHAR` limits that are too tight.** `email VARCHAR(20)` will truncate or reject many real email addresses; 100+ is a safer limit for emails and names.
- **Writing `TEXT(limit)`.** `TEXT` takes no limit — pick the sized variant (`MEDIUMTEXT`, etc.) or use `VARCHAR(n)`.
- **Forgetting quotes around dates.** `WHERE admission_date = 2026-08-01` is arithmetic (2026 minus 8 minus 1); you want `'2026-08-01'`.
- **Assuming `BOOLEAN` is special.** It is `TINYINT(1)` underneath, so nothing stops someone inserting `7`. Add `CHECK (is_active IN (0, 1))` if you need strictness.
