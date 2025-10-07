# R/eval.R — устойчивые функции без survminer

# ---- 1) Разбиение на квантильные страты риска ----
# Устойчиво к одинаковым значениям (ties) — используем dplyr::ntile
risk_strata <- function(lp, k = 4, labels = c("low","mid1","mid2","high")) {
  if (!requireNamespace("dplyr", quietly = TRUE)) {
    stop("Please install 'dplyr'.")
  }
  k <- as.integer(k)
  if (length(labels) < k) {
    labels <- as.character(seq_len(k))
  }
  q <- dplyr::ntile(lp, k)
  factor(q, levels = seq_len(k), labels = labels[seq_len(k)])
}

# ---- 2) KM-графики по стратификации риска (без survminer) ----
# Строит лестничные кривые с опциональным CI и p-value (log-rank).
km_by_strata <- function(df, strata, conf.int = FALSE, show.p = TRUE) {
  pkgs <- c("survival", "broom", "ggplot2", "dplyr")
  missing <- pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
  if (length(missing)) stop("Please install packages: ", paste(missing, collapse = ", "))

  # явная колонка со стратами
  df$.strata <- as.factor(strata)

  # Surv-модель и fit
  fml <- Surv(time, status) ~ .strata
  fit <- survival::survfit(fml, data = df)

  # tidy-табличка из survfit
  td <- broom::tidy(fit, conf.int = conf.int)

  # если strata колонки нет (не должно быть, но на всякий случай)
  if (!"strata" %in% names(td)) {
    td$strata <- paste0(".strata=", levels(df$.strata)[1])
  }

  # извлечь уровень из ".strata=<level>"
  td$level <- td$strata
  has_eq <- grepl("=", td$level, fixed = TRUE)
  td$level[has_eq] <- sub("^[^=]*=", "", td$level[has_eq])

  # базовый график
  p <- ggplot2::ggplot(
    td,
    ggplot2::aes(x = .data$time, y = .data$estimate, color = .data$level, group = .data$level)
  ) +
    ggplot2::geom_step(linewidth = 0.7) +
    ggplot2::labs(x = "Time", y = "Survival probability", color = "Risk strata") +
    ggplot2::theme_minimal()

  # доверительные интервалы (лента), если присутствуют
  if (isTRUE(conf.int) && all(c("conf.low", "conf.high") %in% names(td))) {
    p <- p +
      ggplot2::geom_ribbon(
        data = td,
        ggplot2::aes(
          x = .data$time,
          ymin = .data$conf.low,
          ymax = .data$conf.high,
          fill = .data$level,
          group = .data$level
        ),
        alpha = 0.15,
        linewidth = 0,
        color = NA,
        inherit.aes = FALSE
      ) +
      ggplot2::guides(fill = "none")
  }

  # p-value (log-rank) текстом
  if (isTRUE(show.p) && dplyr::n_distinct(df$.strata) > 1) {
    sd <- survival::survdiff(fml, data = df)
    dfree <- max(1, length(sd$n) - 1L)
    pval  <- stats::pchisq(sd$chisq, df = dfree, lower.tail = FALSE)
    label <- sprintf("log-rank p = %.3g", pval)
    p <- p + ggplot2::annotate("text", x = Inf, y = Inf, hjust = 1.1, vjust = 1.5, label = label)
  }

  list(plot = p)
}

# ---- 3) Time-dependent ROC (как было) ----
time_roc <- function(df, marker, horizon_days = 365) {
  if (!requireNamespace("timeROC", quietly = TRUE)) {
    stop("Please install 'timeROC'.")
  }
  timeROC::timeROC(T = df$time, delta = df$status, marker = marker,
                   cause = 1, times = horizon_days, iid = TRUE)
}
