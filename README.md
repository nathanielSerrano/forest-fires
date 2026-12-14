# What Makes a Small Fire a Big One?

**Modeling burned area in Montesinho Natural Park**
Nathaniel Serrano & Courtney Jackson

We model forest fires from the [UCI Forest Fires dataset](https://archive.ics.uci.edu/dataset/162/forest+fires) (Cortez & Morais, 2007): 517 fires in Montesinho Natural Park, Portugal, recorded from 2000 to 2003. Almost half of the fires are recorded as 0 ha (under 100 m²), so we split the problem into two models:

1. **Does a fire spread?** Logistic regression on all 517 fires.
2. **If it spreads, how large does it get?** Linear regression on log(area) for the 270 fires that spread, with an 80/20 train/test split.

## Main findings

- **Spread:** location in the park was the strongest predictor (likelihood-ratio p < 0.001). Wind was the only significant weather variable (odds ratio 1.13 per km/h).
- **Size:** fall fires, mostly in September, burned about 79% more area than summer fires, mostly in August (p = 0.027).
- **Overall:** weather at the time a fire was detected explains little. Cross-validated AUC is 0.60, and the size model's test error is only slightly lower than predicting the average.

## Repository layout

| Path | Contents |
|---|---|
| `Forestfires_report.qmd` | Final report: overview, preprocessing, methods, results, discussion |
| `scripts/setup.R` | Shared data preparation, sourced by every analysis file |
| `eda/eda.qmd` | Exploratory data analysis |
| `models/model1_spread.qmd` | Model 1: does a fire spread? |
| `models/model2_size.qmd` | Model 2: how large does it get? |
| `data/` | `forestfires.csv` and the original variable descriptions (`forestfires.names`) |

`scripts/setup.R` loads the data and creates the variables both models use: season, centered temperature and humidity, dew point, the `spread` flag, log(area), and `weather_day` groups. Both models depend on it.

## How to run

Install R, [Quarto](https://quarto.org), and the packages:

```r
install.packages(c("tidyverse", "scales", "broom", "knitr", "car",
                   "rsample", "sandwich", "lmtest"))
```

Then render any file from the project root:

```bash
quarto render models/model1_spread.qmd
```

Each file renders to PDF, so you also need a LaTeX installation (for example, `quarto install tinytex`). `setup.R` finds `data/forestfires.csv` from any subfolder, so the files also run interactively in RStudio.

## Reference

Cortez, P., & Morais, A. (2007). A data mining approach to predict forest fires using meteorological data. In *Proceedings of the 13th Portuguese Conference on Artificial Intelligence (EPIA 2007)*, 512–523. Dataset: <https://doi.org/10.24432/C5D88D>
