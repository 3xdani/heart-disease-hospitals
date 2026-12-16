# Three classifiers behind one interface: each returns the probability of disease.

predict_disease <- function(model, train, test, features) {
  values <- fit_imputer(train, features)
  train <- impute(train, values)
  test <- impute(test, values)
  formula <- reformulate(features, "disease")
  switch(model,
    "Logistic regression" = {
      fit <- glm(formula, binomial, train)
      unname(predict(fit, test, type = "response"))
    },
    "Random forest" = {
      fit <- randomForest::randomForest(formula, train, ntree = 500, nodesize = 5)
      unname(predict(fit, test, type = "prob")[, "yes"])
    },
    "k-nearest neighbours" = {
      x <- model.matrix(formula, train)[, -1]
      z <- model.matrix(reformulate(features), test)[, -1]
      centre <- colMeans(x)
      spread <- apply(x, 2, sd)
      spread[spread == 0] <- 1
      pred <- class::knn(scale(x, centre, spread), scale(z, centre, spread),
                         train$disease, k = 15, prob = TRUE)
      share <- attr(pred, "prob")
      ifelse(pred == "yes", share, 1 - share)
    },
    stop("unknown model: ", model)
  )
}

MODELS <- c("Logistic regression", "Random forest", "k-nearest neighbours")

# Fold numbers with the same share of patients with disease in every fold.
stratified_folds <- function(y, k = 10) {
  fold <- integer(length(y))
  for (level in levels(y)) {
    i <- which(y == level)
    fold[i] <- sample(rep_len(seq_len(k), length(i)))
  }
  fold
}

# Out-of-fold probabilities, averaged over repeated cross-validation.
cross_validate <- function(model, df, features, k = 10, repeats = 10) {
  runs <- replicate(repeats, {
    fold <- stratified_folds(df$disease, k)
    p <- numeric(nrow(df))
    for (f in seq_len(k)) {
      p[fold == f] <- predict_disease(model, df[fold != f, ], df[fold == f, ], features)
    }
    p
  })
  rowMeans(runs)
}

score <- function(y, p) {
  roc <- pROC::roc(y, p, levels = c("no", "yes"), direction = "<", quiet = TRUE)
  ci <- as.numeric(pROC::ci.auc(roc))
  data.frame(patients = length(y), disease_pct = 100 * mean(y == "yes"),
             predicted_pct = 100 * mean(p), auc = ci[2], auc_low = ci[1], auc_high = ci[3],
             sensitivity = mean(p[y == "yes"] >= 0.5), specificity = mean(p[y == "no"] < 0.5))
}
