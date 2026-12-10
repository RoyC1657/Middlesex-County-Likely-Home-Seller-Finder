# Middlesex County Likely Home Seller Finder

Final project for Data Management for Data Science by Roy Corella

This project uses public NJ property tax records to find homes that are likely to be sold. I used every residential home in Middlesex County from 2024 and 2025. I cleaned the data with pandas, trained 3 models to predict which homes sold in 2024, and put everything in a SQLite database.

## Files

- `raw_data/` has the 2024 and 2025 tax records for Middlesex County (zipped so they fit on GitHub)
- `01_profile.ipynb` is my first look at the data for the interim report (you dont need to run this one, see below)
- `02_clean.ipynb` cleans the data and makes the features and the sold in 2024 label
- `03_model.ipynb` trains and compares the 3 models
- `04_database.ipynb` makes the database from `schema.sql`, loads the data and runs the SQL queries
- `schema.sql` has the tables, keys, constraints and the view
- `requirements.txt` is the list of Python libraries you need

## How to run it

1. Clone the repo

2. Install the libraries

```
pip install -r requirements.txt
```

3. Run the notebooks in this order since each one uses the files made by the one before it

   1. `02_clean.ipynb` (takes about a minute)
   2. `03_model.ipynb`
   3. `04_database.ipynb`

I used VS Code, just open each notebook and click Run All.

The `data` folder gets made when you run `02_clean.ipynb`. Everything in it is made by the code so I left it out of GitHub.

## About 01_profile.ipynb

This was my first look at the data for the interim report. It uses the Middlesex parcel and tax list files from the NJ Office of GIS, which were too big to put on GitHub. You dont need it to run the rest of the project, and the output is still saved in the notebook so you can see what I found.

## Where the data is from

I got the data from the Rutgers MOD IV Historical Database (https://modiv.rutgers.edu/). I picked all 25 towns in Middlesex County, property class 2 (residential), years 2024 and 2025, and checked Split Data By Year. Owner names are already removed from this data because of NJ's Daniel's Law, so I only show results by parcel ID and town.
