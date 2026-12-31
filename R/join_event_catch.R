#' @title Get EMA catch and event data
#'
#' @description This function queries and joins event and catch data hosted on AKFIN collected from Ecosystem Monitoring and Assessment (EMA) surveys.
#' It includes parameters to control start and end year, gear type, survey region, trawl method, tsn (taxonomic serial number),
#' lhs code (life history stage), and whether or not to calculate catch0 (true/false)
#'
#' @param start_year Optional filter for start year, valid range 2003 to present, defaults to 2003
#' @param end_year Optional filter for end year, valid range 2002 to present, defaults to 3000
#' @param survey_region Optional filter for survey region.  Defaults to all regions. Options are "SEBS", "NBS", "Chukchi", and "GOA"  Can take vector of multiple regions.
#' This filter is based on classification of large marine ecosystem and latitude with the separation between the Northern and Southern Bering Sea at 59.9 N
#' The seperation between NBS and Chukchi is at 65.5. Stations are sorted into region rather than survey objective (i.e. the survey
#' may be a survey to go to the "Chukchi", but if some stations occurred in the Northern Bering Sea those stations get classified as NBS stations).
#' @param tsn Filter for species taxonomic serial number (from ITIS.gov), defaults to all species in database. Can take vectors of species tsns.
#' This parameter is optional if catch0=FALSE, but is required if catch0=TRUE.  Use get_ema_taxonomy function to see full list of TSNs.
#' @param lhs Optional filter for species life history stage.  For salmon species, options are IM or J. For all other species, see values in EMA-lookup-table.
#' @param gear Optional filter for gear type, options are CAN, MAR, NETS156, Nor64, defaults to CAN & Nor64 (which are all surface trawls).
#' Can take vector of multiple gear types
#' @param catch0 Optional argument that indicates whether data should include 0-catches (i.e. stations that were fished where no species/lhs combinations were caught).
#' Defaults to false if no argument entered. However, when catch0 == FALSE it will give you any events where NOTHING was caught in the net
#' @param trawl_method Optional filter for trawl or tow method (i.e. surface, midwater, oblique, live box (surface trawl with a live box), fishing power comparison, or diel tows)
#' See look up table for full explanation of category. Default to "S" or surface tow.
#' @param force_download forces a redownload of data directly from AKFINs API rather than using a cached version of the data. This argument will force a re-download of all data not just event or catch
#' @param legacy_names default FALSE, if TRUE returns legacy column names to make downstream code back compatible for EMAdownload v0.1.0
#'
#' @returns Returns a data frame of event information with catch data
#' @export
#' @examples
#' \dontrun{df <- join_event_catch(start_year=2003,end_year=2024,
#' survey_region=c("SEBS","NBS"),tsn=c(161980,934083),lhs=c("J","A0"),catch0=TRUE)
#' }

