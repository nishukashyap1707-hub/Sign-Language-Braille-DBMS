/*
============================================================
DBMS PROJECT - ALL FOUR PHASES COMBINED
Sign Language and Braille Learning & Accessibility Management System
Database: Accessibility_DB
SQL dialect: MySQL 8.0.16+
============================================================

PHASE 1: Case study, requirements, entities, business rules.
PHASE 2: ER relationships, relational mapping, PK/FK constraints.
PHASE 3: Normalized 12-table schema, sample data, SQL queries.
PHASE 4: 2 cursors, 2 procedures, 2 functions, 2 triggers,
         exception handling and automation.

IMPORTANT:
- This is ONE complete database script for all four phases.
- Phase 1 and Phase 2 do not create extra tables; they define
  the requirements and ER/schema design implemented below.
- Run this in a NEW/empty Accessibility_DB database.
- Do not repeatedly run the sample INSERT section or the demo
  INSERT statements, because unique constraints may reject duplicates.
============================================================
*/

CREATE DATABASE IF NOT EXISTS Accessibility_DB;
USE Accessibility_DB;

-- =========================================================
-- PHASE 1 + PHASE 2: RELATIONAL DATABASE DESIGN
-- 12 entities mapped to 12 tables with primary/foreign keys.
-- =========================================================

-- 1. USER: learner, instructor and administrator accounts
CREATE TABLE IF NOT EXISTS `User` (
    User_ID INT PRIMARY KEY AUTO_INCREMENT,
    Full_Name VARCHAR(100) NOT NULL,
    Email VARCHAR(255) NOT NULL UNIQUE,
    Password_Hash VARCHAR(255) NOT NULL,
    Role ENUM('Learner','Instructor','Administrator') NOT NULL,
    Registration_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Status ENUM('Active','Inactive','Suspended') NOT NULL DEFAULT 'Active'
);

-- 2. INSTRUCTOR: instructor-specific profile for a User
CREATE TABLE IF NOT EXISTS Instructor (
    Instructor_ID INT PRIMARY KEY AUTO_INCREMENT,
    User_ID INT NOT NULL UNIQUE,
    Qualification VARCHAR(150),
    Specialisation VARCHAR(150),
    Experience_Years TINYINT UNSIGNED DEFAULT 0,
    Status ENUM('Active','Inactive') DEFAULT 'Active',
    CONSTRAINT fk_instructor_user
      FOREIGN KEY (User_ID) REFERENCES `User`(User_ID)
);

-- 3. COURSE: courses managed by instructors
CREATE TABLE IF NOT EXISTS Course (
    Course_ID INT PRIMARY KEY AUTO_INCREMENT,
    Instructor_ID INT NOT NULL,
    Course_Name VARCHAR(150) NOT NULL,
    Description TEXT,
    Course_Type ENUM('Sign Language','Braille','Combined') NOT NULL,
    Difficulty_Level ENUM('Beginner','Intermediate','Advanced') NOT NULL,
    Status ENUM('Draft','Active','Archived') DEFAULT 'Draft',
    Created_Date DATETIME DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_course_instructor
      FOREIGN KEY (Instructor_ID) REFERENCES Instructor(Instructor_ID)
);

-- 4. LESSON: lessons belonging to a course
CREATE TABLE IF NOT EXISTS Lesson (
    Lesson_ID INT PRIMARY KEY AUTO_INCREMENT,
    Course_ID INT NOT NULL,
    Lesson_Title VARCHAR(150) NOT NULL,
    Lesson_Number SMALLINT UNSIGNED NOT NULL,
    Lesson_Type VARCHAR(50) NOT NULL,
    Content LONGTEXT NOT NULL,
    Duration_Minutes SMALLINT UNSIGNED DEFAULT 0,
    Status ENUM('Active','Inactive') DEFAULT 'Active',
    UNIQUE (Course_ID, Lesson_Number),
    CONSTRAINT fk_lesson_course
      FOREIGN KEY (Course_ID) REFERENCES Course(Course_ID)
);

