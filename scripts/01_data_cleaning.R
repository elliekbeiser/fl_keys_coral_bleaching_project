# scripts/01_data_cleaning.R
# Purpose: Read raw 2014-2023 Florida Keys BleachWatch datasets from raw_data/,
#          standardize date formats and character encoding, and export the
#          harmonized longitudinal dataset to clean_data/all_years.csv.

library(readxl)
library(dplyr)
library(lubridate)
library(readr)

# Ensure output directory exists
dir.create("clean_data", showWarnings = FALSE, recursive = TRUE)

# 1. Read 2014-2017 CSV files from raw_data/
df_2014 <- read.csv("raw_data/BW_2014_Data_MML.csv",
                    stringsAsFactors = FALSE,
                    check.names = FALSE)

df_2015 <- read.csv("raw_data/BW_2015_Data_MML.csv",
                    stringsAsFactors = FALSE,
                    check.names = FALSE)

df_2016 <- read.csv("raw_data/BW_2016_Data_MML-2016.csv",
                    stringsAsFactors = FALSE,
                    check.names = FALSE)

df_2017 <- read.csv("raw_data/BW_2017_Data_MML-2017.csv",
                    stringsAsFactors = FALSE,
                    check.names = FALSE)

# 2. Read 2018-2021 Excel files from raw_data/
df_2018 <- read_excel("raw_data/BW_2018_Data_MML.xlsx")
df_2019 <- read_excel("raw_data/BW_2019_Data_MML.xlsx")
df_2020 <- read_excel("raw_data/BW_2020_Data_MML.xlsx")
df_2021 <- read_excel("raw_data/BW_2021_Data_MML.xlsx", sheet = "2021")

# 3. Read 2022 CSV and 2023 Excel file from raw_data/
df_2022 <- read.csv("raw_data/BleachWatch_FKNMS_2022_data_430.csv",
                    stringsAsFactors = FALSE,
                    check.names = FALSE)

df_2023 <- read_excel("raw_data/BW_2023_Data_MML.xlsx", sheet = "2023")

# 4. Standardize character Date columns (MM/DD/YYYY) to Date objects
df_2014$Date <- mdy(df_2014$Date)
df_2015$Date <- mdy(df_2015$Date)
df_2016$Date <- mdy(df_2016$Date)
df_2017$Date <- mdy(df_2017$Date)
df_2022$Date <- mdy(df_2022$Date)

# 5. Combine all 10 years into a single longitudinal dataframe
all_years <- bind_rows(
  `2014` = df_2014,
  `2015` = df_2015,
  `2016` = df_2016,
  `2017` = df_2017,
  `2018` = df_2018,
  `2019` = df_2019,
  `2020` = df_2020,
  `2021` = df_2021,
  `2022` = df_2022,
  `2023` = df_2023,
  .id = "year"
)

# 6. Clean column name encoding (latin1 -> UTF-8)
names(all_years) <- iconv(names(all_years), from = "latin1", to = "UTF-8", sub = "")

# 7. Export combined dataset into clean_data/
write.csv(all_years, "clean_data/all_years.csv", row.names = FALSE)

cat("Saved clean_data/all_years.csv with", nrow(all_years), "rows across years:",
    paste(unique(all_years$year), collapse = ", "), "\n")
