# scripts/02_cory_observer_eda.R
# Purpose: Filter clean_data/all_years.csv for longitudinal single-observer records
#          (Cory Walter), export clean_data/cory_all_years.csv, map observations onto
#          a 55x10 spatial grid, run paired 2014 vs. 2023 t-tests, and save plots/tables
#          to results/.

library(dplyr)
library(tidyr)
library(ggplot2)
library(leaflet)
library(htmlwidgets)

# Ensure output directories exist
dir.create("clean_data", showWarnings = FALSE, recursive = TRUE)
dir.create("results/figures", showWarnings = FALSE, recursive = TRUE)
dir.create("results/tables", showWarnings = FALSE, recursive = TRUE)

# 1. Load combined dataset from clean_data/
the_csv <- read.csv("clean_data/all_years.csv",
                    stringsAsFactors = FALSE,
                    check.names = FALSE)

the_csv$Name <- trimws(the_csv$Name)

# 2. Filter for Cory Walter (608 longitudinal observations) and clean coordinates/labels
cory <- the_csv %>%
  filter(Name == "Cory Walter") %>%
  filter(!is.na(`GIS Latitude`), !is.na(`GIS Longitude`)) %>%
  mutate(
    gis_latitude = as.numeric(`GIS Latitude`),
    gis_longitude = as.numeric(`GIS Longitude`),
    City = trimws(City),
    Location = trimws(Location),
    `Bleaching?` = replace(`Bleaching?`, `Bleaching?` == "No", "NO"),
    `Bleaching?` = replace(`Bleaching?`, `Bleaching?` == "Yes", "YES")
  )

# Save single-observer dataset to clean_data/
write.csv(cory, "clean_data/cory_all_years.csv", row.names = FALSE)

# 3. Map categorical % bleached intervals to numerical midpoints
cory_mids <- cory %>%
  mutate(bleach_midpoint = case_when(
    `% bleached` == "0%" ~ 0,
    `% bleached` == "1-10%" ~ 5.5,
    `% bleached` == "11-30%" ~ 20.5,
    `% bleached` == "31-50%" ~ 40.5,
    `% bleached` == "51-75%" ~ 63,
    `% bleached` == "76-100%" ~ 88,
    `% bleached` == "no data" ~ NA_real_,
    TRUE ~ NA_real_
  ))

cory_mids$bleach_midpoint <- ifelse(cory_mids$`Bleaching?` == "NO", 0, cory_mids$bleach_midpoint)

# 4. Save annual severity trend plot to results/figures/
png("results/figures/cory_bleaching_severity_trend.png", width = 900, height = 600, res = 120)
plot(cory_mids$year, cory_mids$bleach_midpoint,
     xlab = "Year",
     ylab = "Bleaching Severity (%)",
     main = "Cory Walter Observations: Bleaching Severity (2014-2023)",
     pch = 19,
     col = "turquoise4")
abline(lm(bleach_midpoint ~ year, data = cory_mids))
dev.off()

# 5. Create 55 x 10 spatial grid across FKNMS study extent
lat_min <- min(cory_mids$`GIS Latitude`)
lat_max <- max(cory_mids$`GIS Latitude`)
lng_min <- min(cory_mids$`GIS Longitude`)
lng_max <- max(cory_mids$`GIS Longitude`)

n_rows <- 10
n_cols <- 55

lat_breaks <- seq(lat_min, lat_max, length.out = n_rows + 1)
lng_breaks <- seq(lng_min, lng_max, length.out = n_cols + 1)

row_num <- findInterval(cory_mids$`GIS Latitude`, lat_breaks, rightmost.closed = TRUE)
col_num <- findInterval(cory_mids$`GIS Longitude`, lng_breaks, rightmost.closed = TRUE)
cory_mids$cell_id <- paste(col_num, row_num, sep = ",")

rectangles <- data.frame(
  lng_min = rep(lng_breaks[-length(lng_breaks)], each = n_rows),
  lng_max = rep(lng_breaks[-1], each = n_rows),
  lat_min = rep(lat_breaks[-length(lat_breaks)], times = n_cols),
  lat_max = rep(lat_breaks[-1], times = n_cols),
  cell_id = paste(rep(1:n_cols, each = n_rows), rep(1:n_rows, times = n_cols), sep = ",")
)

