-- schema.sql
-- Data Management Project - NJ Likely Seller Project
-- Roy Corella
-- Database is SQLite (built into Python)
-- Data comes from the Rutgers MOD IV database, Middlesex County, residential homes, 2024 and 2025


-- towns table
-- one row for each town
CREATE TABLE towns (
    town_code   TEXT PRIMARY KEY,     -- like 1201
    town_name   TEXT NOT NULL
);


-- parcels table
-- one row for each home, stuff about the home that doesnt really change
CREATE TABLE parcels (
    gis_pin            TEXT PRIMARY KEY,      -- unique ID for each property
    town_code          TEXT NOT NULL,
    property_address   TEXT,
    home_type          TEXT,                  -- single family, townhouse, etc
    year_built         INTEGER,
    FOREIGN KEY (town_code) REFERENCES towns(town_code),
    CHECK (year_built IS NULL OR year_built BETWEEN 1700 AND 2025)
);


-- assessments table
-- one row for each home for each tax year
-- tax_year is part of the primary key so I can add more years later
-- the owner mailing address is here because it can change every year
CREATE TABLE assessments (
    gis_pin            TEXT NOT NULL,
    tax_year           INTEGER NOT NULL,
    land_value         REAL,
    building_value     REAL,
    total_value        REAL,
    mail_street        TEXT,      -- owner mailing address
    mail_city_state    TEXT,
    mail_state         TEXT,
    absentee_owner     INTEGER,   -- 1 = owner doesnt live there
    senior_owner       INTEGER,
    veteran_owner      INTEGER,
    PRIMARY KEY (gis_pin, tax_year),
    FOREIGN KEY (gis_pin) REFERENCES parcels(gis_pin),
    CHECK (land_value >= 0 AND building_value >= 0 AND total_value >= 0),
    CHECK (absentee_owner IN (0, 1))
);


-- sales table
-- one row for each sale
-- I keep $0 and $1 sales and use is_real_sale to mark them instead of deleting
CREATE TABLE sales (
    sale_id        INTEGER PRIMARY KEY AUTOINCREMENT,
    gis_pin        TEXT NOT NULL,
    deed_date      TEXT NOT NULL,       -- YYYY-MM-DD
    sale_price     REAL,
    is_real_sale   INTEGER NOT NULL,    -- 1 = sold for more than $1000
    FOREIGN KEY (gis_pin) REFERENCES parcels(gis_pin),
    CHECK (sale_price IS NULL OR sale_price >= 0),
    CHECK (deed_date >= '1900-01-01'),
    UNIQUE (gis_pin, deed_date)        -- stops the same sale from being added twice
);


-- seller scores from the random forest model
CREATE TABLE seller_scores (
    gis_pin        TEXT PRIMARY KEY,
    seller_score   REAL NOT NULL,
    FOREIGN KEY (gis_pin) REFERENCES parcels(gis_pin),
    CHECK (seller_score BETWEEN 0 AND 1)
);


-- view that puts the features and the label together
-- years owned and out of state are worked out here in SQL
CREATE VIEW vw_seller_features AS
SELECT
    p.gis_pin,
    t.town_name,
    p.home_type,
    a.total_value,
    a.absentee_owner,
    CASE WHEN a.mail_state IS NOT NULL AND a.mail_state <> 'NJ' THEN 1 ELSE 0 END AS out_of_state,
    a.senior_owner,
    a.veteran_owner,
    2024 - p.year_built AS home_age,
    -- last sale before 2024
    (SELECT 2024 - CAST(substr(MAX(s.deed_date), 1, 4) AS INTEGER)
       FROM sales s
      WHERE s.gis_pin = p.gis_pin AND s.deed_date < '2024-01-01') AS years_owned,
    -- did it have a real sale in 2024
    CASE WHEN EXISTS (SELECT 1 FROM sales s
                       WHERE s.gis_pin = p.gis_pin
                         AND s.deed_date BETWEEN '2024-01-01' AND '2024-12-31'
                         AND s.is_real_sale = 1)
         THEN 1 ELSE 0 END AS sold_2024,
    sc.seller_score
FROM parcels p
JOIN towns t ON p.town_code = t.town_code
JOIN assessments a ON p.gis_pin = a.gis_pin AND a.tax_year = 2024
LEFT JOIN seller_scores sc ON p.gis_pin = sc.gis_pin;
