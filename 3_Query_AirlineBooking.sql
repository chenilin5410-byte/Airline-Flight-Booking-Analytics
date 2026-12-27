USE AirlineBooking;
GO

---A.Basic flight information

--Each table

SELECT *
FROM aircrafts_data;

SELECT *
FROM airports_data;

SELECT * 
FROM boarding_passes;

SELECT * 
FROM bookings;

SELECT *
FROM flights;

SELECT *
FROM seats;

SELECT *
FROM tickets;

SELECT *
FROM ticket_flights;


--Flight in Each Airport Overview

SELECT ap.airport_code, airport_name, city, flight_no, departure_airport, arrival_airport, model
FROM Airports_data as ap
JOIN flights as f
    ON ap.airport_code = f.departure_airport
    OR ap.airport_code = f.arrival_airport

JOIN aircrafts_data as ac
    ON f.aircraft_code = ac.aircraft_code
;


--Flight Status Overview
SELECT status, COUNT(*) AS flight_count
FROM flights
GROUP BY status



--Aircraft Seat Capacity
SELECT ac.aircraft_code, model, COUNT(seat_no) AS total_seats
FROM aircrafts_data AS ac
JOIN seats AS s
    ON ac.aircraft_code = s.aircraft_code
GROUP BY ac.aircraft_code, model;


--Seat Availability

SELECT f.flight_id, f.flight_no, f.aircraft_code, s.total_seats, 
        ISNULL(bp.occupied_seats,0) AS occupied_seats,
        s.total_seats - ISNULL(bp.occupied_seats,0) AS available_seats,
        CAST(ISNULL(bp.occupied_seats,0)* 100.0 / s.total_seats  AS DECIMAL(5,2)) AS occupancy_rate

FROM flights AS f
JOIN (
    SELECT aircraft_code, COUNT(seat_no) AS total_seats
    FROM seats
    GROUP BY aircraft_code
    ) s
    ON f.aircraft_code = s.aircraft_code

LEFT JOIN (
    SELECT flight_id, COUNT(DISTINCT seat_no) AS occupied_seats
    FROM boarding_passes
    GROUP BY flight_id
    ) bp
    ON f.flight_id = bp.flight_id



---B. Business Analysis


--Monthly Booking Trends

SELECT YEAR(book_date) AS booking_year, MONTH(book_date) AS booking_month, COUNT(*) AS monthly_bookings
FROM bookings
GROUP BY YEAR(book_date), MONTH(book_date)
ORDER BY monthly_bookings DESC;


--Monthly Revenue

SELECT YEAR(book_date) AS booking_year, MONTH(book_date) AS booking_month, SUM(total_amount) AS monthly_revenue
FROM bookings
GROUP BY YEAR(book_date), MONTH(book_date)
ORDER BY monthly_revenue DESC;


--Popular Routes

SELECT dep.city, departure_airport, arr.city, arrival_airport, COUNT(passenger_id) AS passenger_count
FROM flights as f
JOIN boarding_passes as bp
    ON f.flight_id = bp.flight_id
JOIN tickets as t
    ON bp.ticket_no = t.ticket_no

JOIN airports_data AS dep
    ON f.departure_airport = dep.airport_code

JOIN airports_data AS arr
    ON f.arrival_airport = arr.airport_code

GROUP BY dep.city, departure_airport, arr.city, arrival_airport
ORDER BY passenger_count DESC




--Revenue by Route

SELECT dep.city, departure_airport, arr.city, arrival_airport, SUM(b.total_amount) AS total_revenue
FROM flights as f
JOIN boarding_passes as bp
    ON f.flight_id = bp.flight_id
JOIN tickets as t
    ON bp.ticket_no = t.ticket_no

JOIN airports_data AS dep
    ON f.departure_airport = dep.airport_code

JOIN airports_data AS arr
    ON f.arrival_airport = arr.airport_code

JOIN bookings AS b
    ON t.book_ref = b.book_ref

