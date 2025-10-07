# R/cox_models.R
coxph_basic <- function(df, formula = survival::Surv(time, status) ~ age + ph.ecog) {
  if (!requireNamespace("survival", quietly = TRUE) ||
      !requireNamespace("broom", quietly = TRUE)) {
    stop("Please install 'survival' and 'broom'.")
  }
  fit <- survival::coxph(formula, data = df)
  list(
    model = fit,
    tidy  = broom::tidy(fit, exponentiate = TRUE, conf.int = TRUE),
    zph   = tryCatch(survival::cox.zph(fit), error = function(e) NULL)
  )
}

cox_lasso <- function(df, seed = 42, nfolds = 5) {
  stopifnot(all(c("time","status") %in% names(df)))

  set.seed(seed)

  # 1) Подготовим фичи: возьмём несколько клинических переменных
  vars <- c("age","sex","ph.ecog","ph.karno","pat.karno","wt.loss","meal.cal")
  use <- intersect(vars, names(df))

  d <- df[, c("time","status", use), drop = FALSE]
  # лёгкая импутация NA (медиана/мода)
  for (v in use) {
    if (is.numeric(d[[v]])) {
      if (anyNA(d[[v]])) d[[v]][is.na(d[[v]])] <- stats::median(d[[v]], na.rm = TRUE)
    } else {
      d[[v]] <- factor(d[[v]])
      if (anyNA(d[[v]])) d[[v]][is.na(d[[v]])] <- levels(d[[v]])[1]
    }
  }

  # 2) Модельная матрица без интерсепта (glmnet сам управляет)
  mm <- stats::model.matrix(~ . , data = d[, use, drop = FALSE])[, -1, drop = FALSE]

  y <- survival::Surv(time = d$time, event = d$status)  # status уже 0/1
  fit <- glmnet::cv.glmnet(
    x = mm, y = y,
    family = "cox",
    nfolds = nfolds,
    standardize = TRUE,
    maxit = 1e5
  )

  list(cv = fit, model = fit$glmnet.fit, x = mm)
}

