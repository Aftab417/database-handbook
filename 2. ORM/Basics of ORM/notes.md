# 14 — ORM and SQLAlchemy Basics

## What is an ORM?

**ORM** stands for **Object-Relational Mapping**. It is a programming technique that lets you interact with a relational database using objects in your programming language, instead of writing raw SQL strings.

The mapping is simple and worth memorizing:

| Database concept | Python concept |
|---|---|
| Table | Class |
| Row | Object (instance) |
| Column | Attribute |

Instead of writing SQL, you write ordinary Python — and the ORM translates it into SQL behind the scenes.

## The problem without an ORM

To insert students and read one back, you would write raw SQL:

```sql
INSERT INTO students (id, name, marks)
VALUES (1, 'Ali', 98), (2, 'Ahmad', 90);

SELECT * FROM students WHERE id = 2;
```

Working this way from Python means you must:

- Build SQL strings by hand (and risk **SQL injection** if you concatenate user input).
- Manually run queries and loop over raw result tuples.
- Convert those tuples into Python objects yourself before your code can use them.

An ORM does all three for you: it generates parameterized SQL safely, executes it, and hands you back real Python objects.

## Popular ORM frameworks

| Language | ORMs |
|---|---|
| Python | **SQLAlchemy**, Django ORM |
| Java | Hibernate, JPA |
| PHP | Eloquent, Doctrine |
| JavaScript | Sequelize, TypeORM, Prisma |
| .NET | Entity Framework |

SQLAlchemy is the standard choice for Python outside Django. It has two layers:

- **Core** — a lower-level layer where you build SQL expressions in Python without model classes. Very close to raw SQL, but safer (parameterized) and composable.
- **ORM** — built on top of Core; maps classes to tables and adds the session, relationships, and identity tracking.

## The engine

The **engine** is the gateway to the database. It manages a pool of connections and knows the database's SQL dialect. You create it once per application:

```python
from sqlalchemy import create_engine

engine = create_engine("sqlite:///college.db", echo=True)
```

- `echo=True` logs every SQL statement SQLAlchemy emits — excellent for learning and debugging, too noisy for production.
- The URL format is `dialect+driver://user:password@host/dbname`:
  - PostgreSQL: `postgresql+psycopg2://user:pass@localhost/dbname`
  - MySQL: `mysql+pymysql://user:pass@localhost/dbname`
  - SQLite: `sqlite:///college.db` (a file; `sqlite:///:memory:` for an in-memory DB)

Creating the engine does **not** connect immediately — the first real connection happens on first use (lazy connecting).

## A taste of Core: MetaData and Table

Before the ORM, it helps to see the Core layer once. **MetaData** is a container that holds table definitions; **Table** represents one table:

```python
from sqlalchemy import MetaData, Table, Column, Integer, String, insert, select

metadata = MetaData()

students = Table(
    "students",
    metadata,
    Column("id", Integer, primary_key=True),
    Column("name", String(50)),
    Column("age", Integer),
)

metadata.create_all(engine)  # emits CREATE TABLE for anything missing

with engine.connect() as conn:
    conn.execute(insert(students), [{"name": "Ali", "age": 19}, {"name": "Taha", "age": 20}])
    conn.commit()  # important — connections don't autocommit

    for row in conn.execute(select(students).where(students.c.age > 19)):
        print(row)
```

In Core you reference columns as `students.c.age` (`.c` = columns). The ORM gives you the nicer `Student.age` instead. Everything you learn about `insert()`, `select()`, `update()`, `delete()` in Core carries over to the ORM — the ORM uses the same statement objects.

## Declarative models

In the ORM, every model class inherits from a common **Base** class. The Base holds the `MetaData` and keeps track of all mapped classes.

**Modern SQLAlchemy 2.x style** (use this in new code):

```python
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column

class Base(DeclarativeBase):
    pass

class Student(Base):
    __tablename__ = "students"

    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(50))
    age: Mapped[int]
```

`Mapped[...]` annotations give you type checking and let SQLAlchemy infer the column type (`Mapped[int]` becomes `Integer`; `Mapped[str | None]` becomes a nullable column).

**Older style** (what you will see in most tutorials and in these notes' original files):

```python
from sqlalchemy.orm import declarative_base
from sqlalchemy import Column, Integer, String

Base = declarative_base()

class Student(Base):
    __tablename__ = "students"
    id = Column(Integer, primary_key=True)
    name = Column(String(50))
    age = Column(Integer)
```

Both work in SQLAlchemy 2.x; `declarative_base()` + `Column` is the legacy 1.x idiom. Read it fluently, but write the `Mapped` style going forward.

## The session

The **session** is your workspace for talking to the database through the ORM — think of it as a **staging zone**:

- You add Python objects (future rows) to it.
- It tracks every change you make to loaded objects, in memory.
- Nothing is written to the database until you call `session.commit()`.

```python
from sqlalchemy.orm import sessionmaker, Session

# Option 1: a session factory, configured once
SessionLocal = sessionmaker(bind=engine)
session = SessionLocal()
session.close()

# Option 2 (preferred): context manager — closes automatically
with Session(engine) as session:
    session.add(Student(name="Ali", age=19))
    session.commit()
```

This pattern — collect changes, then flush them in one transaction — is called the **unit of work** pattern. It is the heart of the SQLAlchemy ORM.

## Common pitfalls

- **Forgetting `commit()`.** Both `engine.connect()` and the session run inside a transaction; without a commit, your inserts and updates silently vanish.
- **Engine vs session confusion.** Use `engine.connect()` for Core-style work; use a `Session` for ORM objects. One engine per app, one (short-lived) session per task or request.
- **Leaving `echo=True` on in production.** It is a learning tool, not a logger.
- **Spelling matters.** `Base.metadata` (not `metadate`/`matadata`) — a typo here raises `AttributeError` at runtime because Python cannot catch it earlier.