GROUP BY dep.city, departure_airport, arr.city, arrival_airport
ORDER BY total_revenue DESC


--Revenue by Fare Conditions

SELECT fare_conditions, SUM(amount) AS total_revenue
FROM ticket_flights
GROUP BY fare_conditions;


--Average price by Fare Conditions
SELECT fare_conditions, AVG(amount) AS avg_price
FROM ticket_flights
GROUP BY fare_conditions
ORDER BY avg_price DESC;


--Average Flight Occupancy by model / Create CTE

WITH flight_occupancy AS (
    SELECT 
    model,
    AVG(CAST(ISNULL(bp.occupied_seats,0)* 100.0 / s.total_seats  AS DECIMAL(5,2))) AS avg_occupancy_rate

    FROM flights AS f
    JOIN (
        SELECT aircraft_code, COUNT(seat_no) AS total_seats
        FROM seats
        GROUP BY aircraft_code
        ) s
        ON f.aircraft_code = s.aircraft_code

    JOIN (
        SELECT flight_id, COUNT(DISTINCT seat_no) AS occupied_seats
        FROM boarding_passes
        GROUP BY flight_id
        ) bp
        ON f.flight_id = bp.flight_id

    RIGHT JOIN aircrafts_data AS ac
        ON f.aircraft_code = ac.aircraft_code
    GROUP BY model
)

SELECT *
FROM flight_occupancy


--Stored Procedure
USE AirlineBooking;
GO

CREATE PROCEDURE sp_BookTicket
    @book_ref CHAR(6),
    @ticket_no CHAR(13),
    @passenger_id VARCHAR(20),
    @flight_id INT,
    @fare_conditions VARCHAR(10),
    @amount DECIMAL(10,2)

AS
BEGIN
    BEGIN TRANSACTION;

    -- Step 1: Create Booking
    INSERT INTO bookings
        (book_ref, book_date, total_amount)
    VALUES
        (@book_ref, SYSDATETIMEOFFSET(), @amount);

    -- Step 2: Create Ticket
    INSERT INTO tickets
        (ticket_no, book_ref, passenger_id)
    VALUES
        (@ticket_no, @book_ref, @passenger_id);

    -- Step 3: Assign Ticket to Flight
    INSERT INTO ticket_flights
        (ticket_no, flight_id, fare_conditions, amount)
    VALUES
        (@ticket_no, @flight_id, @fare_conditions, @amount);

    COMMIT TRANSACTION;
END;
GO

EXEC sp_BookTicket
    @book_ref = 'ZZZ123',
    @ticket_no = '1234567890123',
    @passenger_id = 'ABCD 123456',
    @flight_id = 1185,
    @fare_conditions = 'Economy',
    @amount = 500.00;

SELECT * 
FROM bookings
WHERE book_ref = 'ZZZ123';



--Create trigger

CREATE TABLE aircraft_log (
    log_id INT IDENTITY(1,1) PRIMARY KEY,
    aircraft_code CHAR(3),
    model NVARCHAR(MAX),
    action_type VARCHAR(20),
    action_date DATETIME2
);


USE AirlineBooking;
GO

CREATE TRIGGER trg_AfterInsertAircraft
ON aircrafts_data
AFTER INSERT
AS
BEGIN

    INSERT INTO aircraft_log
        (aircraft_code, model, action_type, action_date)

    SELECT
        aircraft_code,
        model,
        'INSERT',
        GETDATE()
    FROM inserted;

END;
GO


--Test trigger
INSERT INTO aircrafts_data (aircraft_code, model, range)
VALUES ('888', 'Airbus A888', 8000);


SELECT *
FROM aircraft_log



--Passenger Non-Clustered Index

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

USE AirlineBooking;
GO

CREATE NONCLUSTERED INDEX idx_passenger_id
ON tickets(passenger_id);
GO

SELECT *
FROM tickets
WHERE passenger_id = '1282 968975'
;


SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;