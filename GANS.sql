DROP DATABASE IF EXISTS gans;
CREATE DATABASE gans;
USE gans;

CREATE TABLE geo (
    city_id INT AUTO_INCREMENT,
    city VARCHAR(255) NOT NULL,
    latitude DECIMAL(9,6),
    longitude DECIMAL(9,6),
    country VARCHAR(255) NOT NULL,
    PRIMARY KEY (city_id)
);
SELECT * FROM geo;
CREATE TABLE population (
    city_id INT AUTO_INCREMENT,
    city VARCHAR(255) NOT NULL,
    population INT,
    PRIMARY KEY (city_id),
    FOREIGN KEY (city_id) REFERENCES geo(city_id)
);
SELECT * FROM population;

CREATE TABLE weather (
    weather_id INT AUTO_INCREMENT,
    city_id INT NOT NULL,
    forecast_time DATETIME,
    temperature FLOAT,
    feels_like FLOAT,
    humidity INT,
    forecast VARCHAR(255),
    description VARCHAR(255),
    rain_chance FLOAT,
    rain_in_last_3h FLOAT,
    wind_speed FLOAT,
    data_retrieved_at DATETIME,
    PRIMARY KEY (weather_id),
    FOREIGN KEY (city_id) REFERENCES geo(city_id)
);

SELECT * FROM weather;


CREATE TABLE airports (
    iata VARCHAR(10),
    icao VARCHAR(10),
    airport_name VARCHAR(255),
    latitude FLOAT,
    longitude FLOAT,
    PRIMARY KEY (iata)
);

SELECT * FROM airports;

CREATE TABLE cities_airports (
    city_id INT NOT NULL,
    iata VARCHAR(10) NOT NULL,
    PRIMARY KEY (city_id, iata),
    FOREIGN KEY (city_id) REFERENCES geo(city_id),
    FOREIGN KEY (iata) REFERENCES airports(iata)
);

SELECT * FROM cities_airports;

CREATE TABLE flights (
    flight_id INT AUTO_INCREMENT,
    flight_number VARCHAR(20),
    airline VARCHAR(255),
    arrival_airport_iata VARCHAR(10),
    departure_airport_iata VARCHAR(10),
    scheduled_departure DATETIME,
    scheduled_arrival DATETIME,
    status VARCHAR(50),
    data_retrieved_at DATETIME,
    PRIMARY KEY (flight_id),
    FOREIGN KEY (arrival_airport_iata) REFERENCES airports(iata)
);

SELECT * FROM flights;
