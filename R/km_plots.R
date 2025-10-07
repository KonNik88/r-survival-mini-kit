# R/km_plots.R — KM без survminer, устойчивый вариант

km_section <- function(df, group = "sex", conf.int = TRUE, show.p = TRUE) {
  pkgs <- c("survival", "broom", "ggplot2", "dplyr")
  missing <- pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
  if (length(missing)) stop("Please install packages: ", paste(missing, collapse = ", "))

  if (!group %in% names(df)) stop(sprintf("Column '%s' not found in data.", group))
  df[[group]] <- as.factor(df[[group]])

  # Surv-функция и fit
  fml <- stats::as.formula(paste("Surv(time, status) ~", group))
  fit <- survival::survfit(fml, data = df)

  # broom::tidy выдает time, estimate, conf.low/conf.high, strata и т.д.
  td <- broom::tidy(fit, conf.int = conf.int)

  if (!"strata" %in% names(td)) {
    # если почему-то нет strata (одна группа)
    td$strata <- paste0(group, "=", levels(df[[group]])[1])
  }

  # вытащим уровень фактора из строки вида "group=level"
  td$level <- td$strata
  has_eq <- grepl("=", td$level, fixed = TRUE)
  td$level[has_eq] <- sub("^[^=]*=", "", td$level[has_eq])

  # базовый график
  p <- ggplot2::ggplot(
    td,
    ggplot2::aes(x = .data$time, y = .data$estimate, color = .data$level, group = .data$level)
  ) +
    ggplot2::geom_step(linewidth = 0.7) +
    ggplot2::labs(x = "Time", y = "Survival probability", color = group) +
    ggplot2::theme_minimal()

  # доверительные интервалы (лента), если они есть и включены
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

  # p-value (log-rank) текстом в углу
  if (isTRUE(show.p) && dplyr::n_distinct(df[[group]]) > 1) {
    sd <- survival::survdiff(fml, data = df)
    dfree <- max(1, length(sd$n) - 1L)
    pval  <- stats::pchisq(sd$chisq, df = dfree, lower.tail = FALSE)
    label <- sprintf("log-rank p = %.3g", pval)
    p <- p + ggplot2::annotate("text", x = Inf, y = Inf, hjust = 1.1, vjust = 1.5, label = label)
  }

  list(plot = p)
}
