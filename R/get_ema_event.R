#' @title Get ema event table
#'
#' @description This function pulls ecosystem survey data (from EMA surveys) from the AKFIN data server
#'
#' @param force_download Bypass cache and force download
#' @param legacy_names default FALSE, if TRUE returns legacy column names to make downstream code back compatible for EMAdownload v0.1.0
#' @returns dataframe with event infomration for most gear types from surveys
#' @export


get_ema_event <- function(force_download = FALSE, legacy_names = FALSE) {
  url <- "https://apex.psmfc.org/akfin/data_marts/ema/event?"
  #basic function to pull a url

  # use internal helper function 'ema_downloader' to pull url
  data.tmp <-.ema_downloader(url = url, name = "event", force_download, legacy_names)

  # clean up the datafile and add in the region and correct formatting
  data <- data.tmp |>
    dplyr::mutate(
      #gear = ifelse(gear == "NOR64", "Nor64", gear), # fix gear typo in db
      ###This code adds a "region" field.  Note that this region only effectively works for trawls since CTD/CAT stations store lat in a different field.
      # There's one NETS trawl from 2016 but it's aborted so I don't care about it.
      #large_marine_ecosystem = ifelse(large_marine_ecosystem == "Chuckchi", "Chukchi", large_marine_ecosystem),
      region = dplyr::case_when(eq_latitude <= 59.9 & !(large_marine_ecosystem == "GOA") ~ "SEBS",
                                eq_latitude > 59.9 & eq_latitude <= 65.5 & !(large_marine_ecosystem == "GOA") ~ "NBS",
                                eq_latitude > 65.5 ~ "Chukchi",
                                large_marine_ecosystem=="GOA" ~ "GOA")) |>
    dplyr::mutate(region = ifelse(is.na(region),
                                  dplyr::case_when(gear_in_latitude <= 59.9 & !(large_marine_ecosystem == "GOA") ~ "SEBS",
                                                   gear_in_latitude > 59.9 & gear_in_latitude <= 65.5 & !(large_marine_ecosystem == "GOA") ~ "NBS",
                                                   gear_in_latitude > 65.5 ~ "Chukchi",
                                                   large_marine_ecosystem == "GOA" ~ "GOA"), region)) |>
    dplyr::mutate(haul_date = as.Date(haul_date))


  # as of 5-5-25 there are four CTD/CAT/Bongo events that have no associated lat/lon that are just going to have to stay for now
  return(data)

}
