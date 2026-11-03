#' @title Get ema event table
#'
#' @description This function pulls ecosystem survey data (from EMA surveys) from the AKFIN data server
#'
#' @param force_download Bypass cache and force download
#' @param legacy_names default FALSE, if TRUE returns legacy column names to make downstream code back compatible for EMAdownload v0.1.0
#' @returns a dataframe with all calculated event parameters
#'
#' @export


get_ema_event_parameters <- function(force_download = FALSE, legacy_names = FALSE) {
  url <- "https://apex.psmfc.org/akfin/data_marts/ema/event_parameters?"


  # use internal function to download and cache data
  data <- .ema_downloader(url = url, name = "event_parameters", force_download, legacy_names)

  # return data
  return(data)

}