-- 5. CATEGORY: groups Sign Language and Braille resources
CREATE TABLE IF NOT EXISTS Category (
    Category_ID INT PRIMARY KEY AUTO_INCREMENT,
    Category_Name VARCHAR(100) NOT NULL,
    Category_Type ENUM('Sign Language','Braille','General') NOT NULL,
    Description TEXT,
    Status ENUM('Active','Inactive') DEFAULT 'Active',
    UNIQUE (Category_Name, Category_Type)
);

-- 6. SIGN_ENTRY: individual Sign Language learning entries
CREATE TABLE IF NOT EXISTS Sign_Entry (
    Sign_ID INT PRIMARY KEY AUTO_INCREMENT,
    Category_ID INT NOT NULL,
    Sign_Name VARCHAR(120) NOT NULL,
    Description TEXT,
    Handshape VARCHAR(120),
    Movement VARCHAR(120),
    Media_Reference VARCHAR(500),
    Difficulty_Level ENUM('Beginner','Intermediate','Advanced') DEFAULT 'Beginner',
    Status ENUM('Active','Inactive') DEFAULT 'Active',
    CONSTRAINT fk_sign_category
      FOREIGN KEY (Category_ID) REFERENCES Category(Category_ID)
);

-- 7. BRAILLE_ENTRY: individual Braille learning entries
CREATE TABLE IF NOT EXISTS Braille_Entry (
    Braille_ID INT PRIMARY KEY AUTO_INCREMENT,
    Category_ID INT NOT NULL,
    `Character` VARCHAR(20) NOT NULL,
    Dot_Pattern VARCHAR(30) NOT NULL,
    Description TEXT,
    Difficulty_Level ENUM('Beginner','Intermediate','Advanced') DEFAULT 'Beginner',
    Status ENUM('Active','Inactive') DEFAULT 'Active',
    UNIQUE (`Character`, Dot_Pattern),
    CONSTRAINT fk_braille_category
      FOREIGN KEY (Category_ID) REFERENCES Category(Category_ID)
);

-- 8. QUIZ: quizzes associated with courses
CREATE TABLE IF NOT EXISTS Quiz (
    Quiz_ID INT PRIMARY KEY AUTO_INCREMENT,
    Course_ID INT NOT NULL,
    Quiz_Title VARCHAR(150) NOT NULL,
    Description TEXT,
    Total_Marks DECIMAL(7,2) UNSIGNED NOT NULL,
    Passing_Marks DECIMAL(7,2) UNSIGNED NOT NULL,
    Status ENUM('Draft','Active','Archived') DEFAULT 'Draft',
    CONSTRAINT fk_quiz_course
      FOREIGN KEY (Course_ID) REFERENCES Course(Course_ID),
    CONSTRAINT chk_quiz_passing_marks
      CHECK (Passing_Marks <= Total_Marks)
);

-- 9. QUESTION: questions belonging to a quiz
CREATE TABLE IF NOT EXISTS Question (
    Question_ID INT PRIMARY KEY AUTO_INCREMENT,
    Quiz_ID INT NOT NULL,
    Question_Text TEXT NOT NULL,
    Question_Type VARCHAR(30) NOT NULL,
    `Options` JSON,
    Correct_Option VARCHAR(255),
    Marks DECIMAL(7,2) UNSIGNED NOT NULL,
    CONSTRAINT fk_question_quiz
      FOREIGN KEY (Quiz_ID) REFERENCES Quiz(Quiz_ID)
);

-- 10. ENROLLMENT: associative table resolving User-Course M:N
CREATE TABLE IF NOT EXISTS Enrollment (
    Enrollment_ID INT PRIMARY KEY AUTO_INCREMENT,
    User_ID INT NOT NULL,
    Course_ID INT NOT NULL,
    Enrollment_Date DATETIME DEFAULT CURRENT_TIMESTAMP,
    Completion_Date DATETIME NULL,
    Status ENUM('Enrolled','In Progress','Completed','Dropped','Cancelled')
      DEFAULT 'Enrolled',
    UNIQUE (User_ID, Course_ID),
    CONSTRAINT fk_enrollment_user
      FOREIGN KEY (User_ID) REFERENCES `User`(User_ID),
    CONSTRAINT fk_enrollment_course
      FOREIGN KEY (Course_ID) REFERENCES Course(Course_ID),
    CONSTRAINT chk_enrollment_completion
      CHECK (Status <> 'Completed' OR Completion_Date IS NOT NULL)
);

