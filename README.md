# GANS – Data Engineering Pipeline

Gans is an e-scooter sharing start-up. How many scooters are needed in a city depends on the city itself, the weather, and how many people arrive by plane. This project collects that data from the web and from APIs, and stores it in a **MySQL** database with linked tables.

Cities: **Berlin · Hamburg · Munich**

## Data sources

| Data | Source | Method |
|---|---|---|
| City, country, latitude, longitude, population | Wikipedia | Web scraping (BeautifulSoup) |
| 5-day weather forecast (3-hour steps) | [OpenWeather API](https://openweathermap.org/forecast5) | REST API |
| Airports near each city and tomorrow's arrivals | [AeroDataBox API](https://rapidapi.com/aedbx-aedbx/api/aerodatabox/) (RapidAPI) | REST API |

## Repository contents

| File | What it does | Tables filled |
|---|---|---|
| `GANS.sql` | Creates the `gans` database and all tables with primary and foreign keys | – |
| `city_nd_population.ipynb` | Scrapes Wikipedia for each city's coordinates and population | `geo`, `population` |
| `weather (1).ipynb` | Reads the cities from `geo` and gets the weather forecast for each one | `weather` |
| `flight_nd_airports.ipynb` | Finds airports within 50 km of each city, then gets tomorrow's arrivals for each airport | `airports`, `cities_airports`, `flights` |

## Database structure

```
population ──┐
             ├──> geo <── cities_airports ──> airports <── flights
weather ─────┘
```

| Table | Content | Key / relation |
|---|---|---|
| `geo` | city, country, latitude, longitude | `city_id` (primary key) |
| `population` | city, population | `city_id` → `geo` |
| `weather` | forecast time, temperature, feels like, humidity, forecast, description, rain chance, rain in last 3h, wind speed, retrieval time | `city_id` → `geo` |
| `airports` | IATA code, ICAO code, airport name, latitude, longitude | `iata` (primary key) |
| `cities_airports` | bridge table between cities and airports | `city_id` → `geo`, `iata` → `airports` |
| `flights` | flight number, airline, departure airport, scheduled departure, scheduled arrival, status, retrieval time | `arrival_airport_iata` → `airports` |

**Why a bridge table?** One city can have several airports, and one airport can serve several cities. This many-to-many relationship is stored in `cities_airports`, so `airports` does not need a city column.

## How the pipelines work

**Weather** (`weather (1).ipynb`) is split into small functions:

```
retrieve_and_send_data()
 ├─ create_connection_string()   connect to MySQL
 ├─ fetch_cities_data()          read cities from `geo`
 ├─ fetch_weather_data()         call OpenWeather for each city (40 forecasts per city)
 └─ store_weather_data()         append to `weather`
```

**Flights** (`flight_nd_airports.ipynb`) follows the same pattern:

```
retrieve_and_send_flight_data()
 ├─ fetch_airports_data()        read airports from `airports`
 ├─ fetch_flight_data()          call AeroDataBox for tomorrow, in two 12-hour windows
 └─ store_flight_data()          append to `flights`
```

The AeroDataBox API returns at most 12 hours per request, so each day is fetched as `00:00–11:59` and `12:00–23:59`.

## How to run it

1. **Install the packages**
   ```
   pip install pandas requests beautifulsoup4 lat-lon-parser pytz sqlalchemy pymysql
   ```

2. **Add your credentials.** Create a file `my_keys.py` in the project folder. It is not part of this repository because it contains passwords.
   ```python
   mypassword = "your_mysql_password"
   my_api_key = "your_openweather_api_key"
   flight_api_key = "your_rapidapi_key"
   ```

3. **Create the database.** Open `GANS.sql` in MySQL Workbench and run the whole script (Ctrl+Shift+Enter).

4. **Run the notebooks in this order**
   1. `city_nd_population.ipynb`
   2. `weather (1).ipynb`
   3. `flight_nd_airports.ipynb`

## Example query

All tables joined together: each city with its population, airport, number of forecasts, and number of arrivals tomorrow.

```sql
SELECT g.city, p.population, a.iata, a.airport_name,
       (SELECT COUNT(*) FROM weather w WHERE w.city_id = g.city_id) AS forecasts,
       (SELECT COUNT(*) FROM flights f WHERE f.arrival_airport_iata = a.iata) AS arrivals_tomorrow
FROM geo g
JOIN population p ON g.city_id = p.city_id
JOIN cities_airports ca ON g.city_id = ca.city_id
JOIN airports a ON ca.iata = a.iata;
```

## Tools

Python · pandas · requests · BeautifulSoup · lat-lon-parser · SQLAlchemy · PyMySQL · MySQL Workbench · OpenWeather API · AeroDataBox API (RapidAPI)

## What I learned

- **Create the SQL tables before saving data with `to_sql`.** If the table doesn't exist yet, pandas creates its own version without primary and foreign keys, and the tables are no longer linked.
- **Store coordinates as `DECIMAL`, not `INT`.** With `INT`, Berlin's coordinates were rounded so far that its airport was more than 50 km away and was not found.
- **Use `.get()` with a default for optional JSON keys.** For example, `rain` only appears in the weather data when it has rained.
- **Respect API limits.** Waiting between requests (`time.sleep`) avoids rate-limit errors on the free plan.
