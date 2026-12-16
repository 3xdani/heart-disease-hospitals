# Run from the project folder: Rscript tests/test_pipeline.R
library(testthat)
root <- if (file.exists("R/data.R")) "." else ".."
source(file.path(root, "R/data.R"))
source(file.path(root, "R/models.R"))
heart <- load_heart(file.path(root, "data/heart_disease.csv"))

test_that("all four hospitals load with a clear target", {
  expect_setequal(unique(heart$hospital), HOSPITALS)
  expect_false(anyNA(heart$disease))
  raw <- read.csv(file.path(root, "data/heart_disease.csv"))
  expect_equal(nrow(heart), nrow(unique(raw)))
})

test_that("every category is recognised", {
  raw <- read.csv(file.path(root, "data/heart_disease.csv"), na.strings = "")
  raw <- raw[!duplicated(raw), ]
  for (v in names(LEVELS)) expect_equal(sum(is.na(heart[[v]])), sum(is.na(raw[[v]])))
})

test_that("impossible zeros become missing", {
  expect_false(any(heart$chol == 0, na.rm = TRUE))
  expect_true(all(is.na(heart$chol[heart$hospital == "Switzerland"])))
})

test_that("gaps are filled from training patients only", {
  train <- data.frame(age = c(40, 50, 60), sex = factor(c("Male", "Male", "Female"), LEVELS$sex))
  test <- data.frame(age = c(NA, 90), sex = factor(c(NA, "Female"), LEVELS$sex))
  filled <- impute(test, fit_imputer(train, c("age", "sex")))
  expect_equal(filled$age, c(50, 90))
  expect_equal(as.character(filled$sex), c("Male", "Female"))
})

test_that("folds are balanced", {
  y <- factor(rep(c("no", "yes"), c(60, 40)), levels = c("no", "yes"))
  expect_true(all(table(stratified_folds(y, 10), y) == rep(c(6, 4), each = 10)))
})

test_that("models return probabilities that separate an easy case", {
  set.seed(1)
  d <- heart[heart$hospital == "Cleveland", ]
  d$oldpeak <- ifelse(d$disease == "yes", 5, 0) + rnorm(nrow(d), sd = 2)
  for (m in MODELS) {
    p <- predict_disease(m, d[1:200, ], d[201:303, ], SHARED)
    expect_true(all(p >= 0 & p <= 1))
    expect_gt(score(d$disease[201:303], p)$auc, 0.85)
  }
})