-- 11. ATTEMPT: learner attempts for quizzes
CREATE TABLE IF NOT EXISTS Attempt (
    Attempt_ID INT PRIMARY KEY AUTO_INCREMENT,
    User_ID INT NOT NULL,
    Quiz_ID INT NOT NULL,
    Attempt_Date DATETIME DEFAULT CURRENT_TIMESTAMP,
    Score DECIMAL(7,2) UNSIGNED NOT NULL,
    Result_Status ENUM('Passed','Failed') NOT NULL,
    CONSTRAINT fk_attempt_user
      FOREIGN KEY (User_ID) REFERENCES `User`(User_ID),
    CONSTRAINT fk_attempt_quiz
      FOREIGN KEY (Quiz_ID) REFERENCES Quiz(Quiz_ID)
);

-- 12. PROGRESS: learner progress in a course
CREATE TABLE IF NOT EXISTS Progress (
    Progress_ID INT PRIMARY KEY AUTO_INCREMENT,
    User_ID INT NOT NULL,
    Course_ID INT NOT NULL,
    Lessons_Completed SMALLINT UNSIGNED DEFAULT 0,
    Total_Lessons SMALLINT UNSIGNED DEFAULT 0,
    Last_Access_Date DATETIME NULL,
    Status ENUM('Not Started','In Progress','Completed') DEFAULT 'Not Started',
    UNIQUE (User_ID, Course_ID),
    CONSTRAINT chk_progress_lessons
      CHECK (Lessons_Completed <= Total_Lessons),
    CONSTRAINT fk_progress_user
      FOREIGN KEY (User_ID) REFERENCES `User`(User_ID),
    CONSTRAINT fk_progress_course
      FOREIGN KEY (Course_ID) REFERENCES Course(Course_ID)
);

-- =========================================================
-- PHASE 3: SAMPLE DATA
-- Inserted in parent-to-child order to satisfy foreign keys.
-- =========================================================

INSERT INTO `User` (Full_Name, Email, Password_Hash, Role) VALUES
('Aarav Sharma','aarav@example.com','demo_hash_101','Learner'),
('Riya Verma','riya@example.com','demo_hash_102','Instructor'),
('Kabir Mehta','kabir@example.com','demo_hash_103','Learner');

INSERT INTO Instructor
(User_ID, Qualification, Specialisation, Experience_Years, Status)
VALUES (2,'M.Ed','Sign Language',5,'Active');

INSERT INTO Course
(Instructor_ID, Course_Name, Description, Course_Type, Difficulty_Level, Status)
VALUES
(1,'Basic Sign Language','Introduction to basic sign language',
 'Sign Language','Beginner','Active');

INSERT INTO Lesson
(Course_ID, Lesson_Title, Lesson_Number, Lesson_Type, Content, Duration_Minutes, Status)
VALUES
(1,'Introduction to Signs',1,'Video','Basic sign language lesson',20,'Active'),
(1,'Common Everyday Signs',2,'Text','Common signs used in daily communication',15,'Active');

INSERT INTO Category (Category_Name, Category_Type, Description) VALUES
('Alphabet','Sign Language','Basic sign alphabet'),
('Basic Braille','Braille','Basic Braille characters');

INSERT INTO Sign_Entry
(Category_ID, Sign_Name, Description, Handshape, Movement, Difficulty_Level, Status)
VALUES
(1,'A Sign','Example entry for alphabet A','Closed fist','Static','Beginner','Active');

