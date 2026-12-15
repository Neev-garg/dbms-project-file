CREATE DATABASE IF NOT EXISTS Bathinda_Tour;
USE Bathinda_Tour;

CREATE TABLE TOURIST (
    Tourist_ID INT PRIMARY KEY,
    First_Name VARCHAR(50) NOT NULL,
    Last_Name VARCHAR(50) NOT NULL,
    Email VARCHAR(120) NOT NULL UNIQUE,
    Date_Of_Birth DATE NOT NULL,
    Nationality VARCHAR(50) NOT NULL
);

CREATE TABLE TOURIST_CONTACT (
    Tourist_ID INT NOT NULL,
    Emergency_Contact VARCHAR(20) NOT NULL,
    PRIMARY KEY (Tourist_ID, Emergency_Contact),
    FOREIGN KEY (Tourist_ID) REFERENCES TOURIST(Tourist_ID)
);

CREATE TABLE TOUR_PACKAGE (
    Package_ID INT PRIMARY KEY,
    Package_Name VARCHAR(100) NOT NULL,
    Duration_Days INT NOT NULL CHECK (Duration_Days > 0),
    Base_Cost DECIMAL(10,2) NOT NULL CHECK (Base_Cost > 0),
    Theme_Type VARCHAR(50) NOT NULL
);

CREATE TABLE HERITAGE_SITE (
    Site_ID INT PRIMARY KEY,
    Site_Name VARCHAR(100) NOT NULL,
    Location VARCHAR(150) NOT NULL,
    Entry_Fee DECIMAL(8,2) NOT NULL DEFAULT 0 CHECK (Entry_Fee >= 0),
    Opening_Time TIME NOT NULL,
    Closing_Time TIME NOT NULL,
    CHECK (Closing_Time > Opening_Time)
);

CREATE TABLE TOUR_GUIDE (
    Guide_ID INT PRIMARY KEY,
    Guide_Name VARCHAR(100) NOT NULL,
    Govt_License_No VARCHAR(40) NOT NULL UNIQUE,
    Daily_Rate DECIMAL(8,2) NOT NULL CHECK (Daily_Rate >= 0),
    Availability_Status ENUM('Active','On-Duty','Inactive') NOT NULL DEFAULT 'Active'
);

CREATE TABLE GUIDE_LANGUAGE (
    Guide_ID INT NOT NULL,
    Language_Spoken VARCHAR(40) NOT NULL,
    PRIMARY KEY (Guide_ID, Language_Spoken),
    FOREIGN KEY (Guide_ID) REFERENCES TOUR_GUIDE(Guide_ID)
);

CREATE TABLE TRANSPORT_VEHICLE (
    Vehicle_Reg_No VARCHAR(20) PRIMARY KEY,
    Vehicle_Type VARCHAR(40) NOT NULL,
    Seating_Capacity INT NOT NULL CHECK (Seating_Capacity > 0),
    Driver_Name VARCHAR(100) NOT NULL,
    Driver_Phone VARCHAR(20) NOT NULL
);

CREATE TABLE BOOKING (
    Booking_ID INT PRIMARY KEY,
    Tourist_ID INT NOT NULL,
    Package_ID INT NOT NULL,
    Booking_Date DATE NOT NULL,
    Travel_Date DATE NOT NULL,
    Total_Amount DECIMAL(10,2) NOT NULL CHECK (Total_Amount >= 0),
    Booking_Status ENUM('Confirmed','Cancelled','Completed') NOT NULL DEFAULT 'Confirmed',
    Guide_ID INT NULL,
    Assignment_Date DATE NULL,
    Vehicle_Reg_No VARCHAR(20) NULL,
    Pickup_Time TIME NULL,
    Drop_Location VARCHAR(150) NULL,
    FOREIGN KEY (Tourist_ID) REFERENCES TOURIST(Tourist_ID),
    FOREIGN KEY (Package_ID) REFERENCES TOUR_PACKAGE(Package_ID),
    FOREIGN KEY (Guide_ID) REFERENCES TOUR_GUIDE(Guide_ID),
    FOREIGN KEY (Vehicle_Reg_No) REFERENCES TRANSPORT_VEHICLE(Vehicle_Reg_No),
    CHECK (Travel_Date >= Booking_Date)
);

CREATE TABLE PACKAGE_SITE (
    Package_ID INT NOT NULL,
    Site_ID INT NOT NULL,
    Visit_Order INT NOT NULL CHECK (Visit_Order > 0),
    Allocated_Time_Mins INT NOT NULL CHECK (Allocated_Time_Mins > 0),
    PRIMARY KEY (Package_ID, Site_ID),
    UNIQUE (Package_ID, Visit_Order),
    FOREIGN KEY (Package_ID) REFERENCES TOUR_PACKAGE(Package_ID),
    FOREIGN KEY (Site_ID) REFERENCES HERITAGE_SITE(Site_ID)
);

CREATE TABLE TICKET (
    Booking_ID INT NOT NULL,
    Ticket_No INT NOT NULL,
    Issue_Timestamp DATETIME NOT NULL,
    Valid_Date DATE NOT NULL,
    Ticket_Price DECIMAL(8,2) NOT NULL CHECK (Ticket_Price >= 0),
    PRIMARY KEY (Booking_ID, Ticket_No),
    FOREIGN KEY (Booking_ID) REFERENCES BOOKING(Booking_ID)
);

