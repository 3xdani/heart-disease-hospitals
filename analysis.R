# Train on Cleveland, then test in three other hospitals.
# Run from the project folder: Rscript analysis.R

library(ggplot2)
source("R/data.R")
source("R/models.R")

heart <- load_heart()
by_hospital <- split(heart, factor(heart$hospital, HOSPITALS))
cleveland <- by_hospital[["Cleveland"]]
dir.create("results/figures", showWarnings = FALSE, recursive = TRUE)
save_csv <- function(df, name) write.csv(df, file.path("results", name), row.names = FALSE)
rounded <- function(df) {
  num <- vapply(df, is.double, TRUE)
  df[num] <- lapply(df[num], round, 3)
  df
}

# 1. Who are the patients?
patients <- do.call(rbind, lapply(HOSPITALS, function(h) {
  d <- by_hospital[[h]]
  data.frame(hospital = h, patients = nrow(d), median_age = median(d$age),
             male_pct = 100 * mean(d$sex == "Male"),
             asymptomatic_pct = 100 * mean(d$cp == "asymptomatic"),
             disease_pct = 100 * mean(d$disease == "yes"))
}))
save_csv(rounded(patients), "patients.csv")
print(rounded(patients))

# 2. How well do the models work inside Cleveland, and does using all tests help?
set.seed(42)
inside <- do.call(rbind, lapply(MODELS, function(m) {
  rbind(
    cbind(model = m, features = "8 shared", score(cleveland$disease, cross_validate(m, cleveland, SHARED))),
    cbind(model = m, features = "all 13", score(cleveland$disease, cross_validate(m, cleveland, ALL_FEATURES)))
  )
}))
save_csv(rounded(inside), "cleveland_cross_validation.csv")
print(rounded(inside))

# 3. Do models trained in Cleveland work elsewhere?
set.seed(42)
outside <- do.call(rbind, lapply(MODELS, function(m) {
  do.call(rbind, lapply(HOSPITALS[-1], function(h) {
    d <- by_hospital[[h]]
    cbind(model = m, hospital = h, score(d$disease, predict_disease(m, cleveland, d, SHARED)))
  }))
}))
save_csv(rounded(outside), "other_hospitals.csv")
print(rounded(outside))

# 4. Which factors matter in the logistic regression?
fit <- glm(reformulate(SHARED, "disease"), binomial, cleveland)
ci <- suppressMessages(confint.default(fit))
odds <- data.frame(factor = names(coef(fit)), odds_ratio = exp(coef(fit)),
                   low = exp(ci[, 1]), high = exp(ci[, 2]), p_value = coef(summary(fit))[, 4])[-1, ]
save_csv(rounded(odds), "odds_ratios.csv")
print(rounded(odds), row.names = FALSE)

# Figure: ranking quality in each hospital
auc <- rbind(
  transform(subset(inside, features == "8 shared"), hospital = "Cleveland")[, c("model", "hospital", "auc", "auc_low", "auc_high")],
  outside[, c("model", "hospital", "auc", "auc_low", "auc_high")]
)
auc$hospital <- factor(auc$hospital, HOSPITALS,
                       c("Cleveland\n(cross-validation)", "Budapest", "Long Beach", "Switzerland"))
auc$model <- factor(auc$model, MODELS)
plot <- ggplot(auc, aes(hospital, auc, colour = model)) +
  geom_hline(yintercept = 0.5, linetype = "dashed", colour = "grey60") +
  geom_pointrange(aes(ymin = auc_low, ymax = auc_high), position = position_dodge(0.5)) +
  scale_colour_manual(values = c("#0072B2", "#E69F00", "#009E73")) +
  coord_cartesian(ylim = c(0.3, 1)) +
  labs(x = NULL, y = "ROC AUC (95% interval)", colour = NULL,
       title = "Models trained in Cleveland, tested in other hospitals",
       caption = "Dashed line: random guessing") +
  theme_minimal(base_size = 12) +
  theme(legend.position = "bottom", panel.grid.major.x = element_blank())
ggsave("results/figures/auc_by_hospital.png", plot, width = 8, height = 4.8, dpi = 160, bg = "white")