INSERT INTO Braille_Entry
(Category_ID, `Character`, Dot_Pattern, Description, Difficulty_Level, Status)
VALUES
(2,'A','1','Braille representation of A','Beginner','Active');

INSERT INTO Quiz
(Course_ID, Quiz_Title, Description, Total_Marks, Passing_Marks, Status)
VALUES
(1,'Sign Language Quiz','Basic assessment',10,5,'Active');

INSERT INTO Question
(Quiz_ID, Question_Text, Question_Type, `Options`, Correct_Option, Marks)
VALUES
(1,'What is the purpose of sign language?','MCQ',
 JSON_ARRAY('Communication','Cooking','Driving'),'Communication',2);

-- One initial enrollment for learner 1.
INSERT INTO Enrollment (User_ID, Course_ID, Status)
VALUES (1,1,'Enrolled');

INSERT INTO Attempt (User_ID, Quiz_ID, Score, Result_Status)
VALUES (1,1,8,'Passed');

INSERT INTO Progress
(User_ID, Course_ID, Lessons_Completed, Total_Lessons, Last_Access_Date, Status)
VALUES (1,1,1,2,CURRENT_TIMESTAMP,'In Progress');

-- =========================================================
-- PHASE 3: BASIC SQL QUERIES / OUTPUT CHECKS
-- =========================================================

SHOW TABLES;

SELECT * FROM `User`;
SELECT * FROM Instructor;
SELECT * FROM Course;
SELECT * FROM Lesson;
SELECT * FROM Category;
SELECT * FROM Sign_Entry;
SELECT * FROM Braille_Entry;
SELECT * FROM Quiz;
SELECT * FROM Question;
SELECT * FROM Enrollment;
SELECT * FROM Attempt;
SELECT * FROM Progress;

-- INNER JOIN: learner enrolment details
SELECT U.Full_Name, C.Course_Name, E.Status AS Enrollment_Status
FROM Enrollment E
JOIN `User` U ON E.User_ID = U.User_ID
JOIN Course C ON E.Course_ID = C.Course_ID;

-- LEFT JOIN: all courses and their lessons, if any
SELECT C.Course_Name, L.Lesson_Title
FROM Course C
LEFT JOIN Lesson L ON C.Course_ID = L.Course_ID;

-- GROUP BY: number of lessons in each course
SELECT C.Course_Name, COUNT(L.Lesson_ID) AS Total_Lessons
FROM Course C
LEFT JOIN Lesson L ON C.Course_ID = L.Course_ID
GROUP BY C.Course_ID, C.Course_Name;

-- =========================================================
-- PHASE 4: 2 CURSOR PROGRAMS
-- =========================================================

DROP PROCEDURE IF EXISTS GenerateEnrollmentReport;
DROP PROCEDURE IF EXISTS GenerateProgressReport;
DROP PROCEDURE IF EXISTS EnrollLearner;
DROP PROCEDURE IF EXISTS UpdateLearnerProgress;
DROP FUNCTION IF EXISTS CalculateProgress;
DROP FUNCTION IF EXISTS CheckQuizResult;
DROP TRIGGER IF EXISTS ValidateQuizAttempt;
DROP TRIGGER IF EXISTS CreateProgressAfterEnrollment;

DELIMITER //

-- PROGRAM 1: Cursor - generate learner enrollment report
CREATE PROCEDURE GenerateEnrollmentReport()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_name VARCHAR(100);
    DECLARE v_course VARCHAR(150);
    DECLARE v_status VARCHAR(30);

    DECLARE enrollment_cursor CURSOR FOR
        SELECT U.Full_Name, C.Course_Name, E.Status
        FROM Enrollment E
        JOIN `User` U ON E.User_ID = U.User_ID
        JOIN Course C ON E.Course_ID = C.Course_ID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        DROP TEMPORARY TABLE IF EXISTS Enrollment_Report;
        RESIGNAL;
    END;

    DROP TEMPORARY TABLE IF EXISTS Enrollment_Report;
    CREATE TEMPORARY TABLE Enrollment_Report (
        Learner_Name VARCHAR(100),
        Course_Name VARCHAR(150),
        Enrollment_Status VARCHAR(30)
    );

    OPEN enrollment_cursor;

    enrollment_loop: LOOP
        FETCH enrollment_cursor INTO v_name, v_course, v_status;

        IF v_done = 1 THEN
            LEAVE enrollment_loop;
        END IF;

        INSERT INTO Enrollment_Report
        VALUES (v_name, v_course, v_status);
    END LOOP;

    CLOSE enrollment_cursor;

    SELECT * FROM Enrollment_Report;
    DROP TEMPORARY TABLE Enrollment_Report;
