# 18 — Relationships in the ORM

## Two pieces, two levels

A relationship between tables always has two parts, and it's crucial not to confuse them:

- **`ForeignKey`** — database level. A real column holding the other table's primary key. This is what actually links the rows.
- **`relationship()`** — Python level. No column at all; it tells the ORM "give me the related *objects* as an attribute". SQLAlchemy figures out the join from the foreign key.

**`back_populates`** connects the two sides of a relationship so they stay in sync in memory: each side names the attribute on the *other* class. Setting `course.student = s` automatically makes `s.courses` include that course, and vice versa.

## One-to-many

The most common shape: one student has many courses; each course belongs to one student. The `ForeignKey` always lives on the **"many" side**.

```python
from sqlalchemy import create_engine, String, ForeignKey, select
from sqlalchemy.orm import (
    DeclarativeBase, Mapped, mapped_column, relationship, Session,
)

engine = create_engine("sqlite:///college.db")

class Base(DeclarativeBase):
    pass

class Student(Base):
    __tablename__ = "students"

    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(50))

    courses: Mapped[list["Course"]] = relationship(
        back_populates="student", cascade="all, delete-orphan"
    )

class Course(Base):
    __tablename__ = "courses"

    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(50))
    student_id: Mapped[int] = mapped_column(ForeignKey("students.id"))

    student: Mapped["Student"] = relationship(back_populates="courses")

Base.metadata.create_all(engine)
```

In the legacy style the same thing reads `courses = relationship("Course", back_populates="student")` — the class is named as a string because it may not be defined yet. In 2.x the `Mapped[list["Course"]]` annotation carries that information, and the list annotation is what tells SQLAlchemy this side holds *many*.

Using it — assign objects, never raw IDs:

```python
with Session(engine) as session:
    s = Student(name="Aftab")
    s.courses = [Course(name="Python"), Course(name="Databases")]
    session.add(s)          # courses are saved too (cascade via relationship)
    session.commit()

    student = session.scalars(select(Student).filter_by(name="Aftab")).one()
    print([c.name for c in student.courses])   # ['Python', 'Databases']

    course = session.get(Course, 1)
    print(course.student.name)                 # 'Aftab'
```

## One-to-one

A one-to-one is a one-to-many *constrained to one*: put `unique=True` on the foreign key (so a student can have at most one profile), and tell the parent side its attribute is a single object, not a list.

```python
class Student(Base):
    __tablename__ = "students"

    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(50))

    profile: Mapped["Profile | None"] = relationship(
        back_populates="student", cascade="all, delete-orphan"
    )

class Profile(Base):
    __tablename__ = "profiles"

    id: Mapped[int] = mapped_column(primary_key=True)
    bio: Mapped[str] = mapped_column(String(200))
    student_id: Mapped[int] = mapped_column(ForeignKey("students.id"), unique=True)

    student: Mapped["Student"] = relationship(back_populates="profile")
```

In the legacy style, the scalar annotation isn't available, so you say it explicitly: `profile = relationship("Profile", back_populates="student", uselist=False)`. **`uselist=False`** means "this side is one object, not a list" — in 2.x the non-list `Mapped["Profile | None"]` annotation replaces it.

```python
s1 = Student(name="Aftab")
s1.profile = Profile(bio="AI enthusiast")
session.add(s1)                    # profile is inserted too
session.commit()

s = session.scalars(select(Student).filter_by(name="Aftab")).one()
print(s.profile.bio)               # 'AI enthusiast'
```

Careful with queries here: `session.query(Profile).filter(Profile.id == 1)` (or the bare `select(...)`) is a *query object*, not a `Profile` — you must finish with `.one()` / `.first()` / `scalars(...).one()` before touching `.student` on it.

## Many-to-many

Students take many courses *and* each course has many students. Neither table can hold the foreign key — you need a third **association table** holding one FK to each side:

```python
from sqlalchemy import Table, Column, ForeignKey

enrollments = Table(
    "enrollments",
    Base.metadata,
    Column("student_id", ForeignKey("students.id"), primary_key=True),
    Column("course_id", ForeignKey("courses.id"), primary_key=True),
)

class Student(Base):
    __tablename__ = "students"
    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(50))
    courses: Mapped[list["Course"]] = relationship(
        secondary=enrollments, back_populates="students"
    )

class Course(Base):
    __tablename__ = "courses"
    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(50))
    students: Mapped[list["Student"]] = relationship(
        secondary=enrollments, back_populates="courses"
    )
```

`secondary=` points at the association table; SQLAlchemy inserts and deletes its rows for you as you append to / remove from the lists. If the association needs extra columns of its own (e.g. an enrollment grade), promote it to a full model — the "association object" pattern.

## Cascades

`cascade="all, delete-orphan"` on the parent side means:

- Saving the parent saves its children (`save-update`, part of `all`).
- Deleting the parent deletes its children (`delete`).
- **`delete-orphan`**: a child removed from the parent's collection (or detached from the parent) is deleted, not left behind with a dangling foreign key.

Only put `delete-orphan` on the parent ("one") side of a relationship — children don't own their parent.

## Lazy loading in brief

By default, `relationship()` is **lazy**: `student.courses` runs its `SELECT` the first moment you touch the attribute, not when the student is loaded. Convenient, but looping over 100 students and touching `.courses` on each fires 1 + 100 queries — the classic **N+1 problem**. Fix it by loading up front:

```python
from sqlalchemy.orm import selectinload

students = session.scalars(
    select(Student).options(selectinload(Student.courses))
).all()   # 2 queries total, no matter how many students
```

`selectinload` (a second `IN`-based query) is the usual choice for collections; `joinedload` (one big `JOIN`) suits single-object relationships like our `profile`.

## Common pitfalls

- **Foreign key on the wrong side.** It goes on the "many" table (course, profile) — the side where each row points at exactly one parent.
- **`back_populates` names must match.** Each side names the attribute on the other class exactly; a mismatch raises a mapper configuration error at first use.
- **Forgetting `.one()`.** A `select()`/`query()` without an execution call is a statement, not an object; `stmt.student` is an `AttributeError` waiting to happen.
- **Typos in `Base.metadata`.** `Base.matadata.create_all(engine)` fails at runtime — no tables get created and every later query errors.
- **Accessing lazy relationships after the session closes.** Once the session is gone, `student.courses` raises `DetachedInstanceError`. Load what you need (eager loading) before closing.
