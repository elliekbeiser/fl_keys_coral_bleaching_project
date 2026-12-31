# scripts/04_reef_zone_heatmap.R
# Purpose: Standardize Reef Zone labels and % bleached categories from
#          clean_data/all_years.csv and export the 2014-2023 Reef Zone
#          bleaching severity heatmap to results/figures/.

library(dplyr)
library(tidyr)
library(ggplot2)
library(RColorBrewer)
library(viridisLite)
library(scales)

dir.create("results/figures", showWarnings = FALSE, recursive = TRUE)

# 1. Load combined dataset from clean_data/
the_csv <- read.csv("clean_data/all_years.csv",
                    stringsAsFactors = FALSE,
                    check.names = FALSE)

# 2. Standardize Reef Zone categories
the_csv$`Reef Zone` <- trimws(the_csv$`Reef Zone`)

reefs_clean <- the_csv %>%
  mutate(`Reef Zone` = case_when(
    `Reef Zone` %in% c("other/don't know", "Other/Don't Know", "", "no data") ~ "Other",
    `Reef Zone` == "deep reef" ~ "Deep Reef",
    `Reef Zone` %in% c("Patch Reef", "Patch reef", "patch reef") ~ "Patch Reef",
    `Reef Zone` %in% c("Mid-Channel Reef", "mid-channel reef") ~ "Mid-Channel Reef",
    `Reef Zone` == "hardbottom" ~ "Hardbottom",
    `Reef Zone` == "reef" ~ "Reef",
    `Reef Zone` == "forereef" ~ "Forereef",
    `Reef Zone` %in% c("inshore", "Inshore Patch") ~ "Inshore",
    TRUE ~ `Reef Zone`
  ))

# 3. Standardize % bleached categories and numeric severity score (0-5)
bleaching_clean <- reefs_clean %>%
  mutate(`% bleached` = trimws(`% bleached`)) %>%
  mutate(`% bleached` = case_when(
    `% bleached` == "0" ~ "0%",
    `% bleached` %in% c("", "no data") ~ "Not Provided",
    TRUE ~ `% bleached`
  ))

bleaching_data <- bleaching_clean %>%
  filter(!is.na(`% bleached`), `% bleached` != "", !is.na(`Reef Zone`)) %>%
  mutate(
    year = as.numeric(year),
    bleach_cat = case_when(
      `% bleached` == "0%" ~ "0%",
      `% bleached` == "1-10%" ~ "1-10%",
      `% bleached` == "11-30%" ~ "11-30%",
      `% bleached` == "31-50%" ~ "31-50%",
      `% bleached` == "51-75%" ~ "51-75%",
      `% bleached` == "76-100%" ~ "76-100%",
      TRUE ~ NA_character_
    ),
    bleach_score = case_when(
      bleach_cat == "0%" ~ 0,
      bleach_cat == "1-10%" ~ 1,
      bleach_cat == "11-30%" ~ 2,
      bleach_cat == "31-50%" ~ 3,
      bleach_cat == "51-75%" ~ 4,
      bleach_cat == "76-100%" ~ 5,
      TRUE ~ NA_real_
    )
  )

# 4. Build and save Reef Zone severity heatmap
bleach_colors <- c(
  "0" = "#2c7bb6",
  "1" = "#abd9e9",
  "2" = "#ffffbf",
  "3" = "#fdae61",
  "4" = "#d7191c",
  "5" = "#6e0d0d"
)

p <- ggplot(bleaching_data, aes(x = year, y = `Reef Zone`, fill = factor(bleach_score))) +
  geom_tile(color = "white", linewidth = 0.3) +
  scale_fill_manual(
    values = bleach_colors,
    na.value = "#e8e8e8",
    labels = c("0" = "0%", "1" = "1-10%", "2" = "11-30%",
               "3" = "31-50%", "4" = "51-75%", "5" = "76-100%"),
    name = "% Bleached"
  ) +
  scale_x_continuous(
    breaks = 2014:2023,
    labels = as.character(2014:2023),
    expand = c(0, 0)
  ) +
  scale_y_discrete(expand = c(0, 0)) +
  labs(
    title = "Coral Bleaching Severity Heatmap by Reef Zone (2014-2023)",
    subtitle = "Based on FKNMS BleachWatch field observations | Darker colors indicate more severe bleaching",
    x = "Year",
    y = "Reef Zone",
    caption = "Data source: clean_data/all_years.csv"
  ) +
  theme_minimal(base_size = 11) +
  theme(
    plot.title = element_text(size = 15, face = "bold", margin = margin(b = 5)),
    plot.subtitle = element_text(size = 10, color = "gray40", margin = margin(b = 15)),
    axis.title = element_text(size = 11),
    axis.text.x = element_text(angle = 45, hjust = 1, size = 9),
    axis.text.y = element_text(size = 9),
    legend.position = "right",
    legend.title = element_text(size = 10, face = "bold"),
    legend.text = element_text(size = 9),
    panel.grid = element_blank(),
    plot.margin = margin(10, 10, 10, 10)
  )

ggsave("results/figures/reef_zone_bleaching_heatmap.png", p, width = 10, height = 6, dpi = 150)
cat("Step 4 complete: saved results/figures/reef_zone_bleaching_heatmap.png\n")
