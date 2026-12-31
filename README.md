# fl_keys_coral_bleaching_project

Statistical Spatial Analysis of Coral Bleaching in the Florida Keys National Marine Sanctuary (2014–2023)

## Research Question

How have the frequency, spatial distribution, and reef-zone severity of coral bleaching across the Florida Keys National Marine Sanctuary (FKNMS) shifted between 2014 and 2023, and what do paired grid-cell comparisons reveal between major thermal stress events (2014 vs. 2023)?

## Project Overview and Methodology

To answer this question, this project harmonizes a decade of field survey records and applies standardized spatial gridding and longitudinal observer controls:

1. **Multi-Year Survey Harmonization (`2014–2023`):** Ten annual Mote Marine Laboratory / NOAA BleachWatch datasets (`BW_2014` through `BW_2023`) are standardized across inconsistent CSV and Excel schemas, date formats, and character encodings into a unified longitudinal dataset (`clean_data/all_years.csv`, $n = 3,124$ survey records).
2. **Observer Bias Control & Spatial Gridding:** To minimize citizen-science sampling variability across years, observations are filtered for high-frequency repeat observers—both for a single longitudinal observer (`cory_all_years.csv`, Cory Walter) and the top six repeat observers (`big_names_all_years.csv`)—and mapped onto a **55 × 10 spatial grid** (`24.43°N–25.57°N`, `80.10°W–83.10°W`) to evaluate cell-level bleaching proportions and paired statistical changes between 2014 and 2023.
3. **Reef-Zone Severity Modeling:** Categorical percent-bleached intervals (`0%` to `76–100%`) are converted to numerical severity midpoints and aggregated by reef habitat zone (`Patch Reef`, `Forereef`, `Back Reef`, `Inshore`) to track modal bleaching intensity across the 10-year window.

### Data Sources and Citations

#### 1. Coral Bleaching Field Observations
- **Citation:** Mote Marine Laboratory & NOAA Florida Keys National Marine Sanctuary (2014–2023). *Florida Keys BleachWatch Program Monitoring Dataset* [Data Files]. Archived via NOAA National Centers for Environmental Information (NCEI Accession `0140822`).
- **Acknowledgments:** Data were collected and compiled by the **Florida Keys BleachWatch Program** (coordinated by Mote Marine Laboratory in partnership with NOAA's Florida Keys National Marine Sanctuary) and its trained network of scientific divers, marine educators, and volunteer observers—including high-frequency contributors Cory Walter, Karen Neely, Kayla Nimmo, Peter Horton, Cindy Lewis, and Abigail S. Clark.
- **Data Caveats:** Survey density varies spatially and seasonally depending on weather windows, dive vessel access, and volunteer effort. Percent-bleached estimates are recorded in standardized categorical bins rather than continuous transect counts, and repeat-observer subsets are used to control for inter-observer reporting consistency.

## AI Disclosure

AI was used as a code-debugging, data-harmonization, and repository-organization aid.

## Dataset Details, Variables, & Data Issues

### Variable Units & Key Fields

- **Processed BleachWatch Datasets (`clean_data/all_years.csv`, `cory_all_years.csv`, `big_names_all_years.csv`):**
  - **Access:** Processed datasets are included in `clean_data/`; raw annual CSV/Excel files are excluded from this repository to keep the repository lightweight and adhere to archival data organization standards.
  - **Key Variables & Units:** `year` (integer survey year, `2014–2023`), `Date` (standardized date, `YYYY-MM-DD`), `Name` (observer name, categorical), `Location` (site/subregion name, categorical), `Reef Zone` (habitat zone, categorical), `GIS Latitude` and `GIS Longitude` (decimal degrees, WGS84), `Bleaching?` (presence/absence indicator, `"YES"` / `"NO"`), `Severity` (categorical severity rating), `% bleached` (categorical interval: `"0%"`, `"1 - 10%"`, `"11 - 30%"`, `"31 - 50%"`, `"51 - 75%"`, `"76 - 100%"`), `% pale` (categorical interval), `% recently dead` (categorical interval), `Depth (feet)` (survey depth in feet), and `Water Temp` (water temperature).

### Data Issues & How Datasets Combine

- **Schema & Encoding Challenges:** Across the 2014–2023 survey files, annual extracts arrived in mixed file formats (`.csv` for 2014–2017 and 2022; `.xlsx` with year-specific sheet tabs for 2018–2021 and 2023), inconsistent date strings (`MM/DD/YYYY` vs. Excel serial dates), empty placeholder columns (`...31`–`...211`), and `latin1` special characters in header names.
- **Combining & Gridding Datasets:** `scripts/01_data_cleaning.R` parses all date columns via `lubridate::mdy()`, harmonizes column headers to UTF-8, and binds all 10 years via `dplyr::bind_rows()`. Downstream scripts assign each georeferenced observation to a standardized `lat_bin` × `lng_bin` grid cell (`cell_id`) and map categorical `% bleached` intervals to numerical midpoints (`0%`, `5.5%`, `20.5%`, `40.5%`, `63%`, `88%`).

## Repository Structure & Reproducibility

To reproduce this analysis (place the 10 annual BleachWatch CSV/XLSX files into a local `raw_data/` directory before running step 1, or run steps 2–4 directly using `clean_data/all_years.csv`):

1. **`scripts/0_project_setup.ipynb`**: Google Colab setup notebook that mounts Google Drive, initializes the directory structure (`raw_data/`, `clean_data/`, `scripts/`, `results/`), and executes the R pipeline sequentially.
2. **`scripts/01_data_cleaning.R`**: Loads the 10 raw 2014–2023 BleachWatch files from `raw_data/`, standardizes dates and UTF-8 column headers, and exports `clean_data/all_years.csv`.
3. **`scripts/02_cory_observer_eda.R`**: Filters longitudinal records for Cory Walter (`clean_data/cory_all_years.csv`), aggregates bleaching proportions across the 55 × 10 spatial grid, runs a paired t-test comparing 2014 vs. 2023 shared cells, and saves figures/tables to `results/`.
4. **`scripts/03_multi_observer_grid.R`**: Evaluates spatial grid trends and 2014 vs. 2023 paired trajectories across the top six high-frequency observers (`clean_data/big_names_all_years.csv`) and saves outputs to `results/`.
5. **`scripts/04_reef_zone_heatmap.R`**: Computes modal annual bleaching severity across reef habitat zones and exports `results/figures/reef_zone_bleaching_heatmap.png`.
6. **`scripts/cory_dashboard.Rmd`**: R Markdown summary report visualizing annual bleaching presence/absence across Cory Walter's FKNMS surveys.
7. **`clean_data/`**: Contains harmonized longitudinal CSV datasets (`all_years.csv`, `cory_all_years.csv`, `big_names_all_years.csv`).
8. **`results/`**: Contains generated figures (`results/figures/`) and statistical summary tables (`results/tables/`).

**Required R Packages:** `readxl`, `dplyr`, `lubridate`, `readr`, `tidyr`, `ggplot2`, `leaflet`, `htmlwidgets`, `RColorBrewer`, `viridisLite`, `scales`.
