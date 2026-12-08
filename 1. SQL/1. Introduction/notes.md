# 01 — Databases, DBMS and SQL

## What is a database?

A **database** is an organized collection of structured information, stored electronically in a computer system. "Organized" is the key word: instead of scattering data across text files, a database stores it in a predictable structure so it can be searched, filtered, updated, and related to other data efficiently.

In a **relational database** (the kind this handbook covers), that structure is the **table**:

- A **table** represents one kind of thing (`students`, `orders`, `products`).
- Each **row** (also called a *record*) is one instance of that thing — one student, one order.
- Each **column** (also called a *field* or *attribute*) is one piece of information about it — `name`, `email`, `marks`.

| id | name | email | marks |
|----|-------|------------------|-------|
| 1 | Aftab | aftab@gmail.com | 99 |
| 2 | Ali | ali@gmail.com | 98 |

Tables can be **related** to each other through shared columns (chapter 07), which is where the name *relational* comes from.

## What is a DBMS?

A **DBMS (Database Management System)** is the software that manages databases. You never touch the raw files on disk — you talk to the DBMS, and it handles:

- **Storage, retrieval, and update** — physically writing data, finding it fast (using indexes), and changing it safely.
- **Security and backup** — user accounts, permissions on who can read or change what, and recovery from crashes.
- **Concurrency control** — many users (or app processes) reading and writing at the same time without corrupting each other's work.
- **Integrity enforcement** — rules like "this column can never be empty" or "this value must exist in another table" are enforced by the DBMS itself, not left to application code.

Popular relational DBMSs:

| DBMS | Notes |
|------|-------|
| **MySQL** | Widely used open-source DBMS; the dialect used throughout this handbook |
| **PostgreSQL** | Open source, very standards-compliant, rich feature set |
| **SQLite** | Serverless — the whole database is a single file; embedded in apps |
| **SQL Server** | Microsoft's commercial DBMS |
| **Oracle** | Commercial, common in large enterprises |

A precise distinction worth remembering: MySQL is not "a database" — it is a DBMS. The *database* is the collection of data it manages. In everyday speech the terms blur, and that's fine, but the difference matters when reading documentation.

## What is SQL?

**SQL (Structured Query Language)** is the standard language used to manage and communicate with relational databases. With SQL you can:

- Create databases and tables (define structure)
- Insert new data
- Read (query) data
- Update and delete data
- Control permissions and security

SQL is **declarative**: you describe *what* you want ("all students with marks above 80, sorted by name") and the DBMS figures out *how* to get it. You do not write loops over rows.

```sql
SELECT name, marks
FROM students
WHERE marks > 80
ORDER BY name;
```

### Standard vs dialect

SQL is an ISO/ANSI standard, but every DBMS adds its own extensions and quirks — a **dialect**. `LIMIT`, `SHOW TABLES`, and `AUTO_INCREMENT` are MySQL-flavored; PostgreSQL and SQL Server do some of these differently. The core (`SELECT`, `INSERT`, `UPDATE`, `DELETE`, `JOIN`) is portable; the edges are not. These notes stay consistently in **MySQL**.

## How the pieces fit together

```text
Your app / SQL client
        |
        |  SQL statements
        v
      DBMS  (MySQL server)
        |
        |  manages files, indexes, users, transactions
        v
    Databases -> Tables -> Rows and Columns
```

One MySQL server can host many databases; each database holds many tables.

## Writing SQL: basic conventions

- Statements end with a **semicolon** `;`.
- Keywords are **case-insensitive** (`select` = `SELECT`), but the convention is UPPERCASE keywords and lowercase identifiers — it makes queries much easier to scan.
- Comments: `-- single line` or `/* multi-line */`.
- String values use **single quotes**: `'Lahore'`.

```sql
-- This whole line is a comment
SELECT * FROM students;  -- comments can follow a statement too
```

## Common pitfalls

- **Confusing database and DBMS.** MySQL is the management software; `company` or `collage` is the database it manages.
- **Table name case-sensitivity.** On Windows, MySQL table names are case-insensitive; on Linux they are case-sensitive by default. Pick one casing style (lowercase is safest) and stick to it, or code that works on your machine may break on a Linux server.
- **Double quotes for strings.** Standard SQL reserves double quotes for identifiers. MySQL is lenient, but write `'text'` with single quotes so your habits transfer to other databases.
- **Expecting SQL knowledge to be 100% portable.** The core carries over between DBMSs, but always check the dialect for things like limiting rows, auto-incrementing IDs, and date functions.

## What's next

Before creating tables you need to know what kinds of values a column can hold — that is chapter 02, **SQL Data Types**.
