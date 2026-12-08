#' Internal helper to remap legacy names to new ones with units

.ema_legacy_names <- list(
  event = c(
    "gear_depth" = "gear_depth_m",
    "bottom_depth_start" = "bottom_depth_start_m",
    "bottom_depth_end" = "bottom_depth_end_m",
    "avg_horizontal_net_opening" = "avg_horizontal_net_opening_m",
    "avg_vertical_net_opening" = "avg_vertical_net_opening_m",
    "mwo" = "mwo_m"
  ),
  catch = c(
    "total_catch_weight" = "total_catch_weight_g",
    "sub_sample_weight" = "subsample_weight_g",
    "sub_sample_number" = "subsample_number"
  ),
  fish = c(
    "length" = "length_mm",
    "weight" = "weight_g",
    "gonad_weight" = "gonad_weight_g"
  ),
  event_parameters = c(
    "haversine_distance" = "haversine_distance_km"
  ),
  join_event_catch = c(
    "total_catch_weight" = "total_catch_weight_g"
  ),
  join_event_fish = c(
    "length" = "length_mm",
    "weight" = "weight_g",
    "gonad_weight" = "gonad_weight_g"
  )
)

#' Internal helper to download and cache EMA data
#' @param url The AKFIN API endpoint URL
#' @param name A short string used to name the cache files (e.g., "event", "catch")
#' @param force_download Bypass cache and force download
#' @param legacy_names default FALSE, if TRUE returns legacy column names to make downstream code back compatible for EMAdownload v0.1.0
#' @return a dataframe when used within a get function
#' @keywords internal
#' @noRd

.ema_downloader <- function(url, name, force_download = FALSE, legacy_names = FALSE) {
    # Create file.paths for cached data/directories
    cache_dir  <- tools::R_user_dir("EMAdownload", which = "cache")
    cache_file <- file.path(cache_dir, paste0(name, "_cache.rds"))
    etag_file  <- file.path(cache_dir, paste0(name, "_etag.txt"))

    if (!dir.exists(cache_dir)) dir.create(cache_dir, recursive = TRUE)

    # Get the already cached server etag if its there
    # if its not there, then this returns null
    message("Checking AKFIN for updates to ", name, "...")
    # Wrap in tryCatch in case the user is offline
    # "peaks" at data on server for etag
    server_etag <- tryCatch({
      resp <- httr::HEAD(url, httr::timeout(10))
      httr::headers(resp)$etag
    }, error = function(e) return(NULL))

    #Determine if update is needed: cases where needed true force download,
    has_cache <- file.exists(cache_file)
    # if there's no cached file or if the server etag is null
    # the || means or until a condition is met
    needs_update <- force_download || !has_cache

    # tests if needs update is TRUE AND there's an etag file
    # double && makes sure that only one vector is returned rather than a vector of any length
    if (!needs_update && !is.null(server_etag) && file.exists(etag_file)) {
      local_etag <- readLines(etag_file, warn = FALSE)
      # checks to see if etag in server matches whats in local server
      if (server_etag != local_etag) {
        message("New ", name, " data detected. Updating...")
        needs_update <- TRUE
      }
    }

    # Based on this, download new data or pull from cache
    if (needs_update) {
      message("Downloading ", name, " data...")
      # takes the url, which is input from the species get_ema_event etc fxn
      response <- tryCatch({
        httr::GET(url)
        }, error = function(e) NULL)

      # if the response is a 200 means that the execution is success, go ahead and download
      # note: according to ?http_status codes can also be in 100s and 200s and be successful
      if (!is.null(response) && httr::status_code(response) == 200) {
        # get raw data from akfin (will have updated names)
        data <- jsonlite::fromJSON(httr::content(response, "text", encoding = "UTF-8"))

        # cache the data with correct names
        # save the data in the form of RDS in the cache file, cache directory
        saveRDS(data, cache_file)

        # if the server etag is not null then write out the server etag to the
        # etag file and update the cached etag
        if (!is.null(server_etag)) writeLines(as.character(server_etag), etag_file)


      } else {
        # Fallback: if download fails but we have a cache, use the cache
        if (has_cache) {
          warning("Download failed. Using existing cache.")
          data <- readRDS(cache_file)
        } else {
          stop("Download failed and no local cache exists.")
        }
      }
      # if data isn't new, force_download isn't true, or download doesn't work
    } else {
      message("Using cached ", name, " data.")
      data <- readRDS(cache_file)

    }

    # temp hold - if we need to standardize format can use this code
    # would be instead of doing it in each individual table pull
    data <- data |>
      dplyr::bind_rows() |>
      dplyr::rename_with(tolower)

      # adjust the returning dataframe to the legacy names if legacy_names = TRUE
      if(isTRUE(legacy_names)) {
        # remap the names, based on which table is included 'name'
        name_map <- .ema_legacy_names[[name]]
        # if the name map isn't empty then rename
        if(!is.null(name_map)) {
          data <- dplyr::rename(data, dplyr::any_of(name_map))
        } # if empty can't rename
      }

    # returns data
    return(data)
}



#' Clear Local EMA Data Cache
#'
#' @description Deletes the local .rds files and ETag logs stored in the
#' user's AppData/Cache folder.
#'
#' @param name Optional string. If provided (e.g., "event"), only deletes
#' that specific cache. If NULL (default), wipes the entire EMAdownload cache folder.
#' @export
clear_ema_cache <- function(name = NULL) {
  cache_dir <- tools::R_user_dir("EMAdownload", which = "cache")

  if (!dir.exists(cache_dir)) {
    message("No cache directory found. Nothing to clear.")
    return(invisible(NULL))
  }

  if (is.null(name)) {
    # Delete the whole folder
    unlink(cache_dir, recursive = TRUE)
    message("Full EMAdownload cache cleared.")
  } else {
    # Delete specific files
    cache_file <- file.path(cache_dir, paste0(name, "_cache.rds"))
    etag_file  <- file.path(cache_dir, paste0(name, "_etag.txt"))

    files_to_remove <- c(cache_file, etag_file)
    removed <- file.remove(files_to_remove[file.exists(files_to_remove)])

    if (any(removed)) {
      message("Cleared cache for: ", name)
    } else {
      message("No cache files found for: ", name)
    }
  }
}
