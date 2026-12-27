CREATE Database AirlineBooking;

USE AirlineBooking;

--A. Create Tables

-- 1. Aircrafts Data
CREATE TABLE dbo.aircrafts_data (
    aircraft_code CHAR(3) NOT NULL,
    model NVARCHAR(MAX) NOT NULL,
    range INT NOT NULL,
    CONSTRAINT aircrafts_range_check CHECK (range > 0)
);
GO

CREATE TABLE dbo.airports_data (
    airport_code CHAR(3) NOT NULL,
    airport_name NVARCHAR(MAX) NOT NULL,
    city NVARCHAR(MAX) NOT NULL,
    coordinates GEOGRAPHY NOT NULL,
    timezone NVARCHAR(MAX) NOT NULL
);
GO

-- 3. Boarding Passes
CREATE TABLE dbo.boarding_passes (
    ticket_no CHAR(13) NOT NULL,
    flight_id INT NOT NULL,
    boarding_no INT NOT NULL,
    seat_no VARCHAR(4) NOT NULL
);
GO

-- 4. Bookings
CREATE TABLE dbo.bookings (
    book_ref CHAR(6) NOT NULL,
    book_date DATETIMEOFFSET NOT NULL,
    total_amount DECIMAL(10,2) NOT NULL
);
GO

-- 5. Flights
CREATE TABLE dbo.flights (
    flight_id INT NOT NULL,
    flight_no CHAR(6) NOT NULL,
    scheduled_departure DATETIMEOFFSET NOT NULL,
    scheduled_arrival DATETIMEOFFSET NOT NULL,
    departure_airport CHAR(3) NOT NULL,
    arrival_airport CHAR(3) NOT NULL,
    status VARCHAR(20) NOT NULL,
    aircraft_code CHAR(3) NOT NULL,
    actual_departure DATETIMEOFFSET,
    actual_arrival DATETIMEOFFSET
);
GO

-- 6. Seats
CREATE TABLE dbo.seats (
    aircraft_code CHAR(3) NOT NULL,
    seat_no VARCHAR(4) NOT NULL,
    fare_conditions VARCHAR(10) NOT NULL
);
GO

-- 7. Ticket Flights
CREATE TABLE dbo.ticket_flights (
    ticket_no CHAR(13) NOT NULL,
    flight_id INT NOT NULL,
    fare_conditions VARCHAR(10) NOT NULL,
    amount DECIMAL(10,2) NOT NULL
);
GO

-- 8. Tickets
CREATE TABLE dbo.tickets (
    ticket_no CHAR(13) NOT NULL,
    book_ref CHAR(6) NOT NULL,
    passenger_id VARCHAR(20) NOT NULL
);
GO


--B. Import Data from CSV Files

-- 1. Aircrafts Data
BULK INSERT dbo.aircrafts_data
FROM '/var/opt/mssql/import/aircrafts_data.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, TABLOCK);
GO

-- 2. Airports Data
BULK INSERT dbo.airports_data
FROM '/var/opt/mssql/import/airports_data.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, TABLOCK);
GO

-- 3. Boarding Passes
BULK INSERT dbo.boarding_passes
FROM '/var/opt/mssql/import/boarding_passes.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, TABLOCK);
GO

-- 4. Bookings
BULK INSERT dbo.bookings
FROM '/var/opt/mssql/import/bookings.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, TABLOCK);
GO

-- 5. Flights
BULK INSERT dbo.flights
FROM '/var/opt/mssql/import/flights.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, TABLOCK);
GO

-- 6. Seats
BULK INSERT dbo.seats
FROM '/var/opt/mssql/import/seats.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, TABLOCK);
GO

-- 7. Ticket Flights
BULK INSERT dbo.ticket_flights
FROM '/var/opt/mssql/import/ticket_flights.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, TABLOCK);
GO

-- 8. Tickets
BULK INSERT dbo.tickets
FROM '/var/opt/mssql/import/tickets.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, TABLOCK);
GO


--C.Create PK

USE AirlineBooking;
GO

-- 1. aircrafts_data
ALTER TABLE dbo.aircrafts_data
ADD CONSTRAINT PK_aircrafts_data
PRIMARY KEY (aircraft_code);
GO

-- 2. airports_data
ALTER TABLE dbo.airports_data
ADD CONSTRAINT PK_airports_data
PRIMARY KEY (airport_code);
GO

-- 3. boarding_passes
ALTER TABLE dbo.boarding_passes
ADD CONSTRAINT PK_boarding_passes
PRIMARY KEY (ticket_no, flight_id);
GO

-- 4. bookings
ALTER TABLE dbo.bookings
ADD CONSTRAINT PK_bookings
PRIMARY KEY (book_ref);
GO

-- 5. flights
ALTER TABLE dbo.flights
ADD CONSTRAINT PK_flights
PRIMARY KEY (flight_id);
GO

-- 6. seats
ALTER TABLE dbo.seats
ADD CONSTRAINT PK_seats
PRIMARY KEY (aircraft_code, seat_no);
GO

