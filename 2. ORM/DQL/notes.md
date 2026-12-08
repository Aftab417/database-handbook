# 17 — Querying with the ORM

## Two query styles

SQLAlchemy has two ways to read data:

- **Modern (2.x): `select()`** — build a statement, run it with `session.execute()` / `session.scalars()`. One unified language shared with Core.
- **Legacy (1.x): `session.query()`** — the older Query API. Still works and fills most tutorials, so you should read it fluently — but write `select()` in new code.

The setup for the examples: the `Student` model and `session` from chapter 16.

```python
from sqlalchemy import select, func, and_, or_
```

## Basic selects

```python
# all rows -> list of Student objects
students = session.scalars(select(Student)).all()

# first row (or None if no rows)
first = session.scalars(select(Student)).first()

# by primary key — no query building needed
ali = session.get(Student, 1)

# specific columns -> Row tuples, not Student objects
rows = session.execute(select(Student.name, Student.age)).all()
for name, age in rows:
    print(name, age)
```

Legacy equivalents: `session.query(Student).all()`, `.first()`, and `session.query(Student.name, Student.age).all()`.

**`execute` vs `scalars`:** `session.execute(stmt)` returns `Row` tuples — even a whole-entity select gives rows like `(Student,)`. `session.scalars(stmt)` unwraps the first element of each row, giving you the objects directly. Rule of thumb: selecting **whole entities** — use `scalars`; selecting **individual columns** — use `execute`.

## Filtering rows

```python
# equality — where() with an expression
session.scalars(select(Student).where(Student.name == "Ali")).all()

# filter_by — keyword shorthand for simple equality only
session.scalars(select(Student).filter_by(name="Ali")).all()

# comparison expressions
session.scalars(select(Student).where(Student.age > 18)).all()

# multiple conditions — chaining or passing several args means AND
session.scalars(select(Student).where(Student.age > 18, Student.age < 25)).all()

# explicit AND / OR
session.scalars(
    select(Student).where(or_(Student.name == "Ali", Student.name == "Aftab"))
).all()

# LIKE — % is the wildcard ('A%' = starts with A, '%A' = ends with A)
session.scalars(select(Student).where(Student.name.like("A%"))).all()

# IN
session.scalars(select(Student).where(Student.age.in_([18, 20, 28]))).all()

# BETWEEN (inclusive on both ends)
session.scalars(select(Student).where(Student.age.between(18, 22))).all()
```

Note the operators: `==` (not `=`) for equality, and `and_` / `or_` (with the underscore) because plain Python `and` / `or` cannot be overloaded to build SQL.

## Ordering and limiting

```python
# ascending (default) and descending
session.scalars(select(Student).order_by(Student.age)).all()
session.scalars(select(Student).order_by(Student.age.desc())).all()

# limit
session.scalars(select(Student).limit(3)).all()

# pagination: skip 2, take 3
session.scalars(select(Student).order_by(Student.id).offset(2).limit(3)).all()
```

Always pair `offset`/`limit` with `order_by` — without an explicit order, the database may return rows in any order, making pages overlap or skip.

## Getting exactly one result

| Method | Zero rows | One row | Many rows |
|---|---|---|---|
| `.first()` | `None` | the object | first one (no error) |
| `.one()` | raises `NoResultFound` | the object | raises `MultipleResultsFound` |
| `.one_or_none()` | `None` | the object | raises |

```python
student = session.scalars(select(Student).where(Student.id == 1)).one()
maybe = session.scalars(select(Student).filter_by(name="Ali")).one_or_none()
```

Use `.one()` when your logic *requires* exactly one match (e.g. lookup by unique key) — failing loudly beats silently taking the first of many.

## Aggregate functions

`func` generates SQL functions like `COUNT`, `AVG`, `MIN`, `MAX`, `SUM`. Since these return a single value, run them with `scalar()`:

```python
session.scalar(select(func.count(Student.id)))   # number of students
session.scalar(select(func.avg(Student.age)))    # average age
session.scalar(select(func.min(Student.age)))    # youngest
session.scalar(select(func.max(Student.age)))    # oldest
```

Legacy spelling: `session.query(func.count(Student.id)).scalar()`.

## Grouping rows

`group_by` collapses rows that share a value so aggregates apply per group:

```python
# how many students of each age
result = session.execute(
    select(Student.age, func.count(Student.id))
    .group_by(Student.age)
    .order_by(Student.age)
).all()

for age, count in result:
    print(f"age {age}: {count} students")
```

To filter *on an aggregate*, use `having` (a `where` on grouped results):

```python
select(Student.age, func.count(Student.id)).group_by(Student.age).having(func.count(Student.id) > 1)
```

## Legacy-to-modern cheat sheet

| Legacy (`session.query`) | Modern (`select()`) |
|---|---|
| `session.query(Student).all()` | `session.scalars(select(Student)).all()` |
| `session.query(Student).filter(...)` | `select(Student).where(...)` |
| `session.query(Student).filter_by(name="Ali")` | `select(Student).filter_by(name="Ali")` |
| `session.query(Student).get(1)` | `session.get(Student, 1)` |
| `session.query(func.count(Student.id)).scalar()` | `session.scalar(select(func.count(Student.id)))` |

## Common pitfalls

- **Forgetting to execute.** `select(Student).where(...)` is just a statement object; nothing hits the database until `session.scalars(...)` / `session.execute(...)` runs it. Printing the bare statement shows SQL text, not results.
- **`filter_by` vs `where`.** `filter_by(name="Ali")` only does keyword equality; anything with operators (`>`, `like`, `in_`) needs `where` (legacy: `filter`) with full expressions.
- **Typos in method names** (`flter`, `fliter`) raise `AttributeError` only at runtime — a linter or type checker catches them earlier.
- **`execute` on whole entities.** Iterating `session.execute(select(Student))` yields one-element `Row` tuples, not students. Use `scalars` and save yourself the `row[0]`.
- **Unordered pagination.** `offset`/`limit` without `order_by` produces unstable pages.
