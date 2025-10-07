# R/prep.R
load_data <- function(dataset = c("lung","ovarian")) {
  dataset <- match.arg(dataset)
  if (!requireNamespace("survival", quietly = TRUE)) {
    stop("Please install 'survival' package.")
  }
  if (dataset == "lung") {
    df <- survival::lung
    df <- df[stats::complete.cases(df), ]
    df$status <- as.integer(df$status == 2)  # 1=event, 0=censored
    df$time   <- df$time                     # days
  } else {
    df <- survival::ovarian
    df <- df[stats::complete.cases(df), ]
    df$status <- as.integer(df$fustat == 1)
    df$time   <- df$futime
  }
  df
}