join_event_catch <- function(start_year=2003, end_year=3000, survey_region=NA, tsn=NA,lhs=NA,
                             gear= c("CAN","Nor264"), trawl_method="S", catch0=FALSE, force_download = FALSE,
                             legacy_names = FALSE) {

  # other inputs needed for testing
  # gear <- c("CAN", "NETS156", "Nor264"); trawl_method <- NA; start_year <- 2003;
  # end_year <- 3000; tsn <- NA; lhs <- NA; catch0 = FALSE; trawl_method <- "S"; survey_region <- NA
  # tsn <- 161975; catch0 <- TRUE; legacy_names = FALSE; force_download = FALSE
  # devtools::load_all()
  # library(tidyverse)

  #### Taxonomy table download & check ####
  taxa <- get_ema_taxonomy(force_download, legacy_names = FALSE) |>
    dplyr::rename(taxa_notes = notes)
  # option tsn filter - only allows tsns present in taxa table
  if(is.na(tsn)){
    # do nothing if the tsn is NA
  }else {
    if(all(tsn %in% unique(taxa$species_tsn))){
      tsn_vec <- c(tsn)
    } else {
      stop("Invalid tsn number")
    }
  }

  #### Event table download & checks ####
  evnt <- get_ema_event(force_download, legacy_names = FALSE) |>
    ## Filter out aborted and unsatisfactory tows.
    dplyr::filter (!gear_performance %in% c("A","U")) |>
    dplyr::rename(event_notes = notes)
  ## Checks ##
  # option trawl method/tow type
  if(all(trawl_method %in% unique(evnt$tow_type))) {
    trawl_vec <- c(trawl_method)
  } else {
    stop("Trawl method must be O, V, S, M, L, D, FP, B. See EMA look up tables for tow type descriptions")
  }
  # error message if start year not within range
  if(start_year < 2002 | start_year > max(evnt$sample_year)) {
    stop("Start year not within acceptable range, try 2002 - present")
  }
  # error message if end year not within range
  if(end_year < 2002) {
    stop("End year not within acceptable range, try 2002 - present")
  }
  # Optional survey region filter - defaults to survey_region = NA
  # this is a way of dealing with the "NA" in region column that get generated when we created region in the ema_event pull
  # these four lines can be removed if the lat/lon information gets fixed at those four stations
  if(all(survey_region %in% unique(stats::na.omit(evnt$region)))){
    survey_vec <- c(survey_region)
  } else {
    if(is.na(survey_region)){
      survey_vec <- c(unique(evnt$region))
    } else {
      stop("Survey region must be one or more of: NBS, SEBS, GOA, or Chukchi")
    }
  }
  # if(any(survey_region %in% unique(stats::na.omit(event$region)))){
  #   survey_region <- c(survey_region)
  # } else {
  #   survey_region <- c(unique(event$region)) |> stats::na.omit()
  # }

  #### Catch table download & checks ####
  cth <- get_ema_catch(force_download, legacy_names = FALSE) |>
    dplyr::rename(catch_notes = notes)
  # gear filter - only allow gears present in cth table
  if(all(gear %in% unique(cth$gear))){
    gear_vec <- c(gear)
  } else {
    stop("Gear type must be CAN, MAR, NETS156, Nor264")
  }
  # ie not necessarily in the fish table (for a given gear/tow type) but it is in the taxa table
  if(all(tsn %in% unique(taxa$species_tsn))){
    tsn_vec <- c(tsn)
  } else {
    if(is.na(tsn)) {
      tsn_vec <- c(unique(cth$species_tsn))
    } else {
      stop("Invalid tsn number")
    }
  }

  #### Event parameters download ####
  event_parameters <- get_ema_event_parameters(force_download, legacy_names = FALSE)


  #### Setting up joining functions ####
  # optional tsn filter
  if(all(is.na(tsn))) {
    cth2 <- cth |>
      dplyr::left_join(taxa, by="species_tsn")
  } else {
    cth2 <- cth |>
      # inner join with the species tsn from the fxn argument
      dplyr::inner_join(taxa |> dplyr::filter(species_tsn %in% tsn), by="species_tsn") |>
      # LHS filter code next to TSN filter code
      dplyr::filter(dplyr::case_when(any(is.na(lhs)) ~ lhs_code %in% unique(cth$lhs_code),
                                     any(!is.na(lhs)) ~ lhs_code %in% lhs))
  }

  #### Catch 0 ifelse ####
  # set up the catch0 ifelse statement
  if(catch0 == FALSE){
  # join into one data frame
    data <- evnt |>
      dplyr::filter(sample_year >= start_year
             & sample_year <= end_year
             & gear %in% gear_vec
             & tow_type %in% trawl_vec
             & region %in% survey_vec) |>
      # selecting for all columns instead of against akfin load date
      dplyr::select(c(station_id, event_code, gear, gear_description, large_marine_ecosystem, sample_year,
                      cruise_id, vessel_code, station_number, tow_type, gear_performance, haul_date,
                      eq_time, haulback_time, eq_latitude, eq_longitude, haulback_latitude, haulback_longitude, horizontal_spread_estimate,
                      vertical_spread_estimate, avg_horizontal_net_opening_m, avg_vertical_net_opening_m,
                      mwo_m, bottom_depth_start_m, gear_in_time, gear_in_latitude, gear_in_longitude, event_notes,
                      gear_depth_m, gear_out_time, gear_out_latitude, gear_out_longitude, bottom_depth_end_m,
                      region)) |>
    # dplyr::select(-akfin_load_date) |>
    # note keeping this a left_join event to catch means that there are about ~11 water hauls (or satisfactory hauls)
    # that legit got ZERO things in the net.
      dplyr::left_join(cth2, by=c("station_id"="station_id", "event_code"="event_code", "gear"="gear")) |>
      dplyr::left_join(event_parameters, by=c("station_id"="station_id", "event_code"="event_code", "gear"="gear")) |>
      dplyr::mutate(haulback_time = lubridate::ymd_hms(haulback_time),
                  eq_time = lubridate::ymd_hms(eq_time),
                  gear_in_time = lubridate::ymd_hms(gear_in_time),
                  gear_out_time = lubridate::ymd_hms(gear_out_time),
                  tow_duration = ifelse(tow_type %in% c("S", "M", "L"),
                                        difftime(haulback_time, eq_time, units = "mins"),
                                        ifelse(tow_type %in% c("O"),
                                               difftime(gear_out_time, gear_in_time, units = "mins"), NA))) |>
      dplyr::select(c(sample_year, cruise_id, event_code, station_id, master_station_name, gear, gear_performance, tow_type, nbs_strata, oceanographic_domain,
                  large_marine_ecosystem, region, bsierp_region, haul_date, eq_time, eq_latitude, eq_longitude, gear_in_time, gear_in_latitude, gear_in_longitude,
                  gear_out_time, gear_out_latitude, gear_out_longitude, haulback_time, haulback_latitude, haulback_longitude,
                  effort, effort_units, tow_duration,
                  species_tsn, common_name, scientific_name, lhs_code, total_catch_number, total_catch_weight_g, event_notes, catch_notes))

  print(paste("Last AKFIN catch table upload date", unique(cth$akfin_load_date)))

  # Begin catch 0 calculation
  } else { # stops the function if there are no tsn included
    if(any(is.na(tsn))) {
      stop("catch0 cannot be TRUE when tsn=NA. This will produce a data frame of over 8 million rows")
    }
    #same event code as above to get sampling events
    event2 <- evnt |>
      dplyr::filter(sample_year >= start_year
                    & sample_year <= end_year
                    & gear %in% gear_vec
                    & tow_type %in% trawl_vec
                    & region %in% survey_vec) |>
      dplyr::mutate(haulback_time = lubridate::ymd_hms(haulback_time),
                    eq_time = lubridate::ymd_hms(eq_time),
                    gear_in_time = lubridate::ymd_hms(gear_in_time),
                    gear_out_time = lubridate::ymd_hms(gear_out_time),
                    tow_duration = ifelse(tow_type %in% c("S", "M", "L"),
                      difftime(haulback_time, eq_time, units = "mins"),
                      ifelse(tow_type %in% c("O"),
                             difftime(gear_out_time, gear_in_time, units = "mins"), NA))) %>%
      # selecting for all columns instead of against akfin load date
      dplyr::select(c(station_id, event_code, gear, gear_description, large_marine_ecosystem, sample_year,
                      cruise_id, vessel_code, station_number, tow_type, gear_performance, haul_date,
                      eq_time, haulback_time, eq_latitude, eq_longitude, haulback_latitude, haulback_longitude, horizontal_spread_estimate,
                      vertical_spread_estimate, avg_horizontal_net_opening_m, avg_vertical_net_opening_m, tow_duration,
                      mwo_m, bottom_depth_start_m, gear_in_time, gear_in_latitude, gear_in_longitude, event_notes,
                      gear_depth_m, gear_out_time, gear_out_latitude, gear_out_longitude, bottom_depth_end_m,
                      region))
      #dplyr::select(-akfin_load_date)


    # Creates a unique list of species_tsn's plus LHS_Codes
    cth_unique <- unique(cth2[c("species_tsn", "common_name", "scientific_name", "lhs_code")])

    # Builds a grid of all stations and species/lhs combinations (including nonsensicle ones)
    zero_grid <- tidyr::expand_grid(subset(event2, select=c("station_id","event_code","gear")), cth_unique)

    # Take the zero grid of tsn and lhs and join in event information (filtered above)
    zero_event_join <- dplyr::left_join(zero_grid, subset(event2, select = c("station_id", "event_code", "gear",
                                                                         "cruise_id","sample_year", "large_marine_ecosystem",
                                                                         "tow_type","gear_performance","region", "haul_date",
                                                                         "eq_time", "eq_latitude","eq_longitude", "gear_in_time",
                                                                         "gear_in_latitude", "gear_in_longitude",
                                                                         "gear_out_time", "gear_out_latitude", "gear_out_longitude",
                                                                         "haulback_time", "haulback_latitude", "haulback_longitude",
                                                                         "tow_duration", "event_notes")),
                                        by=c("station_id", "event_code", "gear"))
    # Add event parameter fields to the zero catch-events
    zero_event_param_join <- dplyr::left_join(zero_event_join ,subset(event_parameters,
                                                                      select=c("station_id","event_code","gear",
                                                                               "master_station_name","nbs_strata","bsierp_region",
                                                                               "oceanographic_domain","effort","effort_units")),
                                              by=c("station_id","event_code","gear"))
    # Where the magic catch zero calculation happens
    # Notice the left_join here with events and catch
    data <- dplyr::left_join(zero_event_param_join,cth2,by=c("station_id","event_code","gear",
                                                               "species_tsn","common_name","scientific_name",
                                                               "lhs_code"))|>
      dplyr::mutate(total_catch_number = ifelse(is.na(total_catch_number),0,total_catch_number),
                    total_catch_weight_g = ifelse(is.na(total_catch_weight_g),0,total_catch_weight_g),
                    cpue_num= total_catch_number/effort,
                    cpue_weight = total_catch_weight_g/effort) |>
    # make the output data frame match the non catch 0 dataframe
      dplyr::select(sample_year, cruise_id, event_code, station_id, master_station_name, gear, gear_performance, tow_type, nbs_strata, oceanographic_domain,
                    large_marine_ecosystem, region, bsierp_region, haul_date, eq_time, eq_latitude, eq_longitude, gear_in_time, gear_in_latitude, gear_in_longitude,
                    gear_out_time, gear_out_latitude, gear_out_longitude, haulback_time, haulback_latitude, haulback_longitude,
                    effort, effort_units, tow_duration,
                    species_tsn, common_name, scientific_name, lhs_code, total_catch_number, total_catch_weight_g, event_notes, catch_notes)

    print(paste("Last AKFIN catch table upload date", unique(cth$akfin_load_date)))
  }

  #### Legacy names change ####
  # change column names if legacy names == TRUE
  if(isTRUE(legacy_names)) {
    name_map <- .ema_legacy_names$join_event_catch
    if(!is.null(name_map)) {
      data <- dplyr::rename(data, dplyr::any_of(name_map))
    }
  }
  message("Legacy column names depreciated in v.0.2.0. Code breaking column name updates to include units have been made.
          To revert to legacy names, use argument legacy_names = TRUE")


  return(data)
}


