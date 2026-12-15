USE Bathinda_Tour;

DELIMITER $$

CREATE PROCEDURE cur_booking_payment_reconciliation()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_id INT;
    DECLARE v_total DECIMAL(10,2);
    DECLARE v_paid DECIMAL(10,2);
    DECLARE cur CURSOR FOR
        SELECT Booking_ID, Total_Amount FROM BOOKING ORDER BY Booking_ID;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        DROP TEMPORARY TABLE IF EXISTS tmp_booking_reconciliation;
        RESIGNAL;
    END;

    DROP TEMPORARY TABLE IF EXISTS tmp_booking_reconciliation;
    CREATE TEMPORARY TABLE tmp_booking_reconciliation(
        Booking_ID INT,
        Total_Amount DECIMAL(10,2),
        Paid_Amount DECIMAL(10,2),
        Balance DECIMAL(10,2),
        Reconciliation_Status VARCHAR(20)
    );

    OPEN cur;
    read_loop: LOOP
        FETCH cur INTO v_id, v_total;
        IF v_done = 1 THEN
            LEAVE read_loop;
        END IF;

        SELECT COALESCE(SUM(Paid_Amount),0) INTO v_paid
        FROM PAYMENT
        WHERE Booking_ID = v_id AND Payment_Status = 'Paid';

        INSERT INTO tmp_booking_reconciliation
        VALUES(
            v_id, v_total, v_paid, v_total-v_paid,
            CASE
                WHEN v_paid = v_total THEN 'SETTLED'
                WHEN v_paid < v_total THEN 'PENDING'
                ELSE 'OVERPAID'
            END
        );
    END LOOP;
    CLOSE cur;
    SELECT * FROM tmp_booking_reconciliation ORDER BY Booking_ID;
END$$

CREATE PROCEDURE cur_guide_workload_report()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_id INT;
    DECLARE v_name VARCHAR(100);
    DECLARE v_count INT;
    DECLARE cur CURSOR FOR
        SELECT Guide_ID, Guide_Name FROM TOUR_GUIDE ORDER BY Guide_ID;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        DROP TEMPORARY TABLE IF EXISTS tmp_guide_workload;
        RESIGNAL;
    END;

    DROP TEMPORARY TABLE IF EXISTS tmp_guide_workload;
    CREATE TEMPORARY TABLE tmp_guide_workload(
        Guide_ID INT,
        Guide_Name VARCHAR(100),
        Assigned_Bookings INT,
        Workload_Status VARCHAR(20)
    );

    OPEN cur;
    read_loop: LOOP
        FETCH cur INTO v_id, v_name;
        IF v_done = 1 THEN
            LEAVE read_loop;
        END IF;

        SELECT COUNT(*) INTO v_count
        FROM BOOKING
        WHERE Guide_ID = v_id
          AND Booking_Status IN ('Confirmed','Completed');

        INSERT INTO tmp_guide_workload
        VALUES(
            v_id, v_name, v_count,
            CASE
                WHEN v_count = 0 THEN 'AVAILABLE'
                WHEN v_count <= 2 THEN 'NORMAL'
                ELSE 'BUSY'
            END
        );
    END LOOP;
    CLOSE cur;
    SELECT * FROM tmp_guide_workload ORDER BY Guide_ID;
END$$

CREATE PROCEDURE sp_assign_tour_guide(
    IN p_booking_id INT,
    IN p_guide_id INT,
    IN p_assignment_date DATE,
    OUT p_result VARCHAR(100)
)
BEGIN
    DECLARE v_booking_count INT DEFAULT 0;
    DECLARE v_guide_count INT DEFAULT 0;
    DECLARE v_status VARCHAR(20);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_result = 'ERROR: assignment not completed';
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT COUNT(*) INTO v_booking_count
    FROM BOOKING WHERE Booking_ID = p_booking_id;

    IF v_booking_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Booking does not exist';
    END IF;

    SELECT COUNT(*), MAX(Availability_Status)
    INTO v_guide_count, v_status
    FROM TOUR_GUIDE WHERE Guide_ID = p_guide_id;

    IF v_guide_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tour guide does not exist';
    END IF;

    IF v_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Only an Active guide can be assigned';
    END IF;

    UPDATE BOOKING
    SET Guide_ID = p_guide_id,
        Assignment_Date = p_assignment_date
    WHERE Booking_ID = p_booking_id;

    COMMIT;
    SET p_result = 'SUCCESS: guide assigned';
