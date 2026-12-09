"""Independent Python preview for the CPI case; not output from the R scripts."""
from pathlib import Path
import warnings
import numpy as np
import pandas as pd
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from statsmodels.tsa.arima.model import ARIMA
from statsmodels.tsa.stattools import adfuller, kpss
from statsmodels.tools.sm_exceptions import InterpolationWarning

ROOT = Path(__file__).resolve().parents[1]
FIG = ROOT / 'figures' / 'preview'
OUT = ROOT / 'results' / 'preview'
FIG.mkdir(parents=True, exist_ok=True)
OUT.mkdir(parents=True, exist_ok=True)
d = pd.read_csv(ROOT / 'data/us_macro_quarterly.csv')
periods = pd.PeriodIndex.from_fields(year=d.year, quarter=d.quarter, freq='Q')
cpi = pd.Series(d.cpi.values, index=periods)
gdp = pd.Series(d.real_gdp_per_capita.values, index=periods)
train, test = cpi.iloc[:-12], cpi.iloc[-12:]
assert train.index[-1] < test.index[0]

# Same three fixed integrated orders as the R pipeline, all with drift.
# The R auto.arima candidate is deliberately not replicated here.
orders = {'ARIMA(4,1,0)': (4,1,0), 'ARIMA(0,1,14)': (0,1,14), 'ARIMA(1,1,1)': (1,1,1)}
rows, predictions, intervals = [], {}, {}
for name, order in orders.items():
    with warnings.catch_warnings(record=True) as caught:
        warnings.simplefilter('always')
        fit = ARIMA(train, order=order, trend='t').fit(method_kwargs={'maxiter': 300})
    pred = fit.get_forecast(steps=len(test))
    predictions[name] = np.asarray(pred.predicted_mean)
    intervals[name] = np.asarray(pred.conf_int(alpha=.05))
    e = test.to_numpy() - predictions[name]
    rows.append({'model': name, 'MAE': np.mean(np.abs(e)), 'RMSE': np.sqrt(np.mean(e**2)),
                 'AIC': fit.aic, 'converged': bool(fit.mle_retvals.get('converged', False)),
                 'warnings': '; '.join(dict.fromkeys(str(w.message) for w in caught))})
predictions['Naive'] = np.repeat(train.iloc[-1], len(test))
# Random-walk prediction interval with variance estimated from training differences.
sigma = np.std(np.diff(train), ddof=1)
width = 1.959964 * sigma * np.sqrt(np.arange(1, len(test)+1))
intervals['Naive'] = np.column_stack((predictions['Naive'] - width, predictions['Naive'] + width))
e = test.to_numpy() - predictions['Naive']
rows.append({'model': 'Naive', 'MAE': np.mean(np.abs(e)), 'RMSE': np.sqrt(np.mean(e**2)),
             'AIC': np.nan, 'converged': True, 'warnings': ''})
scores = pd.DataFrame(rows).sort_values('RMSE')
scores.to_csv(OUT/'cpi_holdout_metrics.csv', index=False, float_format='%.6f')
best = scores.loc[scores.converged, 'model'].iloc[0]
export = pd.DataFrame({'quarter': test.index.astype(str), 'actual': test.values})
for name, pred in predictions.items(): export[name] = pred
export.to_csv(OUT/'cpi_holdout_predictions.csv', index=False, float_format='%.6f')

plt.rcParams.update({'font.size': 11, 'axes.spines.top': False, 'axes.spines.right': False,
                     'figure.facecolor': 'white', 'axes.facecolor': 'white'})
fig, ax = plt.subplots(figsize=(10.5, 5.3))
x_train, x_test = train.index.to_timestamp(), test.index.to_timestamp()
ax.plot(x_train[-32:], train.iloc[-32:], color='#34495e', lw=2, label='Training observations')
ax.plot(x_test, test, color='#d97706', lw=2.4, marker='o', ms=3, label='Actual holdout')
ax.plot(x_test, predictions[best], color='#2563a6', lw=2.4, ls='--', label=f'{best} forecast')
ax.fill_between(x_test, intervals[best][:,0], intervals[best][:,1], color='#2563a6', alpha=.14, label='95% prediction interval')
ax.axvline(x_test[0], color='#9ca3af', lw=1, ls=':')
ax.set(title='US consumer price index | chronological holdout', ylabel='CPI (1982–84 = 100)', xlabel='Quarter')
ax.grid(axis='y', alpha=.2); ax.legend(loc='upper left', frameon=False, ncol=2, fontsize=9)
fig.text(.1,.015,'Independent Python preview • historical sample, not a current forecast',fontsize=9,color='#64748b')
fig.tight_layout(rect=(0,.045,1,1)); fig.savefig(FIG/'cpi_holdout.svg',dpi=150); plt.close(fig)

fig, ax = plt.subplots(figsize=(9,4.4))
ranked = scores[scores.converged].sort_values('RMSE',ascending=False)
ax.barh(ranked.model, ranked.RMSE, color=['#2563a6' if x==best else '#9aafc3' for x in ranked.model])
for j,v in enumerate(ranked.RMSE): ax.text(v+.13,j,f'{v:.2f}',va='center')
ax.set(xlabel='RMSE (CPI index points; lower is better)', title='Forecast accuracy on the last 12 quarters')
ax.set_xlim(0,ranked.RMSE.max()*1.16); ax.grid(axis='x',alpha=.2); ax.set_axisbelow(True)
fig.tight_layout(); fig.savefig(FIG/'model_comparison.svg',dpi=150); plt.close(fig)

fig, axes = plt.subplots(2,2,figsize=(11,6.6))
series = [(cpi,'CPI level'), (np.log(gdp),'Log real GDP per capita'),
          (cpi.diff().dropna(),'CPI first difference (index points)'),
          (100*np.log(gdp).diff().dropna(),'Real GDP per capita log growth (%)')]
for ax,(z,title) in zip(axes.flat,series):
    ax.plot(z.index.to_timestamp(),z,color='#2563a6',lw=1.5)
    ax.set_title(title,loc='left',fontsize=11); ax.grid(axis='y',alpha=.2)
fig.suptitle('US macroeconomic series | levels and transformations',x=.08,ha='left',fontsize=15)
fig.tight_layout(rect=(0,0,1,.95)); fig.savefig(FIG/'macro_transformations.svg',dpi=150); plt.close(fig)

checks=[]
for idx,(z,label) in enumerate(series):
    trend = 'ct' if idx<2 else 'c'
    with warnings.catch_warnings():
        warnings.simplefilter('ignore', InterpolationWarning)
        a=adfuller(z,regression=trend,autolag='AIC'); k=kpss(z,regression=trend,nlags='auto')
    checks.append({'series':label,'deterministic_terms':trend,'ADF_stat':a[0],'ADF_p':a[1], 'KPSS_stat':k[0],'KPSS_p_bound':k[1]})
pd.DataFrame(checks).to_csv(OUT/'stationarity.csv',index=False,float_format='%.6f')
print(scores.to_string(index=False)); print('Selected:',best); print(pd.DataFrame(checks).to_string(index=False))
