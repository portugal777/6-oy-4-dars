CREATE OR REPLACE FUNCTION calculate_age(birth_date DATE)
RETURNS INT AS $$
BEGIN
    RETURN DATE_PART('year', AGE(CURRENT_DATE, birth_date));
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE PROCEDURE add_student_to_course(
    p_student_id INT,
    p_course_id INT
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO enrollments(student_id, course_id, enrolled_at)
    VALUES (p_student_id, p_course_id, NOW());
END;
$$;

CREATE OR REPLACE FUNCTION notify_grade_decrease()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.grade < OLD.grade THEN
        INSERT INTO notifications(student_id, message, created_at)
        VALUES (NEW.student_id, 'Sizning baho pastlashdi', NOW());
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_grade_decrease
AFTER UPDATE ON grades
FOR EACH ROW
EXECUTE FUNCTION notify_grade_decrease();

CREATE OR REPLACE FUNCTION avg_course_grade(
    p_student_id INT,
    p_course_id INT
)
RETURNS NUMERIC(5,2) AS $$
DECLARE
    avg_grade NUMERIC(5,2);
BEGIN
    SELECT AVG(grade)
    INTO avg_grade
    FROM grades
    WHERE student_id = p_student_id
      AND course_id = p_course_id;

    RETURN avg_grade;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION prevent_duplicate_enrollment()
RETURNS TRIGGER AS $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM enrollments
        WHERE student_id = NEW.student_id
          AND course_id = NEW.course_id
    ) THEN
        RAISE EXCEPTION 'Talaba bu kursga allaqachon ro‘yxatdan o‘tgan';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_prevent_duplicate_enrollment
BEFORE INSERT ON enrollments
FOR EACH ROW
EXECUTE FUNCTION prevent_duplicate_enrollment();

CREATE OR REPLACE FUNCTION best_student_in_course(p_course_id INT)
RETURNS TABLE(
    student_name TEXT,
    grade NUMERIC,
    enrolled_at TIMESTAMP
) AS $$
BEGIN
    RETURN QUERY
    SELECT s.full_name, g.grade, e.enrolled_at
    FROM grades g
    JOIN students s ON s.id = g.student_id
    JOIN enrollments e ON e.student_id = s.id AND e.course_id = g.course_id
    WHERE g.course_id = p_course_id
    ORDER BY g.grade DESC
    LIMIT 1;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE PROCEDURE count_students_in_course(
    p_course_id INT,
    OUT total_students INT
)
LANGUAGE plpgsql
AS $$
BEGIN
    SELECT COUNT(*)
    INTO total_students
    FROM enrollments
    WHERE course_id = p_course_id;
END;
$$;

CREATE OR REPLACE FUNCTION notify_enrollment()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO notifications(student_id, message, created_at)
    VALUES (
        NEW.student_id,
        'Sizning ro‘yxatdan o‘tishingiz muvaffaqiyatli amalga oshdi',
        NOW()
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_enrollment_notification
AFTER INSERT ON enrollments
FOR EACH ROW
EXECUTE FUNCTION notify_enrollment();

