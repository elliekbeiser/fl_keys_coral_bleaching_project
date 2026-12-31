# scripts/05_noaa_crw_netcdf.R
# Purpose: Open NOAA Coral Reef Watch (CRW) 5km Bleaching Alert Area NetCDF file
#          from raw_data/, inspect metadata/dimensions, extract the Florida Keys
#          spatial bounding box, and save a summary CSV to results/tables/.

library(ncdf4)

dir.create("results/tables", showWarnings = FALSE, recursive = TRUE)

cat("ncdf4 version:", as.character(packageVersion("ncdf4")), "\n")

# 1. Open NOAA CRW 5km NetCDF file from raw_data/
nc_path <- "raw_data/ct5km_baa5-max-7d_v3.1_20250101.nc"
nc_file <- nc_open(nc_path)

# 2. Inspect variables, dimensions, and global attributes
cat("Variables:\n")
print(names(nc_file$var))

cat("Dimensions:\n")
print(names(nc_file$dim))

global_attrs <- ncatt_get(nc_file, 0)
cat("Title:", global_attrs$title, "\n")

# 3. Extract coordinates and Bleaching Alert Area (BAA) raster
lats <- ncvar_get(nc_file, "lat")
lons <- ncvar_get(nc_file, "lon")
baa_grid <- ncvar_get(nc_file, varid = "bleaching_alert_area")

# 4. Subset to Florida Keys National Marine Sanctuary bounding box
fk_lat_idx <- which(lats >= 24.3 & lats <= 25.7)
fk_lon_idx <- which(lons >= -83.2 & lons <= -80.0)

fk_baa <- baa_grid[fk_lon_idx, fk_lat_idx]

fk_summary <- expand.grid(
  lon = lons[fk_lon_idx],
  lat = lats[fk_lat_idx]
)
fk_summary$bleaching_alert_area <- as.vector(fk_baa)
fk_summary <- fk_summary[!is.na(fk_summary$bleaching_alert_area), ]

write.csv(fk_summary, "results/tables/fknms_crw_baa_subset.csv", row.names = FALSE)

# 5. Always close the NetCDF connection
nc_close(nc_file)
cat("Step 5 complete: extracted", nrow(fk_summary), "FKNMS grid cells to results/tables/fknms_crw_baa_subset.csv\n")
