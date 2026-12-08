# Get EMA catch table

This function pulls ecosystem survey data (from EMA surveys) from the
AKFIN data server It includes parameters to control start and end year,
gear type, and TSN (species code)

## Usage

``` r
get_ema_catch(force_download = FALSE, legacy_names = FALSE)
```

## Arguments

- force_download:

  Bypass cache and force download

- legacy_names:

  default FALSE, if TRUE returns legacy column names to make downstream
  code back compatible for EMAdownload v0.1.0

## Value

a dataframe with all trawl related catch information
