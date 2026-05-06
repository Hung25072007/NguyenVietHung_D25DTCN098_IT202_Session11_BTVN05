DELIMITER //

CREATE PROCEDURE GetAvailableBed(
    IN p_dept_id INT,
    OUT o_bed_id INT
)
BEGIN
    SELECT bed_id INTO o_bed_id
    FROM Beds
    WHERE dept_id = p_dept_id AND patient_id IS NULL
    LIMIT 1;
END //

DELIMITER ;

DELIMITER //

CREATE PROCEDURE TransferBed(
    IN p_patient_id INT,
    IN p_target_dept_id INT,
    OUT o_new_bed_id INT,
    OUT o_message VARCHAR(255)
)
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_old_bed INT;
    DECLARE v_new_bed INT;
    DECLARE v_dept_name VARCHAR(100);

    SELECT 'Active' INTO v_status
    FROM Patients
    WHERE patient_id = p_patient_id;

    IF v_status IS NULL THEN
        SET o_message = 'Patient not found';
        SET o_new_bed_id = NULL;

    ELSEIF v_status = 'Completed' THEN
        SET o_message = 'Từ chối: Bệnh nhân đã xuất viện';
        SET o_new_bed_id = NULL;

    ELSE
        SELECT dept_name INTO v_dept_name
        FROM Departments
        WHERE dept_id = p_target_dept_id;

        IF v_dept_name IS NULL THEN
            SET o_message = 'Department not found';
            SET o_new_bed_id = NULL;

        ELSE
            CALL GetAvailableBed(p_target_dept_id, v_new_bed);

            IF v_new_bed IS NULL THEN
                SET o_message = CONCAT('Từ chối: Khoa ', v_dept_name, ' đã hết giường');
                SET o_new_bed_id = NULL;

            ELSE
                START TRANSACTION;
                SELECT bed_id INTO v_new_bed
                FROM Beds
                WHERE bed_id = v_new_bed
                FOR UPDATE;

                SELECT bed_id INTO v_old_bed
                FROM Beds
                WHERE patient_id = p_patient_id
                LIMIT 1;
                
                UPDATE Beds
                SET patient_id = NULL
                WHERE bed_id = v_old_bed;

                UPDATE Beds
                SET patient_id = p_patient_id
                WHERE bed_id = v_new_bed;

                COMMIT;

                SET o_new_bed_id = v_new_bed;
                SET o_message = 'Chuyển giường thành công';
            END IF;
        END IF;
    END IF;

END //

DELIMITER ;

SET @bed = NULL;
SET @msg = '';

CALL TransferBed(1, 2, @bed, @msg);
SELECT @bed, @msg;

CALL TransferBed(2, 3, @bed, @msg);
SELECT @bed, @msg;

CALL TransferBed(1, 2, @bed, @msg);
SELECT @bed, @msg;

CALL TransferBed(1, 999, @bed, @msg);
SELECT @bed, @msg;