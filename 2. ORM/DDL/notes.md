# 15 — Defining Tables with the ORM

## DDL through the ORM

In SQL, **DDL** (Data Definition Language) means `CREATE TABLE`, `ALTER TABLE`, `DROP TABLE`. In the SQLAlchemy ORM you rarely write those statements yourself — you define **model classes**, and SQLAlchemy emits the DDL for you.

## Defining a model

A model is a class that inherits from your declarative `Base` and sets `__tablename__`.

**Modern 2.x style:**

```python
from sqlalchemy import create_engine, String
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column

engine = create_engine("sqlite:///college.db")

class Base(DeclarativeBase):
    pass

class Student(Base):
    __tablename__ = "students"

    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(50))
    age: Mapped[int | None]          # Optional annotation -> nullable column
```

**Legacy 1.x style** (equivalent, still common in the wild):

```python
from sqlalchemy import Column, Integer, String
from sqlalchemy.orm import declarative_base

Base = declarative_base()

class Student(Base):
    __tablename__ = "students"
    id = Column(Integer, primary_key=True)
    name = Column(String(50))
    age = Column(Integer)
```

Key differences: `mapped_column()` replaces `Column`, and the Python type annotation (`Mapped[int]`) drives the SQL type, so you often don't need to repeat it. `Mapped[str]` is `NOT NULL` by default; `Mapped[str | None]` is nullable.

## Common column types

| SQLAlchemy type | SQL type (typical) | Python type |
|---|---|---|
| `Integer` | `INTEGER` | `int` |
| `String(50)` | `VARCHAR(50)` | `str` |
| `Text` | `TEXT` | `str` (unbounded) |
| `Boolean` | `BOOLEAN` | `bool` |
| `Float` | `FLOAT` | `float` |
| `Numeric(10, 2)` | `NUMERIC` | `Decimal` (money, exact) |
| `Date` / `DateTime` | `DATE` / `TIMESTAMP` | `date` / `datetime` |

Note: `String(50)` length limits are enforced by databases like MySQL/PostgreSQL but **ignored by SQLite** — don't rely on SQLite to catch overlong strings.

## Constraints and column options

```python
from datetime import datetime
from sqlalchemy import ForeignKey, func

class User(Base):
    __tablename__ = "users"

    id: Mapped[int] = mapped_column(primary_key=True)
    email: Mapped[str] = mapped_column(String(120), unique=True, index=True)
    name: Mapped[str] = mapped_column(String(50), nullable=False)
    active: Mapped[bool] = mapped_column(default=True)
    created_at: Mapped[datetime] = mapped_column(server_default=func.now())
    team_id: Mapped[int | None] = mapped_column(ForeignKey("teams.id"))
```

- **`primary_key=True`** — unique row identifier; integer primary keys auto-increment on most databases.
- **`nullable=False`** — column may not be `NULL` (in 2.x style, a non-Optional `Mapped[...]` already implies this).
- **`unique=True`** — no two rows may share this value.
- **`index=True`** — creates an index for faster lookups on this column.
- **`default=...`** — Python-side default applied on insert; **`server_default=...`** puts the default into the DDL so the database applies it.
- **`ForeignKey("teams.id")`** — value must match an `id` in the `teams` table; this is how relationships are wired (chapter 18).

## Creating tables

Every model registered on `Base` contributes its definition to `Base.metadata`. One call creates them all:

```python
Base.metadata.create_all(engine)
```

- It is **idempotent**: tables that already exist are skipped, so calling it at every startup is safe.
- It only **creates** — it never alters an existing table. Adding a column to a model and re-running `create_all` changes nothing in the database.

Create just one table if you need to:

```python
Student.__table__.create(engine)
```

(This raises an error if the table already exists; pass `checkfirst=True` to skip in that case.)

## Dropping tables

```python
Base.metadata.drop_all(engine)     # drops every table Base knows about
Student.__table__.drop(engine)     # drops one table
```

Careful: the attribute is `Base.metadata` — misspellings like `Base.metadate` or `Base.matadata` fail with `AttributeError` only when that line runs, so they can hide in rarely-executed code.

## Migrations (in one paragraph)

Because `create_all` cannot alter existing tables, real projects use a **migration tool** — for SQLAlchemy that is **Alembic**. Alembic compares your models against the live database schema, autogenerates a versioned migration script (`alembic revision --autogenerate`), and applies it (`alembic upgrade head`). Each schema change becomes a small, reviewable, reversible file in version control, and every environment (dev, staging, production) can be brought to the same schema state by replaying the scripts. Use `create_all` for tutorials, scratch scripts and tests; use Alembic for anything with data you care about.

## Common pitfalls

- **Expecting `create_all` to update tables.** It only creates missing ones. Schema changes need Alembic (or drop and recreate, losing data).
- **Forgetting `__tablename__`.** Every concrete model must declare it; omitting it raises an error at class-definition time.
- **No primary key.** The ORM requires every mapped class to have one — it is how the session identifies rows.
- **Mixing databases and files.** `collage.db` vs `college.db` are two different SQLite files; a typo in the URL silently creates a fresh empty database instead of opening the one you meant.
