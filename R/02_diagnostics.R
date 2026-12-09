# ADF and PP: null of unit root. KPSS: null of stationarity.
stationarity_report <- function(x, label, file, trend = FALSE) {
  type <- if (trend) 'trend' else 'drift'
  kpss_null <- if (trend) 'Trend' else 'Level'
  lag <- min(4L, floor((length(x) - 1) / 5))
  lines <- capture.output({
    cat('\n', label, '\n', sep = '')
    print(summary(urca::ur.df(x, type = type, lags = lag, selectlags = 'AIC')))
    print(tseries::pp.test(x))
    print(tseries::kpss.test(x, null = kpss_null))
  })
  cat(lines, sep = '\n', file = file, append = TRUE)
}

plot_diagnostics <- function(series, file) {
  png(file, 1600, 400 * length(series), res = 130)
  par(mfrow = c(length(series), 3), mar = c(3, 3, 2, 1))
  for (name in names(series)) {
    z <- series[[name]]
    plot(z, main = name, xlab = '', ylab = '', col = '#2563A6')
    acf(z, main = 'ACF'); pacf(z, main = 'PACF')
  }
  dev.off()
}

# Correct lag alignment: missing initial lags are not filled with artificial zeros.
fit_manual_ar <- function(x, lags, common_max = max(lags)) {
  stopifnot(length(x) > common_max, max(lags) <= common_max)
  z <- as.numeric(x)
  idx <- seq.int(common_max + 1L, length(z))
  d <- data.frame(target = z[idx])
  for (k in lags) d[[paste0('lag', k)]] <- z[idx - k]
  lm(target ~ ., data = d)
}

run_diagnostics <- function(cpi, gdp, out, fig) {
  stopifnot(all(cpi > 0), all(gdp > 0))
  report <- file.path(out, 'stationarity.txt')
  writeLines('Stationarity diagnostics; interpret ADF, PP and KPSS jointly.', report)
  stationarity_report(cpi, 'CPI level', report, TRUE)
  stationarity_report(diff(cpi), 'CPI first difference (index points)', report)
  stationarity_report(log(gdp), 'Log real GDP per capita', report, TRUE)
  stationarity_report(diff(log(gdp)), 'Real GDP per capita log growth', report)
  stationarity_report(100 * diff(log(cpi)), 'CPI log inflation (%)', report)
  plot_diagnostics(list('CPI level' = cpi, 'CPI change' = diff(cpi),
                        'Log GDP per capita' = log(gdp), 'GDP log growth' = diff(log(gdp))),
                   file.path(fig, 'macro_diagnostics.png'))
  cpi_models <- list(AR4 = fit_manual_ar(diff(cpi), 1:4, 6),
                     AR6 = fit_manual_ar(diff(cpi), 1:6, 6))
  gdp_models <- list(AR1 = fit_manual_ar(diff(log(gdp)), 1, 5),
                     AR4 = fit_manual_ar(diff(log(gdp)), 1:4, 5),
                     AR5 = fit_manual_ar(diff(log(gdp)), 1:5, 5),
                     AR4_sparse = fit_manual_ar(diff(log(gdp)), c(1,4), 5),
                     AR5_sparse = fit_manual_ar(diff(log(gdp)), c(1,4,5), 5))
  sink(file.path(out, 'manual_ar.txt'))
  for (models in list(cpi_models, gdp_models)) {
    for (name in names(models)) {
      cat('\n', name, '\n'); print(summary(models[[name]]))
      print(Box.test(residuals(models[[name]]), lag = 12, type = 'Ljung-Box',
                     fitdf = length(coef(models[[name]])) - 1L))
    }
    cat('\nAIC and BIC within same sample and target:\n')
    print(do.call(AIC, unname(models))); print(do.call(BIC, unname(models)))
  }
  sink()
  if (requireNamespace('TSA', quietly = TRUE)) {
    cat(capture.output(TSA::eacf(as.numeric(diff(cpi)))), sep = '\n',
        file = file.path(out, 'cpi_change_eacf.txt'))
    cat(capture.output(TSA::eacf(as.numeric(diff(log(gdp))))), sep = '\n',
        file = file.path(out, 'gdp_growth_eacf.txt'))
  }
}
