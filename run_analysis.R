# Run from the repository root: Rscript run_analysis.R
required <- c('forecast','urca','tseries','lmtest','ARDL')
missing <- required[!vapply(required, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) stop('Install required packages: ', paste(missing, collapse = ', '))
for (f in sort(list.files('R', pattern = '\\.R$', full.names = TRUE))) source(f)
# Keep independently computed Python preview separate from R-generated outputs.
out <- 'results/r'; fig <- 'figures/r'
dir.create(out, recursive = TRUE, showWarnings = FALSE)
dir.create(fig, recursive = TRUE, showWarnings = FALSE)
d <- read.csv('data/us_macro_quarterly.csv')
stopifnot(nrow(d) == 203L, all(is.finite(as.matrix(d))),
          all(diff(d$year * 4 + d$quarter) == 1), all(d$cpi > 0), all(d$real_gdp_per_capita > 0))
cpi <- ts(d$cpi, start = c(d$year[1],d$quarter[1]), frequency = 4)
gdp <- ts(d$real_gdp_per_capita, start = c(d$year[1],d$quarter[1]), frequency = 4)
run_simulations(fig)
run_diagnostics(cpi, gdp, out, fig)
print(run_forecasts(cpi, gdp, out, fig))
run_money_demand(out, fig)
run_seasonality(out, fig)
writeLines(capture.output(sessionInfo()), file.path(out, 'session_info.txt'))
message('Analysis complete. See results/r and figures/r.')
