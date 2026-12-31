# scripts/03_multi_observer_grid.R
# Purpose: Filter clean_data/all_years.csv for the 6 highest-frequency observers,
#          export clean_data/big_names_all_years.csv, construct a 55x10 FKNMS spatial
#          grid, run paired 2014 vs. 2023 t-tests, and save plots/tables to results/.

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

# 2. Filter for top 6 repeat observers (1,362 observations)
big_names <- the_csv %>%
  filter(Name %in% c("Karen Neely", "Kayla Nimmo", "Cindy Lewis",
                     "Abigail S Clark", "Peter Horton", "Cory Walter")) %>%
  filter(!is.na(`GIS Latitude`), !is.na(`GIS Longitude`)) %>%
  mutate(
    gis_latitude = as.numeric(`GIS Latitude`),
    gis_longitude = as.numeric(`GIS Longitude`),
    `Bleaching?` = replace(`Bleaching?`, `Bleaching?` == "No", "NO"),
    `Bleaching?` = replace(`Bleaching?`, `Bleaching?` == "Yes", "YES")
  )

write.csv(big_names, "clean_data/big_names_all_years.csv", row.names = FALSE)

# 3. Map categorical % bleached intervals to numerical midpoints
all_people_mids <- big_names %>%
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

all_people_mids$bleach_midpoint <- ifelse(all_people_mids$`Bleaching?` == "NO", 0, all_people_mids$bleach_midpoint)

# 4. Save multi-observer annual severity trend plot to results/figures/
png("results/figures/multi_observer_severity_trend.png", width = 900, height = 600, res = 120)
plot(all_people_mids$year, all_people_mids$bleach_midpoint,
     xlab = "Year",
     ylab = "Bleaching Severity (%)",
     main = "Top 6 Observers: Bleaching Severity (2014-2023)",
     pch = 19,
     col = "turquoise4")
abline(lm(bleach_midpoint ~ year, data = all_people_mids))
dev.off()

# 5. Create 55 x 10 spatial grid across multi-observer study extent
lat_min <- min(all_people_mids$`GIS Latitude`)
lat_max <- max(all_people_mids$`GIS Latitude`)
lng_min <- min(all_people_mids$`GIS Longitude`)
lng_max <- max(all_people_mids$`GIS Longitude`)

n_rows <- 10
n_cols <- 55

lat_breaks <- seq(lat_min, lat_max, length.out = n_rows + 1)
lng_breaks <- seq(lng_min, lng_max, length.out = n_cols + 1)

row_num <- findInterval(all_people_mids$`GIS Latitude`, lat_breaks, rightmost.closed = TRUE)
col_num <- findInterval(all_people_mids$`GIS Longitude`, lng_breaks, rightmost.closed = TRUE)
all_people_mids$cell_id <- paste(col_num, row_num, sep = ",")

rectangles2 <- data.frame(
  lng_min = rep(lng_breaks[-length(lng_breaks)], each = n_rows),
  lng_max = rep(lng_breaks[-1], each = n_rows),
  lat_min = rep(lat_breaks[-length(lat_breaks)], times = n_cols),
  lat_max = rep(lat_breaks[-1], times = n_cols),
  cell_id = paste(rep(1:n_cols, each = n_rows), rep(1:n_rows, times = n_cols), sep = ",")
)

