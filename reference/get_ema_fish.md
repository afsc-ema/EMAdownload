# Get EMA fish specimen data

This function pulls specimen level data from ecosystem survey data (from
EMA surveys) from the AKFIN data server.

## Usage

``` r
get_ema_fish(force_download = FALSE, legacy_names = FALSE)
```

## Arguments

- force_download:

  Bypass cache and force download

- legacy_names:

  default FALSE, if TRUE returns legacy column names to make downstream
  code back compatible for EMAdownload v0.1.0

## Value

a dataframe with all specimen data
