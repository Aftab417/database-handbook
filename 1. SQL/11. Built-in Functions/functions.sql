--------------------------------  BUILT-IN FUNCTIONS  ----------------------------------
--  Row functions: take value(s) from ONE row and return one value FOR that row.
--  (Different from aggregate functions, which collapse many rows into one.)


CREATE DATABASE IF NOT EXISTS collage;

USE collage;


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
(5, 'Taha', 'taha@gmail.com', 92, NULL);




--------------------------------  String Functions  ----------------------------------

--  CONCAT: join strings together
SELECT CONCAT(name, ' from ', city) AS intro FROM students;

--  UPPER / LOWER: change case
SELECT UPPER(name), LOWER(email) FROM students;

--  SUBSTRING(str, start, length): positions start at 1, NOT 0
SELECT name, SUBSTRING(name, 1, 3) AS short_name FROM students;

--  TRIM: remove spaces from both ends
SELECT TRIM('   too many spaces   ') AS cleaned;

--  LENGTH (bytes) vs CHAR_LENGTH (characters)
SELECT name, LENGTH(name), CHAR_LENGTH(name) FROM students;

--  REPLACE(str, from, to)
SELECT REPLACE(email, 'gmail.com', 'collage.edu') FROM students;




--------------------------------  Numeric Functions  ----------------------------------

SELECT ROUND(89.4);         -- 89   (nearest integer)
SELECT ROUND(2.567, 2);     -- 2.57 (2 decimal places)

SELECT CEIL(4.2);           -- 5    (always up)
SELECT FLOOR(4.8);          -- 4    (always down)

SELECT ABS(-15);            -- 15   (distance from zero)

SELECT MOD(10, 3);          -- 1    (remainder of 10 / 3)

--  on table data: even or odd id
SELECT name, marks, MOD(id, 2) AS odd_id FROM students;




--------------------------------  Date and Time Functions  ----------------------------------

SELECT NOW();         -- current date AND time
SELECT CURDATE();     -- current date only

--  DATE_FORMAT: display a date your way (%d day, %M month name, %Y 4-digit year)
SELECT DATE_FORMAT(NOW(), '%d %M %Y') AS pretty_date;

--  DATEDIFF: days between two dates (first minus second)
SELECT DATEDIFF('2026-01-01', '2025-12-25');    -- 7

--  DATE_ADD: shift a date by an INTERVAL
SELECT DATE_ADD(CURDATE(), INTERVAL 7 DAY);     -- one week from today
SELECT DATE_ADD(CURDATE(), INTERVAL 3 MONTH);
SELECT DATE_ADD(NOW(), INTERVAL -1 YEAR);       -- negative goes back




--------------------------------  NULL Handling  ----------------------------------

--  IFNULL(value, fallback): replace NULL with a fallback
SELECT name, IFNULL(city, 'Unknown') AS city FROM students;

--  COALESCE: first non-NULL from a list (IFNULL with more slots)
SELECT COALESCE(NULL, NULL, 'first non-null', 'ignored');




--------------------------------  Conditional: IF and CASE  ----------------------------------

--  IF(condition, value_if_true, value_if_false)
SELECT name, marks, IF(marks >= 90, 'distinction', 'pass') AS result
FROM students;

--  CASE: multiple branches, checked top to bottom
SELECT name, marks,
    CASE
        WHEN marks >= 90 THEN 'A'
        WHEN marks >= 80 THEN 'B'
        ELSE 'C'
    END AS grade
FROM students;
