--------------------------------  SUBQUERIES (Nested Queries)  ----------------------------------
--  A subquery is a SELECT written inside another statement.
--  The inner query runs first and the outer query uses its result.


CREATE DATABASE IF NOT EXISTS collage;

USE collage;


DROP TABLE IF EXISTS enrollments;
DROP TABLE IF EXISTS students;

CREATE TABLE students (
    id INT PRIMARY KEY,
    name VARCHAR(20) NOT NULL,
    email VARCHAR(30) UNIQUE,
    marks INT NOT NULL,
    city VARCHAR(20)
);

INSERT INTO students(id, name, email, marks, city)
VALUES
(1, 'Aftab', 'aftab@gmail.com', 100, 'Islamabad'),
(2, 'Ali', 'ali@gmail.com', 96, 'Karachi'),
(3, 'Kashif', 'kashif@gmail.com', 81, 'Lahore'),
(4, 'Zakria', 'zakria@gmail.com', 78, 'Lahore'),
(5, 'Taha', 'taha@gmail.com', 92, 'Islamabad');


CREATE TABLE enrollments (
    student_id INT,
    course_name VARCHAR(30),
    FOREIGN KEY (student_id) REFERENCES students(id)
);

INSERT INTO enrollments(student_id, course_name)
VALUES
(1, 'Python'),
(1, 'Databases'),
(2, 'Python'),
(5, 'Databases');




--------------------------------  Scalar Subquery (single value)  ----------------------------------
--  The inner query returns exactly ONE value, used like a normal value.

--  students scoring above the overall average
SELECT name, marks
FROM students
WHERE marks > (SELECT AVG(marks) FROM students);


--  the topper (highest marks)
SELECT name, marks
FROM students
WHERE marks = (SELECT MAX(marks) FROM students);




--------------------------------  IN / NOT IN (multi-row subquery)  ----------------------------------
--  The inner query returns a LIST of values.

--  students enrolled in at least one course
SELECT name
FROM students
WHERE id IN (SELECT student_id FROM enrollments);


--  students not enrolled in any course
SELECT name
FROM students
WHERE id NOT IN (SELECT student_id FROM enrollments);




--------------------------------  Correlated Subquery  ----------------------------------
--  The inner query uses a column of the OUTER query,
--  so it re-runs once for every outer row.

--  students scoring above the average of their OWN city
SELECT name, city, marks
FROM students s
WHERE marks > (
    SELECT AVG(marks)
    FROM students
    WHERE city = s.city
);




--------------------------------  EXISTS / NOT EXISTS  ----------------------------------
--  TRUE as soon as the inner query finds one matching row.

--  students that have at least one enrollment
SELECT name
FROM students s
WHERE EXISTS (
    SELECT 1 FROM enrollments e WHERE e.student_id = s.id
);


--  students with no enrollment
SELECT name
FROM students s
WHERE NOT EXISTS (
    SELECT 1 FROM enrollments e WHERE e.student_id = s.id
);




--------------------------------  Subquery in FROM (Derived Table)  ----------------------------------
--  The inner query acts as a temporary table; it MUST have an alias.

--  cities whose average marks are 90 or more
SELECT city, avg_marks
FROM (
    SELECT city, AVG(marks) AS avg_marks
    FROM students
    GROUP BY city
) AS city_avg
WHERE avg_marks >= 90;




--------------------------------  Subquery vs JOIN  ----------------------------------
--  Many questions can be written both ways.

--  "enrolled students" with a subquery
SELECT name
FROM students
WHERE id IN (SELECT student_id FROM enrollments);


--  the same with a JOIN (needs DISTINCT — a student can have two enrollments)
SELECT DISTINCT s.name
FROM students s
INNER JOIN enrollments e ON s.id = e.student_id;
