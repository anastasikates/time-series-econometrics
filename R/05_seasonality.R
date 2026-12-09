# Original script 1: log real wages, X-13 adjustment and first differences.
# Original wage file is optional; the synthetic demonstration is clearly labeled.
run_seasonality <- function(out, fig) {
  path <- 'data/wages.csv'
  if (file.exists(path)) {
    d <- read.csv(path, check.names = FALSE)
    stopifnot('real wage in 2009 prices' %in% names(d))
    w <- ts(d[['real wage in 2009 prices']], start = c(2009,1), frequency = 12)
    label <- 'Original wage series (user-provided)'
  } else {
    set.seed(17)
    t <- seq_len(180)
    w <- ts(exp(9 + .002*t + .08*sin(2*pi*t/12) + .025*rnorm(length(t))),
            start = c(2009,1), frequency = 12)
    label <- 'Synthetic wage example (not observed data)'
  }
  stopifnot(all(is.finite(w)), all(w > 0))
  logw <- log(w)
  # Prefer the X-13 method from the original code; use STL if unavailable/fails.
  method <- 'STL'
  adjusted <- NULL
  if (requireNamespace('seasonal', quietly = TRUE)) {
    adjusted <- tryCatch(seasonal::final(seasonal::seas(logw, transform.function = 'none')),
                         error = function(e) NULL)
    if (!is.null(adjusted)) method <- 'X-13ARIMA-SEATS'
  }
  if (is.null(adjusted)) adjusted <- logw - stl(logw, s.window = 'periodic')$time.series[,'seasonal']
  adjusted <- ts(as.numeric(adjusted), start = start(logw), frequency = 12)
  png(file.path(fig, 'wage_seasonality.png'), 1400, 1000, res = 140)
  par(mfrow = c(2,2), mar = c(4,4,3,1))
  plot(logw, main = label, ylab = 'Log wage', col = '#2563A6')
  lines(adjusted, col = '#D97706', lwd = 2)
  plot(diff(logw), main = 'Monthly log change', ylab = 'Log change', col = '#2563A6')
  lines(diff(adjusted), col = '#D97706')
  acf(diff(adjusted), main = 'Adjusted change: ACF')
  pacf(diff(adjusted), main = 'Adjusted change: PACF')
  dev.off()
  writeLines(c(label, paste('Adjustment:', method), capture.output(
    Box.test(diff(adjusted), lag = 10, type = 'Ljung-Box'))), file.path(out, 'wages.txt'))
}
