# Database Handbook

Personal study notes for working with relational databases from a Python backend developer's point of view. The handbook has two parts:

- **Part I — SQL (chapters 01–13).** Raw SQL in the **MySQL** dialect: what databases and DBMSs are, data types, the five families of SQL commands, then hands-on chapters on DDL, DML, DQL, relationships, JOINs, views, subqueries, built-in functions, indexes, and transactions. Every chapter has runnable examples and sample result tables.
- **Part II — ORM with SQLAlchemy (chapters 14–19).** The same ideas expressed in Python with **SQLAlchemy**: engine and session basics, defining tables as classes, inserting/updating/deleting through the ORM, querying, modeling relationships, and evolving the schema with Alembic migrations.

The two parts mirror each other on purpose: chapter 15 (ORM DDL) is the Python version of chapter 04 (SQL DDL), chapter 16 mirrors 05, chapter 17 mirrors 06, chapter 18 mirrors 07–08, and chapter 19 (migrations) picks up where chapter 04's `ALTER TABLE` and chapter 13's "DDL cannot be rolled back" leave off. Learn the SQL first — the ORM makes far more sense when you can picture the SQL it generates.

## Roadmap

| # | Chapter | Folder |
|---|---------|--------|
| 01 | Databases, DBMS and SQL | `1. SQL\1. Introduction` |
| 02 | SQL Data Types | `1. SQL\2. Datatypes` |
| 03 | Types of SQL Commands | `1. SQL\3. sql-commands-types` |
| 04 | DDL: Creating and Changing Tables | `1. SQL\4. DDL` |
| 05 | DML: Inserting, Updating, Deleting | `1. SQL\5. DML` |
| 06 | DQL: Querying with SELECT | `1. SQL\6. DQL` |
| 07 | Relationships and Foreign Keys | `1. SQL\7. relastionship` |
| 08 | JOINs | `1. SQL\8. JOINS` |
| 09 | Views | `1. SQL\9. VIEWS` |
| 10 | Subqueries | `1. SQL\10. Subqueries` |
| 11 | Built-in Functions | `1. SQL\11. Built-in Functions` |
| 12 | Indexes and Performance | `1. SQL\12. Indexes` |
| 13 | Transactions (TCL) | `1. SQL\13. Transactions` |
| 14 | ORM Basics: SQLAlchemy and the Engine | `2. ORM\Basics of ORM` |
| 15 | ORM DDL: Models and Table Creation | `2. ORM\DDL` |
| 16 | ORM DML: Insert, Update, Delete | `2. ORM\DML` |
| 17 | ORM DQL: Querying | `2. ORM\DQL` |
| 18 | ORM Relationships | `2. ORM\relationships` |
| 19 | Migrations with Alembic | `2. ORM\migrations` |

Each folder contains the practice file (`.sql` or `.py`) plus a `notes.md` with the cleaned-up explanation. (Chapter 19 is notes-only — its "practice file" is the Alembic project you scaffold yourself.)

## How to study

1. **Go in order.** Chapters build on each other — DQL assumes the table from the DML chapter, JOINs assume the foreign keys from chapter 07, subqueries and indexes reuse the DQL dataset, and chapter 19 assumes the models from chapter 15.
2. **Type every example.** Open MySQL Workbench (or the `mysql` CLI), create the practice database, and run each statement yourself. Reading SQL is not the same as writing it.
3. **Predict before you run.** Before executing a query, write down the result table you expect. Being wrong is where the learning happens.
4. **Break things.** Drop the `WHERE` from a `DELETE` on a scratch table, violate a `CHECK` constraint, insert a duplicate primary key — read the error messages carefully.
5. **After Part I, redo Part II's examples** and, for each ORM call, say out loud which SQL statement from Part I it corresponds to.

## Conventions used in these notes

- SQL keywords are written in UPPERCASE, identifiers in lowercase — a convention, not a requirement.
- All examples target MySQL 8.x. Where MySQL differs from the SQL standard (for example, no `FULL OUTER JOIN`), the notes say so explicitly.
- Sample output is shown as small markdown tables so you can check your own results against them.
