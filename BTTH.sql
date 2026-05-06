CREATE TABLE IF NOT EXISTS Medicines (
    medicine_id INT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    price DECIMAL(18,2) NOT NULL,
    stock INT NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS Patient_Invoices (
    patient_id INT PRIMARY KEY,
    total_due DECIMAL(18,2) NOT NULL DEFAULT 0,
    last_updated DATETIME DEFAULT CURRENT_TIMESTAMP
);

INSERT IGNORE INTO Medicines (medicine_id, name, price, stock) VALUES
(1, 'Amoxicillin 500mg', 15000, 100),
(2, 'Panadol Extra', 5000, 5);

INSERT IGNORE INTO Patient_Invoices (patient_id, total_due) VALUES
(1, 1500000.00),
(2, 0),
(3, 0);

DELIMITER //

CREATE PROCEDURE ProcessPrescription(
    IN p_patient_id INT,
    IN p_medicine_id INT,
    IN p_quantity INT,
    IN p_discount_code VARCHAR(50),
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_current_stock INT;
    DECLARE v_price DECIMAL(18,2);
    DECLARE v_final_amount DECIMAL(18,2);

    START TRANSACTION;

    SELECT stock, price INTO v_current_stock, v_price
    FROM Medicines
    WHERE medicine_id = p_medicine_id
    FOR UPDATE;

    IF v_current_stock IS NULL THEN
        SET p_message = 'Thất bại: Mã thuốc không tồn tại';
        ROLLBACK;
    ELSEIF v_current_stock < p_quantity THEN
        SET p_message = 'Thất bại: Kho không đủ thuốc';
        ROLLBACK;
    ELSE
        IF p_discount_code = 'NV-RIKKEI' THEN
            SET v_final_amount = (p_quantity * v_price) * 0.5;
        ELSE
            SET v_final_amount = p_quantity * v_price;
        END IF;

        UPDATE Medicines
        SET stock = stock - p_quantity
        WHERE medicine_id = p_medicine_id;

        UPDATE Patient_Invoices
        SET total_due = total_due + v_final_amount,
            last_updated = CURRENT_TIMESTAMP
        WHERE patient_id = p_patient_id;

        SET p_message = 'Thành công: Đã xử lý đơn thuốc';
        COMMIT;
    END IF;
END //

DELIMITER ;

CALL ProcessPrescription(1, 1, 2, NULL, @msg1);
SELECT @msg1 AS Result_Case1;

CALL ProcessPrescription(2, 1, 4, 'NV-RIKKEI', @msg2);
SELECT @msg2 AS Result_Case2;

CALL ProcessPrescription(3, 2, 10, 'SAI-MA-GIAM-GIA', @msg3);
SELECT @msg3 AS Result_Case3;