END//


-- PROGRAM 2: Cursor - generate learner progress report
CREATE PROCEDURE GenerateProgressReport()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_name VARCHAR(100);
    DECLARE v_course VARCHAR(150);
    DECLARE v_completed INT;
    DECLARE v_total INT;
    DECLARE v_percentage DECIMAL(5,2);

    DECLARE progress_cursor CURSOR FOR
        SELECT U.Full_Name, C.Course_Name,
               P.Lessons_Completed, P.Total_Lessons
        FROM Progress P
        JOIN `User` U ON P.User_ID = U.User_ID
        JOIN Course C ON P.Course_ID = C.Course_ID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        DROP TEMPORARY TABLE IF EXISTS Progress_Report;
        RESIGNAL;
    END;

    DROP TEMPORARY TABLE IF EXISTS Progress_Report;
    CREATE TEMPORARY TABLE Progress_Report (
        Learner_Name VARCHAR(100),
        Course_Name VARCHAR(150),
        Lessons_Completed INT,
        Total_Lessons INT,
        Progress_Percentage DECIMAL(5,2)
    );

    OPEN progress_cursor;

    progress_loop: LOOP
        FETCH progress_cursor
        INTO v_name, v_course, v_completed, v_total;

        IF v_done = 1 THEN
            LEAVE progress_loop;
        END IF;

        IF v_total > 0 THEN
            SET v_percentage = (v_completed / v_total) * 100;
        ELSE
            SET v_percentage = 0;
        END IF;

        INSERT INTO Progress_Report
        VALUES (v_name, v_course, v_completed, v_total, v_percentage);
    END LOOP;

    CLOSE progress_cursor;

    SELECT * FROM Progress_Report;
    DROP TEMPORARY TABLE Progress_Report;
END//


-- =========================================================
-- PHASE 4: 2 STORED PROCEDURES
-- =========================================================

-- PROGRAM 3: Enroll a learner in an active course
CREATE PROCEDURE EnrollLearner(
    IN p_user_id INT,
    IN p_course_id INT,
    OUT p_message VARCHAR(150)
)
BEGIN
    DECLARE v_user_count INT DEFAULT 0;
    DECLARE v_course_count INT DEFAULT 0;
    DECLARE v_existing INT DEFAULT 0;
    DECLARE v_role VARCHAR(30);
    DECLARE v_course_status VARCHAR(20);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_message = 'Enrollment failed due to database error';
    END;

    SELECT COUNT(*), MAX(Role)
    INTO v_user_count, v_role
    FROM `User`
    WHERE User_ID = p_user_id;

    SELECT COUNT(*), MAX(Status)
    INTO v_course_count, v_course_status
    FROM Course
    WHERE Course_ID = p_course_id;

    IF v_user_count = 0 THEN
        SET p_message = 'User does not exist';
    ELSEIF v_role <> 'Learner' THEN
        SET p_message = 'Only learners can enroll';
    ELSEIF v_course_count = 0 THEN
        SET p_message = 'Course does not exist';
    ELSEIF v_course_status <> 'Active' THEN
        SET p_message = 'Course is not active';
    ELSE
        SELECT COUNT(*) INTO v_existing
        FROM Enrollment
        WHERE User_ID = p_user_id AND Course_ID = p_course_id;

        IF v_existing > 0 THEN
            SET p_message = 'Already enrolled';
        ELSE
            START TRANSACTION;
            INSERT INTO Enrollment(User_ID, Course_ID, Status)
            VALUES(p_user_id, p_course_id, 'Enrolled');
            COMMIT;
            SET p_message = 'Enrollment successful';
        END IF;
    END IF;