-- 7. ticket_flights
ALTER TABLE dbo.ticket_flights
ADD CONSTRAINT PK_ticket_flights
PRIMARY KEY (ticket_no, flight_id);
GO

-- 8. tickets
ALTER TABLE dbo.tickets
ADD CONSTRAINT PK_tickets
PRIMARY KEY (ticket_no);
GO


--Check for Orphan Records

USE AirlineBooking;
GO

-- 1. flights → aircrafts_data
SELECT COUNT(*) AS orphan_count
FROM dbo.flights f
LEFT JOIN dbo.aircrafts_data a
    ON f.aircraft_code = a.aircraft_code
WHERE a.aircraft_code IS NULL;

-- 2. flights → airports_data (departure)
SELECT COUNT(*) AS orphan_count
FROM dbo.flights f
LEFT JOIN dbo.airports_data a
    ON f.departure_airport = a.airport_code
WHERE a.airport_code IS NULL;

-- 3. flights → airports_data (arrival)
SELECT COUNT(*) AS orphan_count
FROM dbo.flights f
LEFT JOIN dbo.airports_data a
    ON f.arrival_airport = a.airport_code
WHERE a.airport_code IS NULL;

-- 4. seats → aircrafts_data
SELECT COUNT(*) AS orphan_count
FROM dbo.seats s
LEFT JOIN dbo.aircrafts_data a
    ON s.aircraft_code = a.aircraft_code
WHERE a.aircraft_code IS NULL;

-- 5. tickets → bookings
SELECT COUNT(*) AS orphan_count
FROM dbo.tickets t
LEFT JOIN dbo.bookings b
    ON t.book_ref = b.book_ref
WHERE b.book_ref IS NULL;

-- 6. ticket_flights → tickets
SELECT COUNT(*) AS orphan_count
FROM dbo.ticket_flights tf
LEFT JOIN dbo.tickets t
    ON tf.ticket_no = t.ticket_no
WHERE t.ticket_no IS NULL;

-- 7. ticket_flights → flights
SELECT COUNT(*) AS orphan_count
FROM dbo.ticket_flights tf
LEFT JOIN dbo.flights f
    ON tf.flight_id = f.flight_id
WHERE f.flight_id IS NULL;

-- 8. boarding_passes → tickets
SELECT COUNT(*) AS orphan_count
FROM dbo.boarding_passes bp
LEFT JOIN dbo.tickets t
    ON bp.ticket_no = t.ticket_no
WHERE t.ticket_no IS NULL;

-- 9. boarding_passes → flights
SELECT COUNT(*) AS orphan_count
FROM dbo.boarding_passes bp
LEFT JOIN dbo.flights f
    ON bp.flight_id = f.flight_id
WHERE f.flight_id IS NULL;


--D. Create FK

USE AirlineBooking;
GO

-- 1. flights → aircrafts_data
ALTER TABLE dbo.flights
ADD CONSTRAINT FK_flights_aircrafts_data
FOREIGN KEY (aircraft_code)
REFERENCES dbo.aircrafts_data(aircraft_code);
GO

-- 2. flights → airports_data (departure)
ALTER TABLE dbo.flights
ADD CONSTRAINT FK_flights_departure_airport
FOREIGN KEY (departure_airport)
REFERENCES dbo.airports_data(airport_code);
GO

-- 3. flights → airports_data (arrival)
ALTER TABLE dbo.flights
ADD CONSTRAINT FK_flights_arrival_airport
FOREIGN KEY (arrival_airport)
REFERENCES dbo.airports_data(airport_code);
GO

-- 4. seats → aircrafts_data
ALTER TABLE dbo.seats
ADD CONSTRAINT FK_seats_aircrafts_data
FOREIGN KEY (aircraft_code)
REFERENCES dbo.aircrafts_data(aircraft_code);
GO

-- 5. tickets → bookings
ALTER TABLE dbo.tickets
ADD CONSTRAINT FK_tickets_bookings
FOREIGN KEY (book_ref)
REFERENCES dbo.bookings(book_ref);
GO

-- 6. ticket_flights → tickets
ALTER TABLE dbo.ticket_flights
ADD CONSTRAINT FK_ticket_flights_tickets
FOREIGN KEY (ticket_no)
REFERENCES dbo.tickets(ticket_no);
GO

-- 7. ticket_flights → flights
ALTER TABLE dbo.ticket_flights
ADD CONSTRAINT FK_ticket_flights_flights
FOREIGN KEY (flight_id)
REFERENCES dbo.flights(flight_id);
GO

-- 8. boarding_passes → tickets
ALTER TABLE dbo.boarding_passes
ADD CONSTRAINT FK_boarding_passes_tickets
FOREIGN KEY (ticket_no)
REFERENCES dbo.tickets(ticket_no);
GO

-- 9. boarding_passes → flights
ALTER TABLE dbo.boarding_passes
ADD CONSTRAINT FK_boarding_passes_flights
FOREIGN KEY (flight_id)
REFERENCES dbo.flights(flight_id);
GO