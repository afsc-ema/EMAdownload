#' @title Get ema taxa
#'
#' @description This function pulls ecosystem survey data (from EMA surveys) from the AKFIN data server
#' @param force_download Bypass cache and force download
#' @param legacy_names default FALSE, if TRUE returns legacy column names to make downstream code back compatible for EMAdownload v0.1.0
#'
#' @returns returns look up table of species taxonomy
#' @export
#' @importFrom tidyselect where

get_ema_taxonomy <- function(force_download = FALSE, legacy_names = FALSE) {
  url <- "https://apex.psmfc.org/akfin/data_marts/ema/lut_trawl_species_tsn?"

  data.tmp <- .ema_downloader(url = url, name = "taxonomy", force_download, legacy_names)

  #dat <- jsonlite::fromJSON(data.tmp, flatten = TRUE)

  # Replace U+00BF with regular spaces in character columns
  data <- as.data.frame(data.tmp) |>
    dplyr::mutate(
      dplyr::across(
        where(~ is.character(.x) | is.factor(.x)), # Targets both types
        ~ stringr::str_replace_all(as.character(.x), "\u00BF", " ")
      )
    )


  return(data)
}

