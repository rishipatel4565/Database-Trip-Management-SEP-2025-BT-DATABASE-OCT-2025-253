-- trip_management.sql
-- SQL script for Trip Management Database

DROP DATABASE IF EXISTS trip_management;
CREATE DATABASE trip_management;
USE trip_management;

-- ----------------------------------------------------
-- Table: Trip
-- ----------------------------------------------------
CREATE TABLE Trip (
  trip_id INT AUTO_INCREMENT PRIMARY KEY,
  destination VARCHAR(50) NOT NULL,
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  price DECIMAL(10,2) NOT NULL,
  status ENUM('PLANNED','ONGOING','COMPLETED') NOT NULL DEFAULT 'PLANNED',
  CONSTRAINT chk_dates CHECK (end_date > start_date),
  CONSTRAINT chk_price CHECK (price > 0)
) ENGINE=InnoDB;

-- ----------------------------------------------------
-- Table: Customer
-- ----------------------------------------------------
CREATE TABLE Customer (
  customer_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(50) NOT NULL,
  email VARCHAR(100) NOT NULL UNIQUE,
  phone VARCHAR(15) UNIQUE
) ENGINE=InnoDB;

-- ----------------------------------------------------
-- Table: Booking
-- ----------------------------------------------------
CREATE TABLE Booking (
  booking_id INT AUTO_INCREMENT PRIMARY KEY,
  trip_id INT NOT NULL,
  customer_id INT NOT NULL,
  booking_date DATE NOT NULL,
  seats INT NOT NULL,
  CONSTRAINT fk_booking_trip FOREIGN KEY (trip_id) REFERENCES Trip(trip_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_booking_customer FOREIGN KEY (customer_id) REFERENCES Customer(customer_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT chk_seats CHECK (seats > 0)
) ENGINE=InnoDB;

-- ----------------------------------------------------
-- Table: BookingLogs (for audit / triggers)
-- ----------------------------------------------------
CREATE TABLE BookingLogs (
  log_id INT AUTO_INCREMENT PRIMARY KEY,
  booking_id INT,
  action VARCHAR(50),
  action_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  details TEXT,
  CONSTRAINT fk_log_booking FOREIGN KEY (booking_id) REFERENCES Booking(booking_id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ----------------------------------------------------
-- Insert dummy data (10 rows each)
-- ----------------------------------------------------

INSERT INTO Trip (destination, start_date, end_date, price, status) VALUES
('Paris', '2025-11-01', '2025-11-07', 1500.00, 'PLANNED'),
('London', '2025-10-05', '2025-10-10', 1200.50, 'PLANNED'),
('Rome', '2025-09-15', '2025-09-20', 900.00, 'COMPLETED'),
('New York', '2025-12-01', '2025-12-08', 2000.00, 'PLANNED'),
('Tokyo', '2026-01-10', '2026-01-18', 2500.00, 'PLANNED'),
('Sydney', '2025-08-01', '2025-08-10', 1800.00, 'COMPLETED'),
('Dubai', '2025-10-20', '2025-10-25', 1100.00, 'ONGOING'),
('Paris', '2025-12-15', '2025-12-22', 1600.00, 'PLANNED'),
('Agra', '2025-11-10', '2025-11-12', 300.00, 'PLANNED'),
('Goa', '2025-09-05', '2025-09-08', 250.00, 'COMPLETED');

INSERT INTO Customer (name, email, phone) VALUES
('Amit Kumar','amit.kumar@example.com','+919900112233'),
('Priya Sharma','priya.sharma@example.com','+919811223344'),
('Ravi Patel','ravi.patel@example.com','+919922334455'),
('Sara Lee','sara.lee@example.com','+919933445566'),
('John Doe','john.doe@example.com','+919944556677'),
('Emily Clark','emily.clark@example.com','+919955667788'),
('Michael Brown','michael.brown@example.com','+919966778899'),
('Fatima Khan','fatima.khan@example.com','+919977889900'),
('Li Wei','li.wei@example.com','+919988990011'),
('Carlos Mendez','carlos.mendez@example.com','+919999001122');

INSERT INTO Booking (trip_id, customer_id, booking_date, seats) VALUES
(1, 1, '2025-08-01', 2),
(1, 2, '2025-08-02', 1),
(2, 3, '2025-08-10', 3),
(4, 4, '2025-09-01', 1),
(5, 5, '2025-09-15', 2),
(3, 6, '2025-07-20', 2),
(6, 7, '2025-06-10', 4),
(7, 8, '2025-09-25', 1),
(1, 9, '2025-08-05', 2),
(8, 10, '2025-09-10', 1),
(1, 3, '2025-08-20', 1),
(1, 4, '2025-08-22', 2);

-- ----------------------------------------------------
-- Queries (Task 2)
-- ----------------------------------------------------
SELECT * FROM Trip WHERE price > 1000.00;
SELECT DISTINCT c.*
FROM Customer c
JOIN Booking b ON c.customer_id = b.customer_id
JOIN Trip t ON b.trip_id = t.trip_id
WHERE t.destination = 'Paris';
SELECT * FROM Booking WHERE booking_date BETWEEN '2025-08-01' AND '2025-09-01';
SELECT t.trip_id, t.destination, SUM(b.seats) AS total_seats_booked
FROM Trip t LEFT JOIN Booking b ON t.trip_id = b.trip_id
GROUP BY t.trip_id, t.destination
ORDER BY total_seats_booked DESC;
SELECT t.trip_id, t.destination, SUM(b.seats) AS total_seats
FROM Trip t JOIN Booking b ON t.trip_id = b.trip_id
GROUP BY t.trip_id, t.destination
ORDER BY total_seats DESC LIMIT 1;

-- ----------------------------------------------------
-- Stored Procedures (Task 3)
-- ----------------------------------------------------
DELIMITER $$

CREATE PROCEDURE sp_add_trip(
  IN p_destination VARCHAR(50),
  IN p_start_date DATE,
  IN p_end_date DATE,
  IN p_price DECIMAL(10,2),
  IN p_status ENUM('PLANNED','ONGOING','COMPLETED')
)
BEGIN
  IF p_end_date <= p_start_date THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'end_date must be after start_date';
  END IF;
  IF p_price <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'price must be > 0';
  END IF;
  INSERT INTO Trip (destination, start_date, end_date, price, status)
  VALUES (p_destination, p_start_date, p_end_date, p_price, p_status);
END$$

CREATE PROCEDURE sp_get_trips_by_status(IN p_status ENUM('PLANNED','ONGOING','COMPLETED'))
BEGIN
  SELECT * FROM Trip WHERE status = p_status;
END$$

CREATE PROCEDURE sp_book_trip(IN p_customer_id INT, IN p_trip_id INT, IN p_seats INT)
BEGIN
  DECLARE v_status ENUM('PLANNED','ONGOING','COMPLETED');
  SELECT status INTO v_status FROM Trip WHERE trip_id = p_trip_id;
  IF v_status = 'COMPLETED' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cannot book a COMPLETED trip';
  END IF;
  IF p_seats <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Seats must be > 0';
  END IF;
  INSERT INTO Booking (trip_id, customer_id, booking_date, seats)
  VALUES (p_trip_id, p_customer_id, CURDATE(), p_seats);
END$$

CREATE PROCEDURE sp_cancel_booking(IN p_booking_id INT)
BEGIN
  INSERT INTO BookingLogs (booking_id, action, details)
  SELECT booking_id, 'CANCEL', CONCAT('Cancelled booking ', booking_id)
  FROM Booking WHERE booking_id = p_booking_id;
  DELETE FROM Booking WHERE booking_id = p_booking_id;
END$$

DELIMITER ;

-- ----------------------------------------------------
-- Functions (Task 4)
-- ----------------------------------------------------
DELIMITER $$

CREATE FUNCTION fn_trip_duration(p_trip_id INT) RETURNS INT DETERMINISTIC
BEGIN
  DECLARE v_days INT;
  SELECT DATEDIFF(end_date, start_date) INTO v_days FROM Trip WHERE trip_id = p_trip_id;
  RETURN v_days;
END$$

CREATE FUNCTION fn_trip_revenue(p_trip_id INT) RETURNS DECIMAL(15,2) DETERMINISTIC
BEGIN
  DECLARE v_price DECIMAL(10,2);
  DECLARE v_revenue DECIMAL(15,2) DEFAULT 0.00;
  SELECT price INTO v_price FROM Trip WHERE trip_id = p_trip_id;
  SELECT IFNULL(SUM(seats),0) * v_price INTO v_revenue FROM Booking WHERE trip_id = p_trip_id;
  RETURN v_revenue;
END$$

DELIMITER ;

-- ----------------------------------------------------
-- Triggers (Task 5)
-- ----------------------------------------------------
DELIMITER $$

CREATE TRIGGER trg_bi_booking_prevent_completed
BEFORE INSERT ON Booking
FOR EACH ROW
BEGIN
  DECLARE v_status ENUM('PLANNED','ONGOING','COMPLETED');
  SELECT status INTO v_status FROM Trip WHERE trip_id = NEW.trip_id;
  IF v_status = 'COMPLETED' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cannot book a COMPLETED trip (trigger)';
  END IF;
END$$

CREATE TRIGGER trg_ai_booking_log
AFTER INSERT ON Booking
FOR EACH ROW
BEGIN
  INSERT INTO BookingLogs (booking_id, action, details)
  VALUES (NEW.booking_id, 'INSERT', CONCAT('Customer ', NEW.customer_id, ' booked ', NEW.seats, ' seats for trip ', NEW.trip_id));
END$$

DELIMITER ;

-- ----------------------------------------------------
-- View
-- ----------------------------------------------------
CREATE VIEW view_trip_bookings AS
SELECT t.trip_id, t.destination, t.start_date, t.end_date, t.price, t.status,
       IFNULL(SUM(b.seats),0) AS total_seats_booked,
       (IFNULL(SUM(b.seats),0) * t.price) AS estimated_revenue
FROM Trip t LEFT JOIN Booking b ON t.trip_id = b.trip_id
GROUP BY t.trip_id, t.destination, t.start_date, t.end_date, t.price, t.status;