END$$

CREATE PROCEDURE sp_booking_payment_summary(
    IN p_booking_id INT,
    OUT p_total_amount DECIMAL(10,2),
    OUT p_paid_amount DECIMAL(10,2),
    OUT p_balance DECIMAL(10,2)
)
BEGIN
    DECLARE v_exists INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_total_amount = NULL;
        SET p_paid_amount = NULL;
        SET p_balance = NULL;
        RESIGNAL;
    END;

    SELECT COUNT(*) INTO v_exists
    FROM BOOKING WHERE Booking_ID = p_booking_id;

    IF v_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Booking does not exist';
    END IF;

    SELECT Total_Amount INTO p_total_amount
    FROM BOOKING WHERE Booking_ID = p_booking_id;

    SELECT COALESCE(SUM(Paid_Amount),0) INTO p_paid_amount
    FROM PAYMENT
    WHERE Booking_ID = p_booking_id AND Payment_Status = 'Paid';

    SET p_balance = p_total_amount - p_paid_amount;
END$$

CREATE FUNCTION fn_tourist_age(p_dob DATE)
RETURNS INT
DETERMINISTIC
NO SQL
BEGIN
    IF p_dob IS NULL OR p_dob > CURDATE() THEN
        RETURN NULL;
    END IF;
    RETURN TIMESTAMPDIFF(YEAR,p_dob,CURDATE());
END$$

CREATE FUNCTION fn_booking_balance(p_booking_id INT)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(10,2);
    DECLARE v_paid DECIMAL(10,2);
    DECLARE v_exists INT DEFAULT 0;

    SELECT COUNT(*) INTO v_exists
    FROM BOOKING WHERE Booking_ID = p_booking_id;

    IF v_exists = 0 THEN
        RETURN NULL;
    END IF;

    SELECT Total_Amount INTO v_total
    FROM BOOKING WHERE Booking_ID = p_booking_id;

    SELECT COALESCE(SUM(Paid_Amount),0) INTO v_paid
    FROM PAYMENT
    WHERE Booking_ID = p_booking_id AND Payment_Status = 'Paid';

    RETURN v_total - v_paid;
END$$

CREATE TRIGGER trg_booking_minimum_age
BEFORE INSERT ON BOOKING
FOR EACH ROW
BEGIN
    DECLARE v_dob DATE;
    DECLARE v_age INT;

    SELECT Date_Of_Birth INTO v_dob
    FROM TOURIST WHERE Tourist_ID = NEW.Tourist_ID;

    SET v_age = TIMESTAMPDIFF(YEAR,v_dob,CURDATE());

    IF v_dob IS NULL OR v_dob > CURDATE() OR v_age < 18 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tourist must be at least 18 years old to book';
    END IF;
END$$

CREATE TRIGGER trg_booking_full_payment
BEFORE UPDATE ON BOOKING
FOR EACH ROW
BEGIN
    DECLARE v_paid DECIMAL(10,2) DEFAULT 0;

    IF NEW.Booking_Status = 'Confirmed'
       AND OLD.Booking_Status <> 'Confirmed' THEN

        SELECT COALESCE(SUM(Paid_Amount),0) INTO v_paid
        FROM PAYMENT
        WHERE Booking_ID = OLD.Booking_ID
          AND Payment_Status = 'Paid';

        IF v_paid <> NEW.Total_Amount THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT =
                'Booking cannot be confirmed until Paid_Amount equals Total_Amount';
        END IF;
    END IF;
END$$

DELIMITER ;

CALL cur_booking_payment_reconciliation();
CALL cur_guide_workload_report();

CALL sp_booking_payment_summary(4001,@total,@paid,@balance);
SELECT @total AS Booking_Total,
       @paid AS Amount_Paid,
       @balance AS Outstanding_Balance;

SELECT fn_tourist_age('2001-04-12') AS Example_Age;
SELECT fn_booking_balance(4001) AS Example_Balance;

SHOW PROCEDURE STATUS WHERE Db = 'Bathinda_Tour';
SHOW FUNCTION STATUS WHERE Db = 'Bathinda_Tour';
SHOW TRIGGERS FROM Bathinda_Tour;
