# Data dictionary and provenance

## `us_macro_quarterly.csv` — included

203 consecutive quarterly observations (1959 Q1–2009 Q3), taken from the public-domain `macrodata` dataset distributed by statsmodels. Underlying data: Federal Reserve Bank of St. Louis (FRED), historical vintage compiled by Skipper Seabold, accessed December 15, 2009. The original source includes additional columns not used here.

Source and redistribution terms: https://www.statsmodels.org/stable/datasets/generated/macrodata.html

| Field | Meaning |
|---|---|
| `year`, `quarter` | Calendar year and quarter |
| `realgdp` | Real GDP in billions of chained 2005 USD, seasonally adjusted annual rate |
| `pop` | Total population in millions |
| `cpi` | End-of-quarter CPI, all urban consumers, 1982–84 = 100, seasonally adjusted |
| `real_gdp_per_capita` | Derived as `1000 * realgdp / pop`, chained 2005 USD per person, annualized |

## Denmark — loaded by R at runtime

`denmark` from the R package ARDL, documented at https://search.r-project.org/CRAN/refmans/ARDL/html/denmark.html. Used variables: LRM (log real money), LRY (log real income), IBO (bond interest rate). The analysis uses first differences. No raw Denmark file is redistributed here.

## Original coursework files — not included

The supplied scripts referred to `DJA` (CPI), `GDP_per_capita_from_1800` (`USA`), and `wages` (monthly wage and price series). These data files were not supplied. The US dataset above is a replacement case study, not a reconstruction of DJA or the original GDP data. The main R pipeline uses it by default. To analyze the original monthly wage series, optionally place `wages.csv` in this directory with a column named exactly `real wage in 2009 prices`, in monthly order starting January 2009, without missing values. If not supplied, the R code uses a reproducible synthetic series solely to demonstrate seasonal adjustment. Do not treat it as observed wages. The original DJA and GDP series are not used in the default pipeline; their import and date/frequency settings would need to be adapted after receiving the files.
