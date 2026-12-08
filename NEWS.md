# EMAdownload 0.2.0

## Code breaking changes
* Column names have been updated to include units to be explicit about units in each column 
* To temporarily retain previous column names in `get_ema_*()` or `join_*()` functions use the
argument `legacy_names = TRUE`
  * **Event table**
  
    `gear_depth` = `gear_depth_m`,
    
    `bottom_depth_start` = `bottom_depth_start_m`,
    
    `bottom_depth_end` = `bottom_depth_end_m`,
    
    `avg_horizontal_net_opening` = `avg_horizontal_net_opening_m`,
    
    `avg_vertical_net_opening` = `avg_vertical_net_opening_m`,
    
    `mwo` = `mwo_m`
    
  * **Catch table**
  
    `total_catch_weight` = `total_catch_weight_g`,
    
    `sub_sample_weight` = `subsample_weight_g`,
    
    `sub_sample_number` = `subsample_number`
    
  * **Fish table**
  
    `length` = `length_mm`,
    
    `weight` = `weight_g`,
    
    `gonad_weight` = `gonad_weight_g`
    
  * **Event Parameters table**
  
    `haversine_distance` = `haversine_distance_km`
    
  * **join_event_catch table**
  
    `total_catch_weight` = `total_catch_weight_g`
    
  * **join_event_fish table**
  
    `length` = `length_mm`,
    
    `weight` = `weight_g`,
    
    `gonad_weight` = `gonad_weight_g`


## Minor changes
* added missing haul_date column for catch table outputs
* replaced upside ?? in species names in ema taxonomy table
* updated internal look-up tables to includes new species caught in 2026 trawls (1 species: Pacific Ocean Perch)
* addressed issue #20 - reordered basic checks to reduce querying delay when arguments are incorrect for
`join_*()` functions
* updated vignettes to use new column names