END//


-- PROGRAM 4: update learner course progress
CREATE PROCEDURE UpdateLearnerProgress(
    IN p_user_id INT,
    IN p_course_id INT,
    IN p_completed INT,
    OUT p_message VARCHAR(150)
)
BEGIN
    DECLARE v_user_count INT DEFAULT 0;
    DECLARE v_course_count INT DEFAULT 0;
    DECLARE v_total INT DEFAULT 0;
    DECLARE v_status VARCHAR(20);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_message = 'Progress update failed';
    END;

    SELECT COUNT(*) INTO v_user_count
    FROM `User`
    WHERE User_ID = p_user_id AND Role = 'Learner';

    SELECT COUNT(*) INTO v_course_count
    FROM Course
    WHERE Course_ID = p_course_id;

    SELECT COUNT(*) INTO v_total
    FROM Lesson
    WHERE Course_ID = p_course_id;

    IF v_user_count = 0 THEN
        SET p_message = 'Invalid learner';
    ELSEIF v_course_count = 0 THEN
        SET p_message = 'Course does not exist';
    ELSEIF p_completed < 0 OR p_completed > v_total THEN
        SET p_message = 'Invalid lesson count';
    ELSE
        IF p_completed = 0 THEN
            SET v_status = 'Not Started';
        ELSEIF p_completed = v_total THEN
            SET v_status = 'Completed';
        ELSE
            SET v_status = 'In Progress';
        END IF;

        START TRANSACTION;

        INSERT INTO Progress
        (User_ID, Course_ID, Lessons_Completed,
         Total_Lessons, Last_Access_Date, Status)
        VALUES
        (p_user_id, p_course_id, p_completed,
         v_total, CURRENT_TIMESTAMP, v_status)
        ON DUPLICATE KEY UPDATE
            Lessons_Completed = p_completed,
            Total_Lessons = v_total,
            Last_Access_Date = CURRENT_TIMESTAMP,
            Status = v_status;

        COMMIT;
        SET p_message = 'Progress updated successfully';
    END IF;
END//


-- =========================================================
-- PHASE 4: 2 USER-DEFINED FUNCTIONS
-- =========================================================

-- PROGRAM 5: calculate course progress percentage
CREATE FUNCTION CalculateProgress(
    p_user_id INT,
    p_course_id INT
)
RETURNS DECIMAL(5,2)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_completed INT DEFAULT 0;
    DECLARE v_total INT DEFAULT 0;
    DECLARE v_result DECIMAL(5,2) DEFAULT 0;

    DECLARE CONTINUE HANDLER FOR NOT FOUND
    BEGIN
        SET v_completed = 0;
        SET v_total = 0;
    END;

    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
        SET v_result = 0;

    SELECT Lessons_Completed, Total_Lessons
    INTO v_completed, v_total
    FROM Progress
    WHERE User_ID = p_user_id
      AND Course_ID = p_course_id;

    IF v_total > 0 THEN
        SET v_result = (v_completed / v_total) * 100;
    END IF;

    RETURN v_result;
END//


-- PROGRAM 6: check latest learner quiz result
CREATE FUNCTION CheckQuizResult(
    p_user_id INT,
    p_quiz_id INT
)
RETURNS VARCHAR(30)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_score DECIMAL(7,2) DEFAULT 0;
    DECLARE v_passing DECIMAL(7,2) DEFAULT 0;
    DECLARE v_found INT DEFAULT 1;
    DECLARE v_result VARCHAR(30) DEFAULT 'No Attempt';

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 0;
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_found = -1;

    SELECT A.Score, Q.Passing_Marks
    INTO v_score, v_passing
    FROM Attempt A
    JOIN Quiz Q ON A.Quiz_ID = Q.Quiz_ID
    WHERE A.User_ID = p_user_id
      AND A.Quiz_ID = p_quiz_id
    ORDER BY A.Attempt_Date DESC, A.Attempt_ID DESC
    LIMIT 1;

    IF v_found = -1 THEN
        SET v_result = 'Error';
    ELSEIF v_found = 0 THEN
        SET v_result = 'No Attempt';
    ELSEIF v_score >= v_passing THEN
        SET v_result = 'Passed';
    ELSE
        SET v_result = 'Failed';
    END IF;

    RETURN v_result;
