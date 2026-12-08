#' @title Get EMA fish specimen data
#'
#' @description This function pulls specimen level data from
#' ecosystem survey data (from EMA surveys) from the AKFIN data server.
#'
#'
#' @param force_download Bypass cache and force download
#' @param legacy_names default FALSE, if TRUE returns legacy column names to make downstream code back compatible for EMAdownload v0.1.0
#' @returns a dataframe with all specimen data
#' @export


get_ema_fish <- function(force_download = FALSE, legacy_names = FALSE) {
  #basic function to pull a url has api filter on it
  url <- "https://apex.psmfc.org/akfin/data_marts/ema/fish"
  #  create single and multiple species query with the tsn arg
  #message("Querying fish data, may take a few minutes...")

  data <- .ema_downloader(url = url, name = "fish", force_download, legacy_names)

  # return data
  return(data)

}

