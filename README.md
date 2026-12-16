# Does a heart disease model work in another hospital?

Three models learn to recognise heart disease from patients of one hospital in Cleveland, then are tested on patients from Budapest, Long Beach and Switzerland. Written in R.

**Tools:** R (ggplot2, randomForest, class, pROC, testthat)

## Data

The [UCI heart disease data](https://doi.org/10.24432/C52P4X) covers 918 patients from four centres, after removing two duplicates. Disease means that at least one major heart vessel is narrowed by more than 50%.

| Hospital | Patients | Median age | Men | With heart disease |
|---|---|---|---|---|
| Cleveland | 303 | 56 | 68% | 46% |
| Budapest | 293 | 49 | 73% | 36% |
| Long Beach | 199 | 60 | 97% | 74% |
| Switzerland | 123 | 56 | 92% | 93% |

## Method

- **Features:** the 8 measurements available in all four hospitals: age, sex, chest pain type, resting blood pressure, resting ECG, maximum heart rate, angina during exercise and ST depression.
- **Models:** logistic regression, random forest and k-nearest neighbours.
- **Inside Cleveland:** 10-fold cross-validation, repeated 10 times.
- **Other hospitals:** models are trained on all Cleveland patients and tested on patients they have never seen.
- **Missing values** are filled using Cleveland patients only.

## Results

ROC AUC with its 95% interval. A value of 0.5 is random guessing and 1 is a perfect ranking.

| Model | Cleveland (cross-validation) | Budapest | Long Beach | Switzerland |
|---|---|---|---|---|
| Logistic regression | 0.88 (0.84–0.91) | 0.87 (0.82–0.92) | 0.73 (0.65–0.81) | 0.75 (0.59–0.90) |
| Random forest | 0.87 (0.83–0.91) | 0.89 (0.85–0.93) | 0.73 (0.65–0.81) | 0.80 (0.64–0.97) |
| k-nearest neighbours | 0.86 (0.82–0.90) | 0.88 (0.83–0.92) | 0.70 (0.62–0.79) | 0.80 (0.62–0.97) |

![ROC AUC of each model in each hospital](results/figures/auc_by_hospital.png)

- **The models transfer well to Budapest,** with the same quality as in Cleveland.
- **They rank patients less well in Long Beach.** Patients there are older, almost all men, and more than a quarter have no exercise test results.
- **Switzerland is uncertain,** because only 8 of its 123 patients have no disease.
- **Probabilities need adjusting to each hospital.** In Switzerland, logistic regression predicts disease for 70% of patients on average, while 93% have it.
- **The three models perform alike,** so the simplest one, logistic regression, is a good choice.
- With all 13 measurements, available only in Cleveland, the AUC rises from 0.86–0.88 to 0.89–0.91.

## Which factors matter?

Odds ratios from the logistic regression on Cleveland patients, other factors equal:

| Factor | Odds ratio (95% interval) |
|---|---|
| No chest pain, compared with typical angina | 10.8 (3.3–35.6) |
| Male | 6.0 (2.8–12.8) |
| Angina during exercise | 2.2 (1.1–4.7) |
| 1 mm more ST depression | 2.0 (1.4–2.8) |
| 10 beats per minute higher maximum heart rate | 0.80 (0.67–0.96) |

The result for chest pain reflects who was sent for this examination: patients without pain may have had other warning signs. It does not mean that lack of pain is a risk.

## Run it

```r
install.packages(c("ggplot2", "randomForest", "class", "pROC", "testthat"))
```

```bash
Rscript tests/test_pipeline.R
Rscript analysis.R
```

## Structure

```
data/                 patients from the four hospitals
R/data.R              cleaning and missing values
R/models.R            the three models, cross-validation and scoring
analysis.R            runs the analysis, tables and figure
tests/                checks on data and models
results/              tables and figure
```

This is a study project on data from the 1980s and is not meant for medical use.

## Credits

Based on coursework for the M.Sc. in Data Science at the University of Catania, partly with Anahita Esfandiaryfard.

Data: A. Janosi, W. Steinbrunn, M. Pfisterer, R. Detrano, *Heart Disease*, UCI Machine Learning Repository, 1989, [doi:10.24432/C52P4X](https://doi.org/10.24432/C52P4X), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). File prepared from the [ucidata](https://github.com/coatless/ucidata) R package.
