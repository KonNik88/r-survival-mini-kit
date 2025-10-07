# Auto-activate renv if available (optional safeguard)
if (requireNamespace("renv", quietly = TRUE)) {
  tryCatch(renv::activate(), error = function(e) NULL)
}