CREATE TABLE PAYMENT (
    Payment_ID INT PRIMARY KEY,
    Booking_ID INT NOT NULL,
    Payment_Date DATE NOT NULL,
    Payment_Method VARCHAR(30) NOT NULL,
    Paid_Amount DECIMAL(10,2) NOT NULL CHECK (Paid_Amount > 0),
    Payment_Status ENUM('Paid','Refunded','Failed') NOT NULL,
    FOREIGN KEY (Booking_ID) REFERENCES BOOKING(Booking_ID)
);

CREATE TABLE FEEDBACK (
    Feedback_ID INT PRIMARY KEY,
    Tourist_ID INT NOT NULL,
    Site_ID INT NOT NULL,
    Rating_Score INT NOT NULL CHECK (Rating_Score BETWEEN 1 AND 5),
    Comments VARCHAR(500),
    Submission_Date DATE NOT NULL,
    FOREIGN KEY (Tourist_ID) REFERENCES TOURIST(Tourist_ID),
    FOREIGN KEY (Site_ID) REFERENCES HERITAGE_SITE(Site_ID)
);

INSERT INTO TOURIST VALUES
(1,'Aarav','Sharma','aarav@example.com','2001-04-12','Indian'),
(2,'Meera','Kaur','meera@example.com','1999-09-21','Indian');

INSERT INTO TOURIST_CONTACT VALUES
(1,'9876500001'),(1,'9876500002'),(2,'9876500003');

INSERT INTO TOUR_PACKAGE VALUES
(101,'Bathinda Heritage Day Tour',1,1500.00,'Heritage'),
(102,'Culture and Gardens Tour',2,2800.00,'Culture');

INSERT INTO HERITAGE_SITE VALUES
(201,'Qila Mubarak','Bathinda',50.00,'09:00:00','17:00:00'),
(202,'Rose Garden','Bathinda',0.00,'06:00:00','20:00:00'),
(203,'Chetak Park','Bathinda',20.00,'08:00:00','18:00:00');

INSERT INTO TOUR_GUIDE VALUES
(301,'Harpreet Singh','PB-GUIDE-301',800.00,'Active'),
(302,'Simran Kaur','PB-GUIDE-302',900.00,'On-Duty');

INSERT INTO GUIDE_LANGUAGE VALUES
(301,'Punjabi'),(301,'English'),(302,'Hindi'),(302,'Punjabi');

INSERT INTO TRANSPORT_VEHICLE VALUES
('PB03AB1234','SUV',6,'Raj Kumar','9876511111'),
('PB03CD5678','Van',10,'Amanpreet Singh','9876522222');

INSERT INTO BOOKING VALUES
(4001,1,101,'2026-11-01','2026-11-20',1500.00,'Confirmed',301,'2026-11-01','PB03AB1234','09:00:00','Qila Mubarak Gate'),
(4002,2,102,'2026-11-02','2026-11-25',2800.00,'Confirmed',NULL,NULL,NULL,NULL,NULL);

INSERT INTO PACKAGE_SITE VALUES
(101,201,1,120),(101,202,2,60),
(102,202,1,90),(102,203,2,120);

INSERT INTO TICKET VALUES
(4001,1,'2026-11-20 09:05:00','2026-11-20',50.00),
(4001,2,'2026-11-20 11:10:00','2026-11-20',0.00),
(4002,1,'2026-11-25 08:30:00','2026-11-25',20.00);

INSERT INTO PAYMENT VALUES
(5001,4001,'2026-11-01','UPI',1500.00,'Paid'),
(5002,4002,'2026-11-02','Card',2800.00,'Paid');

INSERT INTO FEEDBACK VALUES
(6001,1,201,5,'Excellent heritage tour.','2026-11-20'),
(6002,2,203,4,'Well maintained park.','2026-11-25');

SHOW TABLES;

SELECT b.Booking_ID, CONCAT(t.First_Name,' ',t.Last_Name) AS Tourist_Name,
       p.Package_Name, b.Travel_Date, b.Total_Amount, b.Booking_Status
FROM BOOKING b
JOIN TOURIST t ON b.Tourist_ID = t.Tourist_ID
JOIN TOUR_PACKAGE p ON b.Package_ID = p.Package_ID;

SELECT p.Package_Name, s.Site_Name, ps.Visit_Order, ps.Allocated_Time_Mins
FROM PACKAGE_SITE ps
JOIN TOUR_PACKAGE p ON ps.Package_ID = p.Package_ID
JOIN HERITAGE_SITE s ON ps.Site_ID = s.Site_ID
ORDER BY p.Package_ID, ps.Visit_Order;

SELECT b.Booking_ID, tk.Ticket_No, tk.Valid_Date,
       pay.Payment_ID, pay.Paid_Amount, pay.Payment_Status
FROM BOOKING b
LEFT JOIN TICKET tk ON b.Booking_ID = tk.Booking_ID
LEFT JOIN PAYMENT pay ON b.Booking_ID = pay.Booking_ID
ORDER BY b.Booking_ID, tk.Ticket_No;

SELECT f.Feedback_ID, CONCAT(t.First_Name,' ',t.Last_Name) AS Tourist_Name,
       s.Site_Name, f.Rating_Score, f.Comments
FROM FEEDBACK f
JOIN TOURIST t ON f.Tourist_ID = t.Tourist_ID
JOIN HERITAGE_SITE s ON f.Site_ID = s.Site_ID;

SELECT Tourist_ID, First_Name, Last_Name,
       TIMESTAMPDIFF(YEAR, Date_Of_Birth, CURDATE()) AS Age
FROM TOURIST;
