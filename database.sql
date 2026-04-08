CREATE DATABASE bloodbank;
USE bloodbank;


--donors
CREATE TABLE donors (
    donor_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    age INT CHECK (age >= 18),
    blood_group ENUM('A+','A-','B+','B-','AB+','AB-','O+','O-') NOT NULL,
    phone VARCHAR(15) UNIQUE NOT NULL,
    last_donation_date DATE,
    eligibility_status BOOLEAN DEFAULT TRUE,
    location VARCHAR(100)
);




--hospitals
CREATE TABLE hospitals (
    hospital_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    location VARCHAR(100),
    contact VARCHAR(15) UNIQUE
);


--recipients
CREATE TABLE recipients (
    recipient_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    blood_group ENUM('A+','A-','B+','B-','AB+','AB-','O+','O-') NOT NULL,
    required_units INT CHECK (required_units > 0),
    urgency_level ENUM('LOW', 'MEDIUM', 'HIGH') DEFAULT 'MEDIUM',
    hospital_id INT,
    FOREIGN KEY (hospital_id) REFERENCES hospitals(hospital_id) ON DELETE CASCADE
);


--donations
CREATE TABLE donations (
    donation_id INT PRIMARY KEY AUTO_INCREMENT,
    donor_id INT,
    donation_date DATE NOT NULL,
    units_donated INT CHECK (units_donated > 0),
    FOREIGN KEY (donor_id) REFERENCES donors(donor_id) ON DELETE CASCADE
);


--blood_inventory
CREATE TABLE blood_inventory (
    blood_id INT PRIMARY KEY AUTO_INCREMENT,
    blood_group ENUM('A+','A-','B+','B-','AB+','AB-','O+','O-') NOT NULL,
    units_available INT CHECK (units_available >= 0),
    expiry_date DATE NOT NULL,
    donor_id INT,
    FOREIGN KEY (donor_id) REFERENCES donors(donor_id) ON DELETE CASCADE
);



--blood_compatibility
CREATE TABLE blood_compatibility (
    donor_group ENUM('A+','A-','B+','B-','AB+','AB-','O+','O-') NOT NULL,
    recipient_group ENUM('A+','A-','B+','B-','AB+','AB-','O+','O-') NOT NULL,
    PRIMARY KEY (donor_group, recipient_group)
);

INSERT INTO blood_compatibility VALUES
('O-','A+'),('O-','O+'),('O-','B+'),('O-','AB+'),
('O+','A+'),('O+','O+'),
('A-','A+'),('A+','A+'),
('B-','B+'),('B+','B+'),
('AB-','AB+'),('AB+','AB+');


--requests
CREATE TABLE requests (
    request_id INT PRIMARY KEY AUTO_INCREMENT,
    recipient_id INT,
    blood_group ENUM('A+','A-','B+','B-','AB+','AB-','O+','O-') NOT NULL,
    units_required INT CHECK (units_required > 0),
    status ENUM('PENDING', 'APPROVED', 'COMPLETED') DEFAULT 'PENDING',
    request_date DATE DEFAULT (CURRENT_DATE),
    FOREIGN KEY (recipient_id) REFERENCES recipients(recipient_id) ON DELETE CASCADE
);


--INDICES
CREATE INDEX idx_blood_group ON blood_inventory(blood_group);
CREATE INDEX idx_donor_blood_group ON donors(blood_group);
CREATE INDEX idx_requests_blood_group ON requests(blood_group);


--Trigger (AUTO reduce stock on approval)
DELIMITER $$

CREATE TRIGGER reduce_inventory_after_request
AFTER UPDATE ON requests
FOR EACH ROW
BEGIN
    IF NEW.status = 'APPROVED' AND OLD.status != 'APPROVED' THEN
        UPDATE blood_inventory
        SET units_available = units_available - NEW.units_required
        WHERE blood_group = NEW.blood_group
        AND units_available >= NEW.units_required
        ORDER BY expiry_date ASC
        LIMIT 1;
    END IF;
END$$

DELIMITER ;


--Trigger (Update donor eligibility after donation)
DELIMITER $$

CREATE TRIGGER update_donor_eligibility
AFTER INSERT ON donations
FOR EACH ROW
BEGIN
    UPDATE donors
    SET last_donation_date = NEW.donation_date,
        eligibility_status = FALSE
    WHERE donor_id = NEW.donor_id;
END$$

DELIMITER ;


--TRIGGER REQUEST VALIDATION
DELIMITER $$

CREATE TRIGGER check_inventory_before_approval
BEFORE UPDATE ON requests
FOR EACH ROW
BEGIN
    DECLARE available INT;

    SELECT COALESCE(SUM(units_available), 0)
    INTO available
    FROM blood_inventory
    WHERE blood_group = NEW.blood_group;

    IF NEW.status = 'APPROVED' AND available < NEW.units_required THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Not enough blood available';
    END IF;
END$$

DELIMITER ;


--PROCEDURE
DELIMITER $$

CREATE PROCEDURE approve_request(IN req_id INT)
BEGIN
    UPDATE requests
    SET status = 'APPROVED'
    WHERE request_id = req_id;
END$$

DELIMITER ;