END//


-- =========================================================
-- PHASE 4: 2 TRIGGERS
-- =========================================================

-- PROGRAM 7: validate quiz attempt before insertion
CREATE TRIGGER ValidateQuizAttempt
BEFORE INSERT ON Attempt
FOR EACH ROW
BEGIN
    DECLARE v_total DECIMAL(7,2);
    DECLARE v_user_count INT DEFAULT 0;

    SELECT COUNT(*) INTO v_user_count
    FROM `User`
    WHERE User_ID = NEW.User_ID
      AND Role = 'Learner';

    IF v_user_count = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Only learners can attempt quizzes';
    END IF;

    SELECT Total_Marks INTO v_total
    FROM Quiz
    WHERE Quiz_ID = NEW.Quiz_ID;

    IF NEW.Score > v_total THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Score cannot exceed total quiz marks';
    END IF;
END//


-- PROGRAM 8: create progress row automatically after enrollment
CREATE TRIGGER CreateProgressAfterEnrollment
AFTER INSERT ON Enrollment
FOR EACH ROW
BEGIN
    INSERT INTO Progress
    (User_ID, Course_ID, Lessons_Completed,
     Total_Lessons, Last_Access_Date, Status)
    SELECT
        NEW.User_ID,
        NEW.Course_ID,
        0,
        COUNT(*),
        CURRENT_TIMESTAMP,
        'Not Started'
    FROM Lesson
    WHERE Course_ID = NEW.Course_ID
    ON DUPLICATE KEY UPDATE
        Total_Lessons = VALUES(Total_Lessons);
END//

DELIMITER ;

-- =========================================================
-- PHASE 4: EXECUTION / TEST COMMANDS
-- Run these individually after the complete script succeeds.
-- =========================================================

-- Cursor reports:
-- CALL GenerateEnrollmentReport();
-- CALL GenerateProgressReport();

-- Stored procedure: User_ID 3 is a sample learner.
-- This may say "Already enrolled" if the learner already has
-- a matching enrollment. That is an expected validation result.
-- SET @message = '';
-- CALL EnrollLearner(3, 1, @message);
-- SELECT @message AS Enrollment_Result;

-- Update progress (this course has 2 sample lessons):
-- SET @message = '';
-- CALL UpdateLearnerProgress(3, 1, 1, @message);
-- SELECT @message AS Progress_Result;
-- SELECT * FROM Progress;

-- Functions:
-- SELECT CalculateProgress(1, 1) AS Progress_Percentage;
-- SELECT CheckQuizResult(1, 1) AS Quiz_Result;

-- Trigger 1 valid example (run only once):
-- INSERT INTO Attempt(User_ID, Quiz_ID, Score, Result_Status)
-- VALUES(3, 1, 7, 'Passed');

-- Trigger 1 invalid example (uncomment and run separately
-- to see the custom error; score 15 is above total marks 10):
-- INSERT INTO Attempt(User_ID, Quiz_ID, Score, Result_Status)
-- VALUES(3, 1, 15, 'Passed');

-- Trigger 2 example (run only if user 3 is not already enrolled):
-- INSERT INTO Enrollment(User_ID, Course_ID, Status)
-- VALUES(3, 1, 'Enrolled');
-- SELECT * FROM Progress WHERE User_ID = 3 AND Course_ID = 1;

-- Final verification:
-- SHOW TABLES;
-- SELECT * FROM Enrollment;
-- SELECT * FROM Progress;
