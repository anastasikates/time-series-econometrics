# Compare the original AR(4), MA(14), ARMA(1,1) and integrated equivalents.
# Selection is based on a chronological holdout, never random splitting.
fit_candidates <- function(x, integrated = TRUE) {
  d <- as.integer(integrated)
  orders <- list(c(4,d,0), c(0,d,14), c(1,d,1))
  names(orders) <- if (integrated) c('ARIMA(4,1,0)', 'ARIMA(0,1,14)', 'ARIMA(1,1,1)') else
    c('AR(4)', 'MA(14)', 'ARMA(1,1)')
  fit <- function(order) forecast::Arima(x, order = order,
    include.mean = !integrated, include.drift = integrated, method = 'ML')
  fits <- lapply(orders, function(order) tryCatch(fit(order), error = function(e) {
    warning(conditionMessage(e)); NULL
  }))
  fits[['Auto ARIMA']] <- tryCatch(forecast::auto.arima(x, d = d, seasonal = FALSE,
     ic = 'aic', stepwise = TRUE, approximation = FALSE, max.p = 5, max.q = 5),
     error = function(e) { warning(conditionMessage(e)); NULL })
  ok <- vapply(fits, function(fit) !is.null(fit) &&
    (is.null(fit$code) || fit$code == 0L), logical(1))
  if (any(!ok)) warning('Excluded failed/non-converged fits: ', paste(names(fits)[!ok], collapse = ', '))
  fits[ok]
}

score_forecast <- function(actual, pred, name) {
  error <- as.numeric(actual) - as.numeric(pred)
  data.frame(model = name, MAE = mean(abs(error)), RMSE = sqrt(mean(error^2)))
}

residual_diagnostics <- function(fit, name) {
  e <- na.omit(as.numeric(residuals(fit)))
  order <- forecast::arimaorder(fit)
  df <- sum(order[c('p','q')])
  lag <- min(length(e) - 1L, max(20L, df + 3L))
  p <- if (lag > df) Box.test(e, lag = lag, type = 'Ljung-Box', fitdf = df)$p.value else NA_real_
  data.frame(model = name, AIC = AIC(fit), BIC = BIC(fit),
             ljung_box_lag = lag, ljung_box_p = p)
}

run_forecasts <- function(cpi, gdp, out, fig, holdout = 12L, horizon = 8L) {
  n <- length(cpi)
  stopifnot(n > holdout + 60L)
  train <- window(cpi, end = time(cpi)[n - holdout])
  test <- window(cpi, start = time(cpi)[n - holdout + 1L])
  fits <- fit_candidates(train)
  preds <- lapply(fits, forecast::forecast, h = holdout, level = c(80, 95))
  preds[['Naive']] <- forecast::naive(train, h = holdout, level = c(80, 95))
  scores <- do.call(rbind, lapply(names(preds), function(name)
    score_forecast(test, preds[[name]]$mean, name)))
  scores <- scores[order(scores$RMSE), ]
  write.csv(scores, file.path(out, 'cpi_holdout_metrics.csv'), row.names = FALSE)
  if (length(fits)) write.csv(do.call(rbind, Map(residual_diagnostics, fits, names(fits))),
            file.path(out, 'cpi_train_diagnostics.csv'), row.names = FALSE)
  winner <- scores$model[1]
  png(file.path(fig, 'cpi_holdout.png'), 1400, 800, res = 140)
  plot(preds[[winner]], include = 36, main = paste('CPI holdout:', winner), xlab = 'Year', ylab = 'CPI')
  lines(test, col = '#D97706', lwd = 2)
  legend('topleft', c('Forecast', 'Actual holdout'), col = c('#2563A6','#D97706'), lty = 1, bty = 'n')
  dev.off()
  # Refit only the selected specification using all observations; do not reselect on test data.
  if (winner == 'Naive') {
    final <- forecast::naive(cpi, h = horizon, level = c(80,95))
  } else {
    # Arima(model=...) fixes coefficients, so explicitly re-estimate the selected order.
    o <- forecast::arimaorder(fits[[winner]])
    final_fit <- forecast::Arima(cpi, order = unname(o[c('p','d','q')]),
                                 include.drift = 'drift' %in% names(coef(fits[[winner]])),
                                 include.mean = 'intercept' %in% names(coef(fits[[winner]])), method = 'ML')
    final <- forecast::forecast(final_fit, h = horizon, level = c(80,95))
  }
  save_forecast <- function(fc, name) {
    d <- data.frame(period = as.numeric(time(fc$mean)), forecast = as.numeric(fc$mean),
      lower80 = fc$lower[,1], upper80 = fc$upper[,1], lower95 = fc$lower[,2], upper95 = fc$upper[,2])
    write.csv(d, file.path(out, name), row.names = FALSE)
  }
  save_forecast(final, 'cpi_future_forecast.csv')
  png(file.path(fig, 'cpi_future.png'), 1400, 800, res = 140)
  plot(final, include = 40, main = paste('Historical forecast origin:', winner), ylab = 'CPI', xlab = 'Year')
  dev.off()
  # Original CPI-change models: first differences in index points, not percentage inflation.
  # Stationarity is an assumption to assess, not guaranteed by differencing.
  diff_fits <- fit_candidates(diff(cpi), integrated = FALSE)
  for (j in seq_along(diff_fits)) {
    fc <- forecast::forecast(diff_fits[[j]], h = horizon, level = c(80,95))
    save_forecast(fc, paste0('cpi_change_', gsub('[^a-zA-Z0-9]+', '_', names(diff_fits)[j]), '.csv'))
  }
  # GDP growth model search and AR orders, compared only on the same response.
  growth <- diff(log(gdp))
  gfits <- lapply(c(1,4,5), function(p) forecast::Arima(growth, order = c(p,0,0), method = 'ML'))
  names(gfits) <- c('AR(1)','AR(4)','AR(5)')
  gfits[['Auto ARIMA']] <- forecast::auto.arima(growth, seasonal = FALSE, d = 0, ic = 'aic')
  write.csv(do.call(rbind, Map(residual_diagnostics, gfits, names(gfits))),
            file.path(out, 'gdp_growth_diagnostics.csv'), row.names = FALSE)
  invisible(scores)
}
