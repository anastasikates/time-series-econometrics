# Deterministic and stochastic autoregressive dynamics (original script 1).
simulate_ar <- function(phi, intercept, initial, n, sigma = 0) {
  stopifnot(length(phi) == length(initial), n > length(phi), sigma >= 0)
  p <- length(phi)
  x <- numeric(n)
  x[seq_len(p)] <- initial
  for (t in seq.int(p + 1L, n)) {
    x[t] <- intercept + sum(phi * x[t - seq_len(p)]) + rnorm(1, sd = sigma)
  }
  ts(x)
}

run_simulations <- function(out) {
  set.seed(42)
  cases <- data.frame(
    label = c('Positive unit root', 'Negative unit root', 'Stable positive',
              'Stable negative', 'Explosive positive', 'Explosive negative'),
    phi = c(1, -1, .9, -.9, 1.1, -1.04),
    intercept = c(.5, 10, 5, -10, 1, 10),
    initial = c(1, 10, 1, 1, 10, 10))
  png(file.path(out, 'ar1_regimes.png'), 1500, 1300, res = 150)
  par(mfrow = c(3, 2), mar = c(3, 4, 3, 1))
  for (j in seq_len(nrow(cases))) {
    a <- cases[j, ]
    x <- simulate_ar(a$phi, a$intercept, a$initial, 100)
    y <- simulate_ar(a$phi, a$intercept, a$initial, 100, 1)
    plot(x, main = a$label, ylab = 'Value', xlab = '', col = '#2563A6',
         ylim = range(x, y), lwd = 2)
    lines(y, col = '#D97706')
    if (j == 1) legend('topleft', c('Deterministic', 'Stochastic'),
                       col = c('#2563A6', '#D97706'), lty = 1, bty = 'n', cex = .8)
  }
  dev.off()

  # AR(2), a bivariate lagged system, ARMA, MA, integrated processes and white noise.
  ar2 <- simulate_ar(c(.6, .4), 1, c(1, 1), 200, 1)
  xy <- matrix(0, nrow = 200, ncol = 2)
  xy[1, ] <- c(10, 10)
  A <- matrix(c(-.7, .1, .03, -.3), 2, byrow = TRUE)
  for (t in 2:nrow(xy)) xy[t, ] <- A %*% xy[t - 1, ] + c(0, 20) + rnorm(2, sd = 10)
  examples <- list(White_noise = ts(rnorm(500)), Random_walk = ts(cumsum(rnorm(500))),
                   AR2 = ar2, AR1 = arima.sim(list(ar = .9), n = 500),
                   MA2 = arima.sim(list(ma = c(.7, .2)), n = 500),
                   ARMA22 = arima.sim(list(ar = c(.5, .4), ma = c(.4, .3)), n = 500),
                   ARIMA212 = arima.sim(list(order = c(2, 1, 2), ar = c(.7, .2), ma = c(.2, .1)), n = 500))
  png(file.path(out, 'process_diagnostics.png'), 1600, 2200, res = 150)
  par(mfrow = c(length(examples), 3), mar = c(3, 3, 2, 1))
  for (name in names(examples)) {
    z <- examples[[name]]
    plot(z, main = name, xlab = '', ylab = '', col = '#2563A6')
    acf(z, main = 'ACF'); pacf(z, main = 'PACF')
  }
  dev.off()
  png(file.path(out, 'bivariate_process.png'), 1200, 600, res = 120)
  ts.plot(xy, col = c('#2563A6', '#D97706'), main = 'Bivariate lagged process')
  dev.off()
  invisible(examples)
}
