USE AirlineBooking;
GO

--adjust table

ALTER TABLE dbo.bookings
ALTER COLUMN book_date DATETIMEOFFSET(0) NOT NULL;
GO


CREATE TABLE dbo.bookings_staging (
    book_ref VARCHAR(6),
    book_date VARCHAR(50),
    total_amount VARCHAR(50)
);
GO

BULK INSERT dbo.bookings_staging
FROM '/var/opt/mssql/import/bookings.csv'
WITH (
    FORMAT = 'CSV',
    FIRSTROW = 2,
    TABLOCK
);
GO

SELECT * FROM dbo.bookings_staging;

SELECT
    book_date,
    TRY_CONVERT(
        DATETIMEOFFSET(0),
        LEFT(book_date, 19) +
        LEFT(RIGHT(book_date, 3), 3) + ':00'
    ) AS converted_date
FROM dbo.bookings_staging;

SELECT
    COUNT(*) AS total_rows,
    COUNT(
        TRY_CONVERT(
            DATETIMEOFFSET(0),
            LEFT(book_date, 19) +
            LEFT(RIGHT(book_date, 3), 3) + ':00'
        )
    ) AS converted_rows
FROM dbo.bookings_staging;

INSERT INTO dbo.bookings (
    book_ref,
    book_date,
    total_amount
)
SELECT
    book_ref,
    TRY_CONVERT(
        DATETIMEOFFSET(0),
        LEFT(book_date, 19) +
        LEFT(RIGHT(book_date, 3), 3) + ':00'
    ),
    TRY_CONVERT(DECIMAL(10,2), total_amount)
FROM dbo.bookings_staging;

SELECT COUNT(*) AS total_rows
FROM dbo.bookings;

SELECT TOP 5 *
FROM dbo.bookings;


--flights

CREATE TABLE dbo.flights_staging (
    flight_id VARCHAR(20),
    flight_no VARCHAR(20),
    scheduled_departure VARCHAR(50),
    scheduled_arrival VARCHAR(50),
    departure_airport VARCHAR(10),
    arrival_airport VARCHAR(10),
    status VARCHAR(20),
    aircraft_code VARCHAR(10),
    actual_departure VARCHAR(50),
    actual_arrival VARCHAR(50)
);
GO

BULK INSERT dbo.flights_staging
FROM '/var/opt/mssql/import/flights.csv'
WITH (
    FORMAT = 'CSV',
    FIRSTROW = 2,
    TABLOCK
);
GO

SELECT TOP 10 *
FROM dbo.flights_staging;

SELECT TOP 10
    scheduled_departure,
    TRY_CONVERT(
        DATETIMEOFFSET(0),
        LEFT(scheduled_departure, 19) +
        LEFT(RIGHT(scheduled_departure, 3), 3) + ':00'
    ) AS converted_departure
FROM dbo.flights_staging;



INSERT INTO dbo.flights (
    flight_id,
    flight_no,
    scheduled_departure,
    scheduled_arrival,
    departure_airport,
    arrival_airport,
    status,
    aircraft_code,
    actual_departure,
    actual_arrival
)
SELECT
    TRY_CONVERT(INT, flight_id),
    flight_no,

    TRY_CONVERT(
        DATETIMEOFFSET(0),
        LEFT(scheduled_departure, 19) +
        LEFT(RIGHT(scheduled_departure, 3), 3) + ':00'
    ),

    TRY_CONVERT(
        DATETIMEOFFSET(0),
        LEFT(scheduled_arrival, 19) +
        LEFT(RIGHT(scheduled_arrival, 3), 3) + ':00'
    ),

    departure_airport,
    arrival_airport,
    status,
    aircraft_code,

    CASE
        WHEN NULLIF(actual_departure, '\N') IS NULL THEN NULL
        ELSE TRY_CONVERT(
            DATETIMEOFFSET(0),
            LEFT(actual_departure, 19) +
            LEFT(RIGHT(actual_departure, 3), 3) + ':00'
        )
    END,

    CASE
        WHEN NULLIF(actual_arrival, '\N') IS NULL THEN NULL
        ELSE TRY_CONVERT(
            DATETIMEOFFSET(0),
            LEFT(actual_arrival, 19) +
            LEFT(RIGHT(actual_arrival, 3), 3) + ':00'
        )
    END

FROM dbo.flights_staging;


SELECT COUNT(*) AS total_rows
FROM dbo.flights;

SELECT TOP 10 *
FROM dbo.flights;


SELECT
    JSON_VALUE(model, '$.en') AS model_en
FROM dbo.aircrafts_data;


UPDATE dbo.aircrafts_data
SET
    model = JSON_VALUE(model, '$.en')