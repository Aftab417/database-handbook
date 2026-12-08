# 16 — Insert, Update and Delete with the ORM

## DML through the session

In SQL, **DML** (Data Manipulation Language) covers three statements. In the ORM, each maps to a session operation:

| SQL | ORM equivalent |
|---|---|
| `INSERT` | `session.add()` / `session.add_all()` |
| `UPDATE` | modify object attributes, then `session.commit()` |
| `DELETE` | `session.delete(obj)`, then `session.commit()` |

The session batches your changes in memory (the **unit of work**) and writes them all in one transaction when you commit.

## Setup used below

```python
from sqlalchemy import create_engine, String, select
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column, Session

engine = create_engine("sqlite:///college.db", echo=True)

class Base(DeclarativeBase):
    pass

class Student(Base):
    __tablename__ = "students"
    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(50))
    age: Mapped[int]

    def __repr__(self):
        return f"<Student(id={self.id}, name={self.name!r}, age={self.age})>"

Base.metadata.create_all(engine)
session = Session(engine)
```

A `__repr__` is optional but makes debugging far more pleasant — printed objects show their data instead of `<Student object at 0x...>`.

## Insert

Create instances, add them, commit:

```python
# single row
s1 = Student(name="Ali", age=20)
session.add(s1)
session.commit()

# multiple rows
session.add_all([
    Student(name="Aftab", age=21),
    Student(name="Taha", age=22),
])
session.commit()
```

After the commit, database-generated values are available on the object — `s1.id` now holds the auto-incremented primary key.

**`flush` vs `commit`:** `session.flush()` sends the pending SQL to the database (so IDs get assigned) but keeps the transaction open; `session.commit()` flushes *and* makes the transaction permanent. You rarely call `flush()` yourself — commit does it for you.

## Update

**Object-based update** — the idiomatic ORM way. Load the object, change attributes, commit. The session notices the change automatically (this is called **dirty tracking**):

```python
student = session.execute(
    select(Student).where(Student.name == "Ali")
).scalar_one()

student.age = 19       # just assign — no UPDATE statement written by you
session.commit()       # session emits: UPDATE students SET age=19 WHERE id=...
```

**Bulk update** — change many rows in one statement, without loading objects:

```python
from sqlalchemy import update

session.execute(
    update(Student).where(Student.age < 18).values(age=18)
)
session.commit()
```

The legacy spelling you may see in older code does the same thing:

```python
session.query(Student).filter(Student.name == "Ali").update(
    {Student.age: 19}, synchronize_session=False
)
```

`synchronize_session=False` tells SQLAlchemy not to bother syncing already-loaded objects with the bulk change — fast, but any such objects in your session become stale until refreshed.

## Delete

**Object-based delete:**

```python
student = session.execute(
    select(Student).where(Student.name == "Ali")
).scalar_one_or_none()

if student:
    session.delete(student)
    session.commit()
```

**Bulk delete** — one `DELETE ... WHERE` statement, no loading:

```python
from sqlalchemy import delete

session.execute(delete(Student).where(Student.age < 18))
session.commit()
```

Legacy equivalent: `session.query(Student).filter(Student.age < 18).delete(synchronize_session=False)`.

Prefer object-based deletes when relationships and cascades matter (chapter 18) — bulk deletes bypass Python-side cascade logic.

## rollback: undoing a transaction

If something goes wrong mid-transaction, `rollback()` discards every uncommitted change:

```python
try:
    session.add(Student(name="Ghost", age=17))
    session.commit()
except Exception:
    session.rollback()   # session is now clean and usable again
    raise
```

After an error, the session is in a failed state — you **must** roll back before running anything else on it. A tidy pattern that commits on success and rolls back on error automatically:

```python
with Session(engine) as session:
    with session.begin():
        session.add(Student(name="Zara", age=20))
# commit on success, rollback on exception, session closed
```

## Common pitfalls

- **Forgetting `commit()`.** Adds, attribute changes and deletes all live only in memory until you commit.
- **Updating via a new object instead of the loaded one.** `Student(id=1, age=19)` + `add()` tries to *insert*; to update, load the row first (or use `session.get(Student, 1)`) and mutate it.
- **Reusing a session after an exception without `rollback()`.** Every subsequent call raises `PendingRollbackError`.
- **Bulk operations skip the unit of work.** `update()` / `delete()` statements don't trigger cascades or update in-memory objects — know which tool you're holding.
- **Long-lived sessions.** Open a session, do one job, close it. One global session shared forever invites stale data and locking surprises.
