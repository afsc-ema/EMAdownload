.onAttach <- function(libname, pkgname) {
  packageStartupMessage(
    "EMAdownload 0.2.0: Column names have been updated with units\n",
    "Use `legacy_names = TRUE` in download/join functions if running legacy scripts."
  )
}