# 6. Build and save interactive Leaflet grid map to results/figures/
multi_grid_map <- leaflet() %>%
  addTiles() %>%
  addRectangles(
    lng1 = rectangles2$lng_min,
    lat1 = rectangles2$lat_min,
    lng2 = rectangles2$lng_max,
    lat2 = rectangles2$lat_max,
    fillColor = "transparent",
    color = "gray",
    weight = 0.8,
    opacity = 0.5,
    popup = ~paste("Cell:", rectangles2$cell_id)
  ) %>%
  setView(lng = -81.5, lat = 24.8, zoom = 9) %>%
  addCircleMarkers(
    data = all_people_mids,
    lng = ~`GIS Longitude`,
    lat = ~`GIS Latitude`,
    radius = 3,
    color = ~ifelse(`Bleaching?` == "YES", "red", "blue"),
    fillOpacity = 0.6,
    weight = 1,
    popup = ~paste0(
      "<strong>Observer:</strong> ", Name, "<br>",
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

saveWidget(multi_grid_map, "results/figures/multi_observer_spatial_grid_map.html", selfcontained = TRUE)

# 7. Aggregate bleaching counts & proportions per cell-year
all_people_mids$is_bleaching <- ifelse(all_people_mids$`Bleaching?` == "YES", 1, 0)
all_people_mids$no_bleaching <- ifelse(all_people_mids$`Bleaching?` == "NO", 1, 0)

cell_year_counts2 <- aggregate(cbind(is_bleaching, no_bleaching) ~ cell_id + year,
                               data = all_people_mids,
                               FUN = sum)
cell_year_counts2$total_points <- cell_year_counts2$is_bleaching + cell_year_counts2$no_bleaching
cell_year_counts2$prop_bleached <- cell_year_counts2$is_bleaching / cell_year_counts2$total_points

write.csv(cell_year_counts2, "results/tables/multi_observer_cell_year_counts.csv", row.names = FALSE)

# 8. Paired t-test comparing 2014 vs. 2023 bleaching severity across shared grid cells
condensed_unique2 <- all_people_mids %>%
  select(year, bleach_midpoint, cell_id) %>%
  group_by(year, cell_id) %>%
  summarise(bleach_midpoint = round(mean(bleach_midpoint, na.rm = TRUE), 2), .groups = "drop")

condensed_wide2 <- condensed_unique2 %>%
  pivot_wider(names_from = year, values_from = bleach_midpoint, names_prefix = "year_")

two_paired_all <- condensed_wide2 %>%
  select(cell_id, year_2014, year_2023) %>%
  filter(!is.na(year_2014), !is.na(year_2023))

paired_ttest_all <- t.test(two_paired_all$year_2014, two_paired_all$year_2023,
                           paired = TRUE,
                           alternative = "two.sided")
print(paired_ttest_all)

summary_stats_all <- two_paired_all %>%
  summarise(
    n_cells = n(),
    mean_2014 = mean(year_2014),
    sd_2014 = sd(year_2014),
    mean_2023 = mean(year_2023),
    sd_2023 = sd(year_2023),
    mean_diff = mean(year_2023 - year_2014),
    sd_diff = sd(year_2023 - year_2014),
    t_stat = paired_ttest_all$statistic,
    p_value = paired_ttest_all$p.value
  )

write.csv(summary_stats_all, "results/tables/multi_observer_paired_ttest_2014_2023.csv", row.names = FALSE)

# 9. Save paired cell trajectory plot to results/figures/
two_paired_long_all <- two_paired_all %>%
  pivot_longer(cols = c(year_2014, year_2023),
               names_to = "year",
               values_to = "bleach_midpoint") %>%
  mutate(year = as.numeric(gsub("year_", "", year)))

p_traj_all <- ggplot(two_paired_long_all, aes(x = year, y = bleach_midpoint, group = cell_id)) +
  geom_line(alpha = 0.5) +
  geom_point() +
  stat_summary(aes(group = 1), fun = mean, geom = "line", color = "red", linewidth = 1.5) +
  stat_summary(aes(group = 1), fun = mean, geom = "point", color = "red", size = 3) +
  labs(title = "Multi-Observer Grid Cells: Bleaching Severity Trajectories (2014 vs. 2023)",
       x = "Year",
       y = "Bleaching Midpoint (%)") +
  theme_minimal()

ggsave("results/figures/multi_observer_paired_trajectories_2014_2023.png", p_traj_all, width = 8, height = 5, dpi = 150)
cat("Step 3 complete: outputs saved to clean_data/ and results/.\n")
