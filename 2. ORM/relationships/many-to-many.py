from sqlalchemy import create_engine, String, Table, Column, ForeignKey, select
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column, relationship, Session


# creating engine (own db file, so it does not clash with the other practice scripts)
engine = create_engine('sqlite:///many-to-many.db')


# creating Base class (modern 2.x style)
class Base(DeclarativeBase):
    pass


# association table: one FK to each side, together the primary key.
# It is a plain Table, not a model — SQLAlchemy manages its rows for us.
enrollments = Table(
    'enrollments',
    Base.metadata,
    Column('student_id', ForeignKey('students.id'), primary_key=True),
    Column('course_id', ForeignKey('courses.id'), primary_key=True),
)


#  Define Student table
class Student(Base):
    __tablename__ = 'students'

    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(50), nullable=False)

    # many-to-many: secondary= points at the association table
    courses: Mapped[list['Course']] = relationship(
        secondary=enrollments, back_populates='students'
    )


#  Define Course table
class Course(Base):
    __tablename__ = 'courses'

    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(50))

    students: Mapped[list['Student']] = relationship(
        secondary=enrollments, back_populates='courses'
    )


#  creating tables (fresh on every run, so the script can be re-run)
Base.metadata.drop_all(engine)
Base.metadata.create_all(engine)


with Session(engine) as session:

    # inserting linked rows — append objects, never touch enrollments yourself
    python = Course(name='Python')
    databases = Course(name='Databases')

    s1 = Student(name='Aftab', courses=[python, databases])
    s2 = Student(name='Ali', courses=[python])

    session.add_all([s1, s2])      # enrollments rows are inserted automatically
    session.commit()


    #  querying from the student side
    student = session.scalars(select(Student).filter_by(name='Aftab')).one()
    print([c.name for c in student.courses])         # ['Python', 'Databases']

    #  querying from the course side (back_populates keeps both sides in sync)
    course = session.scalars(select(Course).filter_by(name='Python')).one()
    print([s.name for s in course.students])         # ['Aftab', 'Ali']

    #  filtering across the relationship: who takes Databases?
    stmt = select(Student).where(Student.courses.any(Course.name == 'Databases'))
    print([s.name for s in session.scalars(stmt)])   # ['Aftab']


    # unlinking: removing from the list deletes ONLY the enrollments row —
    # both the student and the course survive
    s2.courses.remove(python)
    session.commit()

    course = session.scalars(select(Course).filter_by(name='Python')).one()
    print([s.name for s in course.students])         # ['Aftab']
