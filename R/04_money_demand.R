# Danish money demand: original script 3, using the ARDL package example data.
# Models are in differences, so the interpretation is short-run, not cointegration.
run_money_demand <- function(out, fig) {
  env <- new.env()
  data('denmark', package = 'ARDL', envir = env)
  d <- as.data.frame(env$denmark)
  stopifnot(all(c('LRM','LRY','IBO') %in% names(d)))
  z <- data.frame(m = diff(d$LRM), y = diff(d$LRY), i = diff(d$IBO))
  report <- file.path(out, 'money_demand.txt')
  writeLines('Denmark: log real money, log real income and bond interest rate.', report)
  for (name in c('LRM','LRY','IBO')) stationarity_report(d[[name]], name, report, TRUE)
  for (name in names(z)) stationarity_report(z[[name]], paste('Difference', name), report)
  selected <- ARDL::auto_ardl(m ~ y + i, data = z, max_order = c(3,3,3), selection = 'AIC')
  ardl <- selected$best_model
  arma <- forecast::Arima(z$m, order = c(2,0,2), xreg = as.matrix(z[,c('y','i')]), method = 'ML')
  cat(capture.output({
    cat('\nARDL candidate orders\n'); print(selected$top_orders)
    print(summary(ardl)); print(lmtest::coeftest(arma))
    cat('\nResidual diagnostics\n')
    e <- na.omit(as.numeric(residuals(ardl)))
    p <- as.integer(selected$best_order[1])
    print(Box.test(e, lag = max(8L, p+3L), fitdf = p, type = 'Ljung-Box'))
    print(residual_diagnostics(arma, 'ARMA(2,2) with regressors'))
  }), sep = '\n', append = TRUE, file = report)
  # Align the ARDL fitted values with the final observations used by the model.
  fitted_ardl <- as.numeric(fitted(ardl)); fitted_arma <- as.numeric(fitted(arma))
  png(file.path(fig, 'money_demand.png'), 1400, 1000, res = 140)
  par(mfrow = c(2,2), mar = c(4,4,3,1))
  plot(z$m, type = 'l', main = 'ARDL: actual vs fitted', xlab = 'Observation', ylab = 'Log change')
  lines(tail(seq_len(nrow(z)), length(fitted_ardl)), fitted_ardl, col = '#D97706')
  acf(na.omit(residuals(ardl)), main = 'ARDL residual ACF')
  plot(z$m, type = 'l', main = 'ARMA with regressors', xlab = 'Observation', ylab = 'Log change')
  lines(fitted_arma, col = '#D97706'); acf(na.omit(residuals(arma)), main = 'ARMA residual ACF')
  dev.off()
}
