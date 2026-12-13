# setup.R: shared data preparation for the forest fires project.
#
# Every .qmd in the project starts with source("setup.R"), so the EDA and both
# models use exactly the same data and predictors. Both models depend on this
# file: agree on changes together instead of editing it on one branch alone.

suppressPackageStartupMessages({
  library(tidyverse)
  library(scales)
})

# ---- Helpers ---------------------------------------------------------------

# Dew point (°C) from temperature (°C) and relative humidity (%), Magnus formula
dew_point <- function(temp, RH, a = 17.625, b = 243.04) {
  g <- log(RH / 100) + a * temp / (b + temp)
  b * g / (a - g)
}

# ---- Data ------------------------------------------------------------------

# Find data/forestfires.csv from the project root or any subfolder (eda/, models/,
# scripts/), so this file works whatever the working directory is.
find_data <- function(file = file.path("data", "forestfires.csv")) {
  dir <- getwd()
  repeat {
    path <- file.path(dir, file)
    if (file.exists(path)) return(path)
    parent <- dirname(dir)
    if (parent == dir) stop("Could not find ", file, " above ", getwd())
    dir <- parent
  }
}

forestfires <- read_csv(find_data(), show_col_types = FALSE) |>
  mutate(
    month    = factor(month, levels = tolower(month.abb)),
    day      = factor(day, levels = c("mon", "tue", "wed", "thu", "fri", "sat", "sun")),
    season   = case_when(
      month %in% c("dec", "jan", "feb") ~ "winter",
      month %in% c("mar", "apr", "may") ~ "spring",
      month %in% c("jun", "jul", "aug") ~ "summer",
      TRUE                              ~ "fall"
    ) |> factor(levels = c("winter", "spring", "summer", "fall")),
    spread   = as.integer(area > 0),
    log_area = if_else(area > 0, log(area), NA_real_),
    rain_any = rain > 0,
    dew      = dew_point(temp, RH),

    # Centered weather variables (Decision 5). With an interaction in the model,
    # the temp_c coefficient is the effect of temperature at average humidity,
    # not at 0% humidity.
    temp_c = temp - mean(temp),
    RH_c   = RH - mean(RH),
    dew_c  = dew - mean(dew)
  ) |>
  # Weather and FWI values are one daily station reading, so fires with identical
  # values happened on the same day. weather_day labels those groups, for a
  # limitations note or cluster-robust standard errors.
  group_by(month, day, FFMC, DMC, DC, ISI, temp, RH, wind, rain) |>
  mutate(weather_day = cur_group_id()) |>
  ungroup()

# Decision 1: the 4 exact duplicate rows are kept. They look like separate
# same-day fires in the same grid cell. Each model file refits without them
# as a sensitivity check.

# Continuous predictors, used by the EDA plots
preds <- c("FFMC", "DMC", "DC", "ISI", "temp", "RH", "dew", "wind")

# ---- Shared model specification ----------------------------------------------
# Change these here and both models change together.

moisture  <- "RH_c"                          # Decision 4: "RH_c" or "dew_c"
fwi_terms <- c("FFMC", "DMC", "ISI")   # Decision 6: DC dropped (VIF 8-9 in both models, AIC tie)

# Decisions 2-3: rain (8 rainy fires) and day of week are left out; season replaces month.
main_terms <- c("temp_c", moisture, "wind", fwi_terms, "season")
int_term   <- paste0("temp_c:", moisture)

# Main-effects and interaction formulas for an outcome ("spread" or "log_area")
model_formulas <- function(outcome) {
  main <- reformulate(main_terms, response = outcome)
  list(
    main = main,
    int  = update(main, as.formula(paste(". ~ . +", int_term)))
  )
}

# Model data: summer (the largest season) as the reference level, so the season
# coefficients compare each season with summer.
ff_model <- forestfires |> mutate(season = fct_relevel(season, "summer"))

# New data for prediction plots: each predictor at its typical value (numeric
# predictors at their mean, season = summer), with the variables named in ...
# varied over every combination of the values given.
prediction_grid <- function(data, ...) {
  vary <- expand_grid(...)
  data |>
    summarise(across(all_of(setdiff(main_terms, "season")), mean)) |>
    mutate(season = factor("summer", levels = levels(data$season))) |>
    select(-any_of(names(vary))) |>
    cross_join(vary)
}

# Labels for the moisture variable in plots
moisture_label <- c(RH_c = "Relative humidity (%)", dew_c = "Dew point (°C)")[[moisture]]
moisture_raw   <- sub("_c$", "", moisture)   # "RH" or "dew"
