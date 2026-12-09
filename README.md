# Time Series Econometrics: Macroeconomic Analysis & Forecasting

**R · Time series analysis · Econometrics · Forecast evaluation**

An academic portfolio project developed from three R econometrics exercise scripts. It brings stochastic-process simulation, stationarity diagnostics, autoregressive modeling, and forecasting into a single reproducible analysis of macroeconomic time series.

The central question is **how well can historical CPI movements be forecast using classical time series models, and how should model assumptions be assessed before forecasting?** A complementary case explores short-run Danish money-demand dynamics with exogenous variables.

## Project overview

- Simulate deterministic and stochastic AR processes, random walks, ARMA and ARIMA dynamics to understand persistence and stability.
- Examine CPI and real GDP per capita using transformations, ACF/PACF, ADF, Phillips–Perron and KPSS tests; assess residual autocorrelation with the Ljung–Box test.
- Estimate manual AR models with correctly aligned lags; compare restricted and unrestricted specifications using AIC and BIC on a common sample.
- Compare ARIMA forecasts against a naive baseline using a chronological holdout, MAE and RMSE; produce 80% and 95% prediction intervals.
- Explore ARDL and ARMA with external regressors for Danish money demand, and demonstrate monthly seasonal adjustment (X-13 or STL).

## Data

The central case uses **203 quarterly US macroeconomic observations (1959 Q1–2009 Q3)** from the public-domain [statsmodels macrodata dataset](https://www.statsmodels.org/stable/datasets/generated/macrodata.html), originally compiled from FRED and BLS sources. CPI and real GDP per capita are included in [`data/us_macro_quarterly.csv`](data/us_macro_quarterly.csv). Danish data are loaded from the R `ARDL` package. See the [data dictionary](data/README.md) for definitions and provenance.

The original CPI, GDP and wage data files were not supplied with the exercise scripts. This repository therefore uses a documented alternative US dataset and a clearly labeled synthetic wage example unless the original wage CSV is provided. Results are not claimed to reproduce the original coursework datasets.

## Methodology and preliminary results

![Macroeconomic time series](figures/preview/macro_transformations.svg)

**Validation design.** Train on 1959 Q1–2006 Q3 (191 quarters) and reserve the last 12 quarters (2006 Q4–2009 Q3) for a fixed-origin, multi-step forecast comparison. No random split is used. RMSE is the ranking metric; MAE provides a complementary measure. Errors are in CPI index points, not percentage inflation.

The following results are an **independently executed Python reference preview** using the same public dataset and three fixed ARIMA orders from the R exercises. The R implementation also includes automatic ARIMA selection, so its ranking and estimates may differ. The R pipeline has not yet been executed in an R environment.

| Model | MAE | RMSE |
|---|---:|---:|
| **ARIMA(1,1,1)** | **4.36** | **5.17** |
| ARIMA(0,1,14) | 4.84 | 5.76 |
| ARIMA(4,1,0) | 5.07 | 5.87 |
| Naive (last observed value) | 10.07 | 11.00 |

![CPI forecast versus observations](figures/preview/cpi_holdout.svg)

![Model comparison](figures/preview/model_comparison.svg)

**Interpretation.** Among the fixed orders evaluated in the preview, ARIMA(1,1,1) has the lowest holdout RMSE, approximately 53% below the naive baseline. The lower training AIC of ARIMA(4,1,0) does not translate into the lowest holdout error. The holdout includes the global financial crisis, during which the forecasts miss the sharp CPI decline. This is a useful illustration of the limitations of purely historical models under economic shocks.

The ADF and KPSS preview tests support stationarity of real GDP per capita log growth at the 5% level. CPI levels and CPI first differences do not provide comparable evidence of stationarity in this sample (ADF fails to reject a unit root; KPSS rejects the corresponding stationarity null at 5%). The R pipeline retains the original CPI-change model specifications as exploratory candidates, not as proof of stationarity.

See the underlying [metrics](results/preview/cpi_holdout_metrics.csv), [predictions](results/preview/cpi_holdout_predictions.csv), and [stationarity tests](results/preview/stationarity.csv). All three fixed fits converged in the preview. The ARIMA(1,1,1) fit issued a starting-parameter warning; it is recorded in the metrics file.

The committed preview charts are SVG renderings of the verified Python reference data; the reference script regenerates its own SVG charts.

## Repository structure

```text
.
├── README.md
├── install_packages.R
├── run_analysis.R
├── R/
│   ├── 01_simulation.R
│   ├── 02_diagnostics.R
│   ├── 03_forecasting.R
│   ├── 04_money_demand.R
│   └── 05_seasonality.R
├── data/
│   ├── README.md
│   └── us_macro_quarterly.csv
├── figures/preview/        # Executed Python reference plots
├── results/preview/        # Executed Python reference metrics
└── validation/             # Independent, optional reference implementation
```

## Run the R analysis

From the repository root, using a local R installation (R 4.3+ recommended):

```bash
Rscript install_packages.R
Rscript run_analysis.R
```

Main packages: `forecast`, `urca`, `tseries`, `lmtest`, `ARDL`. Optional extensions: `seasonal` for X-13, `TSA` for EACF. STL is used if X-13 is unavailable. The R workflow writes CSV tables, diagnostic text reports, forecast intervals, and plots into `results/r/` and `figures/r/`, together with R session information. The historical forecast origin is 2009 Q3, not the current date.

To reproduce only the verified Python reference preview (Python 3.11+):

```bash
python -m pip install -r validation/requirements.txt
python validation/preview.py
```

## Limitations

This is a historical, educational case study, not a live economic forecast. Model ranking is based on one holdout period; it is a selection exercise, not a separate untouched final test or evidence of general superiority. Rolling-origin validation, structural break tests, and current data would be natural next steps. Danish money-demand models use differences and in-sample fitted values; they do not establish cointegration, causality or future predictive performance. The original 100-step forecasts were shortened to eight quarters for the replacement quarterly case. R scripts were refactored and statically reviewed, but not run here because R was unavailable; the Python reference is provided as a separately reproducible numerical check, not a substitute for R execution.

## Skills demonstrated

R programming · time series transformations · stationarity and autocorrelation diagnostics · AR/MA/ARMA/ARIMA · ARDL · model evaluation · data visualization · reproducible analytical workflows.
