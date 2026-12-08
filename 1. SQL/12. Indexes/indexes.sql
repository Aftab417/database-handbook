--------------------------------  INDEXES  ----------------------------------
--  An index is a sorted lookup structure (a B-tree) on one or more columns.
--  Reads get faster, writes get a little slower (the index must be maintained).


CREATE DATABASE IF NOT EXISTS collage;

USE collage;


DROP TABLE IF EXISTS students;

--  NOTE: email has NO unique constraint here on purpose —
--  we will add a unique INDEX ourselves below.
CREATE TABLE students (
    id INT PRIMARY KEY,
    name VARCHAR(20) NOT NULL,
    email VARCHAR(30),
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




--------------------------------  Indexes you already have  ----------------------------------
--  PRIMARY KEY (and UNIQUE) columns get an index automatically.

SHOW INDEX FROM students;      -- only PRIMARY so far




--------------------------------  EXPLAIN: is an index used?  ----------------------------------
--  EXPLAIN shows the execution plan WITHOUT running the query.
--  type = ALL  -->  full table scan (every row checked)

EXPLAIN SELECT * FROM students WHERE city = 'Lahore';

--  lookup by primary key: type = const, key = PRIMARY
EXPLAIN SELECT * FROM students WHERE id = 3;




--------------------------------  CREATE INDEX  ----------------------------------

CREATE INDEX idx_city ON students(city);

--  run the same EXPLAIN again: type = ref, key = idx_city
EXPLAIN SELECT * FROM students WHERE city = 'Lahore';




--------------------------------  UNIQUE INDEX  ----------------------------------
--  Same speed benefit, PLUS it rejects duplicate values.

CREATE UNIQUE INDEX idx_email ON students(email);

--  this now fails: Duplicate entry 'ali@gmail.com'
-- INSERT INTO students VALUES (6, 'Fake Ali', 'ali@gmail.com', 50, 'Multan');




--------------------------------  Composite Index (multiple columns)  ----------------------------------
--  One index over (city, marks) — sorted by city first, then marks inside each city.

CREATE INDEX idx_city_marks ON students(city, marks);

--  LEFTMOST PREFIX RULE: the index helps only if the FIRST column is used.

EXPLAIN SELECT * FROM students WHERE city = 'Lahore' AND marks > 80;   -- uses it
EXPLAIN SELECT * FROM students WHERE city = 'Lahore';                  -- uses it
EXPLAIN SELECT * FROM students WHERE marks > 80;                       -- does NOT (marks alone skips the prefix)




--------------------------------  When an index is ignored  ----------------------------------

--  a function around the column hides it from the index:
EXPLAIN SELECT * FROM students WHERE UPPER(city) = 'LAHORE';    -- full scan

--  leading-wildcard LIKE cannot use the sorted order:
EXPLAIN SELECT * FROM students WHERE city LIKE '%bad';          -- full scan
EXPLAIN SELECT * FROM students WHERE city LIKE 'Isl%';          -- index works




--------------------------------  DROP INDEX  ----------------------------------

DROP INDEX idx_city ON students;

SHOW INDEX FROM students;