# 6. Build and save interactive Leaflet grid map to results/figures/
cory_grid_map <- leaflet() %>%
  addTiles() %>%
  addRectangles(
    lng1 = rectangles$lng_min,
    lat1 = rectangles$lat_min,
    lng2 = rectangles$lng_max,
    lat2 = rectangles$lat_max,
    fillColor = "transparent",
    color = "gray",
    weight = 0.8,
    opacity = 0.5,
    popup = ~paste("Cell:", rectangles$cell_id)
  ) %>%
  setView(lng = -81.5, lat = 24.8, zoom = 9) %>%
  addCircleMarkers(
    data = cory_mids,
    lng = ~`GIS Longitude`,
    lat = ~`GIS Latitude`,
    radius = 3,
    color = ~ifelse(`Bleaching?` == "YES", "red", "blue"),
    fillOpacity = 0.6,
    weight = 1,
    popup = ~paste0(
      "<strong>Cell:</strong> ", cell_id, "<br>",
      "<strong>Date:</strong> ", Date, "<br>",
      "<strong>Location:</strong> ", Location, "<br>",
      "<strong>Bleaching:</strong> ", `Bleaching?`, "<br>",
      "<strong>Severity:</strong> ", Severity, "<br>",
      "<strong>% Bleached:</strong> ", `% bleached`
    )
  ) %>%
  addLegend(
    colors = c("red", "blue"),
    labels = c("Bleaching Observed", "No Bleaching"),
    position = "bottomright",
    title = "Bleaching Status"
  )

saveWidget(cory_grid_map, "results/figures/cory_spatial_grid_map.html", selfcontained = TRUE)

# 7. Aggregate bleaching counts & proportions per cell-year
cory_mids$is_bleaching <- ifelse(cory_mids$`Bleaching?` == "YES", 1, 0)
cory_mids$no_bleaching <- ifelse(cory_mids$`Bleaching?` == "NO", 1, 0)

cell_year_counts <- aggregate(cbind(is_bleaching, no_bleaching) ~ cell_id + year,
                              data = cory_mids,
                              FUN = sum)
cell_year_counts$total_points <- cell_year_counts$is_bleaching + cell_year_counts$no_bleaching
cell_year_counts$prop_bleached <- cell_year_counts$is_bleaching / cell_year_counts$total_points

write.csv(cell_year_counts, "results/tables/cory_cell_year_counts.csv", row.names = FALSE)

# 8. Paired t-test comparing 2014 vs. 2023 bleaching severity across shared grid cells
condensed_unique <- cory_mids %>%
  select(year, bleach_midpoint, cell_id) %>%
  group_by(year, cell_id) %>%
  summarise(bleach_midpoint = round(mean(bleach_midpoint, na.rm = TRUE), 2), .groups = "drop")

condensed_wide <- condensed_unique %>%
  pivot_wider(names_from = year, values_from = bleach_midpoint, names_prefix = "year_")

two_paired <- condensed_wide %>%
  select(cell_id, year_2014, year_2023) %>%
  filter(!is.na(year_2014), !is.na(year_2023))

paired_ttest <- t.test(two_paired$year_2014, two_paired$year_2023,
                       paired = TRUE,
                       alternative = "two.sided")
print(paired_ttest)

summary_stats <- two_paired %>%
  summarise(
    n_cells = n(),
    mean_2014 = mean(year_2014),
    sd_2014 = sd(year_2014),
    mean_2023 = mean(year_2023),
    sd_2023 = sd(year_2023),
    mean_diff = mean(year_2023 - year_2014),
    sd_diff = sd(year_2023 - year_2014),
    t_stat = paired_ttest$statistic,
    p_value = paired_ttest$p.value
  )

write.csv(summary_stats, "results/tables/cory_paired_ttest_2014_2023.csv", row.names = FALSE)

# 9. Save paired cell trajectory plot to results/figures/
two_paired_long <- two_paired %>%
  pivot_longer(cols = c(year_2014, year_2023),
               names_to = "year",
               values_to = "bleach_midpoint") %>%
  mutate(year = as.numeric(gsub("year_", "", year)))

p_traj <- ggplot(two_paired_long, aes(x = year, y = bleach_midpoint, group = cell_id)) +
  geom_line(alpha = 0.5) +
  geom_point() +
  stat_summary(aes(group = 1), fun = mean, geom = "line", color = "red", linewidth = 1.5) +
  stat_summary(aes(group = 1), fun = mean, geom = "point", color = "red", size = 3) +
  labs(title = "Cory Walter Grid Cells: Bleaching Severity Trajectories (2014 vs. 2023)",
       x = "Year",
       y = "Bleaching Midpoint (%)") +
  theme_minimal()

ggsave("results/figures/cory_paired_trajectories_2014_2023.png", p_traj, width = 8, height = 5, dpi = 150)
cat("Step 2 complete: outputs saved to clean_data/ and results/.\n")
