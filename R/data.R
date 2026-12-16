# Loading and cleaning of the four-hospital heart disease data.

HOSPITALS <- c("Cleveland", "Budapest", "Long Beach", "Switzerland")

# Measured for most patients in every hospital. Left out: cholesterol (recorded as 0
# for all Swiss patients), fasting blood sugar, ST slope, vessel count and thallium
# test, which are missing for most patients in at least one hospital.
SHARED <- c("age", "sex", "cp", "trestbps", "restecg", "thalach", "exang", "oldpeak")
ALL_FEATURES <- c(SHARED, "chol", "fbs", "slope", "ca", "thal")

LEVELS <- list(
  sex = c("Female", "Male"),
  cp = c("typical angina", "atypical angina", "non-anginal pain", "asymptomatic"),
  restecg = c("normal", "abnormal"),
  exang = c("No", "Yes"),
  slope = c("upsloping", "flat", "downsloping"),
  thal = c("normal", "fixed defect", "reversable defect")
)

load_heart <- function(path = "data/heart_disease.csv") {
  clean_heart(read.csv(path, na.strings = "", stringsAsFactors = FALSE))
}

clean_heart <- function(df) {
  df <- df[!duplicated(df), ]
  # A value of zero is impossible here: it marks a missing measurement.
  df$chol[which(df$chol == 0)] <- NA
  df$trestbps[which(df$trestbps == 0)] <- NA
  # Only 4 Cleveland patients have an ST-T abnormality, so both abnormal results are merged.
  df$restecg[which(df$restecg != "normal")] <- "abnormal"
  for (v in names(LEVELS)) df[[v]] <- factor(df[[v]], levels = LEVELS[[v]])
  # num is 0 for no disease and 1 to 4 for increasing severity.
  df$disease <- factor(ifelse(df$num > 0, "yes", "no"), levels = c("no", "yes"))
  df$num <- NULL
  rownames(df) <- NULL
  df
}

# Fill gaps with the median or the most common value of the training patients only.
fit_imputer <- function(train, features) {
  lapply(train[features], function(x) {
    if (is.factor(x)) names(which.max(table(x))) else median(x, na.rm = TRUE)
  })
}

impute <- function(df, values) {
  for (v in names(values)) df[[v]][is.na(df[[v]])] <- values[[v]]
  df
}
