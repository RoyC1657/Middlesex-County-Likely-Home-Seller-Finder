-- schema.sql
-- Data Management Project - NJ Likely Seller Project
-- Roy Corella
-- Database is Azure SQL so this uses T-SQL
-- Data comes from the Middlesex County tax list (MiddlesexTaxList.dbf) from NJGIN



-- this is where the raw data goes first, everything is text so nothing fails when loading
-- after this we clean it and move it into the real tables
CREATE TABLE stg_tax_list (
    GIS_PIN      NVARCHAR(50),
    CD_CODE      NVARCHAR(10),
    BLOCK        NVARCHAR(20),
    LOT          NVARCHAR(20),
    QUALIFIER    NVARCHAR(20),
    PROP_CLASS   NVARCHAR(10),
    COUNTY       NVARCHAR(50),
    MUN_NAME     NVARCHAR(100),
    PROP_LOC     NVARCHAR(200),
    ST_ADDRESS   NVARCHAR(200),
    CITY_STATE   NVARCHAR(100),
    ZIP_CODE     NVARCHAR(20),
    LAND_VAL     NVARCHAR(30),
    IMPRVT_VAL   NVARCHAR(30),
    NET_VALUE    NVARCHAR(30),
    LAST_YR_TX   NVARCHAR(30),
    BLDG_DESC    NVARCHAR(100),
    LAND_DESC    NVARCHAR(100),
    CALC_ACRE    NVARCHAR(30),
    BLDG_CLASS   NVARCHAR(20),
    DEED_BOOK    NVARCHAR(20),
    DEED_PAGE    NVARCHAR(20),
    DEED_DATE    NVARCHAR(30),
    YR_CONSTR    NVARCHAR(10),
    SALES_CODE   NVARCHAR(10),
    SALE_PRICE   NVARCHAR(30),
    DWELL        NVARCHAR(10),
    COMM_DWELL   NVARCHAR(10),
    ZIP5         NVARCHAR(10)
);


-- municipalities table
-- one row for each town
-- equalization ratio will be added later, it is used to estimate market value
CREATE TABLE municipalities (
    cd_code             CHAR(4)        NOT NULL PRIMARY KEY,  -- town code like 1201
    mun_name            NVARCHAR(100)  NOT NULL,
    county              NVARCHAR(50)   NOT NULL,
    equalization_ratio  DECIMAL(6,2)   NULL,
    CONSTRAINT chk_eq_ratio CHECK (equalization_ratio IS NULL OR equalization_ratio BETWEEN 1 AND 300)
);


-- parcels table
-- one row for each property
-- gis_pin is the same as PAMS_PIN in the parcels shapefile so we can join them
CREATE TABLE parcels (
    gis_pin      NVARCHAR(50)   NOT NULL PRIMARY KEY,
    cd_code      CHAR(4)        NOT NULL,
    block        NVARCHAR(20)   NOT NULL,
    lot          NVARCHAR(20)   NOT NULL,
    qualifier    NVARCHAR(20)   NULL,      -- mostly blank, used for condos
    prop_class   NVARCHAR(10)   NOT NULL,  -- 2 is residential
    prop_loc     NVARCHAR(200)  NULL,      -- address of the property
    calc_acre    DECIMAL(10,4)  NULL,
    yr_constr    SMALLINT       NULL,      -- year built, 0 in the data becomes NULL
    bldg_desc    NVARCHAR(100)  NULL,
    dwell        SMALLINT       NULL,
    CONSTRAINT fk_parcels_muni FOREIGN KEY (cd_code) REFERENCES municipalities(cd_code),
    CONSTRAINT chk_yr_constr CHECK (yr_constr IS NULL OR yr_constr BETWEEN 1700 AND 2030),
    CONSTRAINT chk_acre CHECK (calc_acre IS NULL OR calc_acre >= 0)
);


-- assessments table
-- one row for each property for each tax year
-- I put tax_year in the primary key so I can add more years later
-- the owner mailing address is here because it can change every year
CREATE TABLE assessments (
    gis_pin           NVARCHAR(50)   NOT NULL,
    tax_year          SMALLINT       NOT NULL,
    land_val          DECIMAL(14,2)  NOT NULL,
    imprvt_val        DECIMAL(14,2)  NOT NULL,
    net_value         DECIMAL(14,2)  NOT NULL,
    last_yr_tax       DECIMAL(14,2)  NULL,
    mail_street       NVARCHAR(200)  NULL,  -- owner mailing address
    mail_city_state   NVARCHAR(100)  NULL,
    mail_zip          NVARCHAR(10)   NULL,
    CONSTRAINT pk_assessments PRIMARY KEY (gis_pin, tax_year),
    CONSTRAINT fk_assess_parcel FOREIGN KEY (gis_pin) REFERENCES parcels(gis_pin),
    CONSTRAINT chk_vals CHECK (land_val >= 0 AND imprvt_val >= 0 AND net_value >= 0),
    CONSTRAINT chk_tax CHECK (last_yr_tax IS NULL OR last_yr_tax >= 0)
);


-- sales table
-- one row for each sale
-- I am keeping the $0 and $1 sales instead of deleting them
-- is_usable will mark if it was a real sale or not
CREATE TABLE sales (
    sale_id      INT IDENTITY(1,1) PRIMARY KEY,  -- auto number
    gis_pin      NVARCHAR(50)   NOT NULL,
    deed_date    DATE           NOT NULL,
    sale_price   DECIMAL(14,2)  NOT NULL,
    sales_code   NVARCHAR(10)   NULL,
    deed_book    NVARCHAR(20)   NULL,
    deed_page    NVARCHAR(20)   NULL,
    is_usable    BIT            NOT NULL DEFAULT 0,  -- 1 = real sale, 0 = not
    CONSTRAINT fk_sales_parcel FOREIGN KEY (gis_pin) REFERENCES parcels(gis_pin),
    CONSTRAINT chk_price CHECK (sale_price >= 0),
    CONSTRAINT chk_deed_date CHECK (deed_date >= '1900-01-01'),
    CONSTRAINT uq_sale UNIQUE (gis_pin, deed_date, deed_book, deed_page)  -- stops duplicate sales
);
