# TestCompass

<img src="inst/app/www/testcompass.svg" align="right" width="96" alt="TestCompass logo" />

[Türkçe](README.tr.md)

**TestCompass** guides undergraduate and graduate students through hypothesis testing. It reads the data, checks the assumptions, suggests a parametric or nonparametric test, runs it, and reports the result with an effect size and an APA-style sentence. Every step explains *why* a decision was made, so students learn the reasoning while getting results they can use in a thesis or assignment.

The whole interface and all output are available in English (default) and Turkish.

## Installation

```r
# install.packages("remotes")
remotes::install_github("emresaglamci0/Test_Compass")
```

Requires R 4.4.0 or later.

## Windows installer

Students on Windows can use a ready-made installer that bundles R, so nothing else needs to be installed. Download `TestCompass-Setup-0.3.exe` from the link your instructor shares (for example Google Drive), (Google Drive warns that it cannot scan files over 100 MB: click "Download anyway"; Edge or Chrome may say the file is not commonly downloaded: choose "Keep", then "Keep anyway"), run it (if Windows SmartScreen warns, click "More info", then "Run anyway"), choose the language, and open the app from the desktop icon (the first start takes 20-30 seconds; do not click again); closing its window stops it. Step-by-step notes (Turkish and English) are in [`installer/Windows-Kurulum.txt`](installer/Windows-Kurulum.txt); Mac users see [`installer/Mac-Kurulum.txt`](installer/Mac-Kurulum.txt).

## Shiny app

```r
testcompass::run_app()            # English
testcompass::run_app(lang = "tr") # Turkish
```

Open `testcompass.Rproj` and run the root `app.R` to use the local project in RStudio. On Windows, double-click **TestCompass.vbs** to open it in a separate Edge window.

The sidebar follows the analysis workflow. Use the top toolbar to change the language or to switch between Light, Academic and Dark themes.

The app is a four-step wizard:

1. **Data**: load an Excel (.xlsx/.xls), CSV, SPSS (.sav) or .dat file. Rows are cases and columns are variables. Separator, decimal mark and encoding are detected automatically, including Turkish CSV files saved by Excel. SPSS value labels are kept.
2. **Design**: choose one sample, two samples or three or more samples. You answer whether the observations are independent, and whether the measurements are paired or independent.
3. **Assumptions**: the app assesses normality and shows a histogram with an optional normal curve. For independent groups it also runs Levene's test and suggests an answer, but you make the final choice about equal variances.
4. **Result**: the suggested test with its reasons, the test statistic, p value, effect size, post-hoc comparisons, an APA sentence, and a plain-language explanation.


## Association analyses

Choose **Chi-square test of independence** on the Study design screen and select two categorical variables. The report includes observed frequencies and Cramér's V. Sparse expected counts use a Monte Carlo p-value. After a significant overall result, the category comparisons identify combinations observed more or less often than expected using Fisher's exact tests with Holm-adjusted p-values.

Choose **Correlation** for two numeric or ordered variables. Automatic selection suggests Pearson when both numeric distributions meet the ±1 rule and Spearman otherwise. Use the scatterplot to check the shape of the relationship and assess outliers. You can also choose the method directly. Both analyses support Word reports and PNG figures.

Choose **Regression** for a numeric outcome and one or more numeric predictors (simple or multiple linear regression). You decide whether linearity (RESET test and residual plot), independence of errors (Durbin-Watson, suggested range 1.5 to 2.5), equal variances (Breusch-Pagan) and, for multiple regression, multicollinearity (VIF < 10) are met. Residual normality is checked automatically with the ±1 rule. If any assumption is not met, the analysis stops. The report shows the coefficients, R² and adjusted R², and Cohen's f² as the effect size.

From the R console, use `run_chisq(x, y)`, `run_correlation(x, y)` or `run_regression()`.

## How decisions are made

**Normality.** The data are treated as normal when skewness and excess kurtosis are both within **±1**. The app also reports Shapiro-Wilk, Kolmogorov-Smirnov and Lilliefors tests, with notes that depend on sample size. When a test disagrees with the ±1 rule, the app explains why that can happen. Normality is checked:

- per group, for independent groups;
- on the differences, for paired data;
- per measurement, for repeated measures.

**Independence.** If you answer that the observations are not independent, the analysis stops and the app explains why.

**Test map**

| Situation | Parametric | Nonparametric | Post-hoc |
|---|---|---|---|
| One sample vs μ₀ | One-sample t | Wilcoxon signed-rank | — |
| Two independent groups | Student t / Welch t | Mann-Whitney U | — |
| Two paired measurements | Paired t | Wilcoxon signed-rank | — |
| 3+ independent groups | ANOVA / Welch ANOVA | Kruskal-Wallis | Tukey / Games-Howell; Dunn (Holm) |
| 3+ repeated measurements | Repeated-measures ANOVA (Greenhouse-Geisser if needed) | Friedman | Bonferroni pairwise |

Effect sizes are Cohen's d, r, η², ε², partial η² and Kendall's W. Post-hoc tests run only when the overall test is significant. All numbers follow R's default settings.

## Console use

Every step is also a plain R function, which is useful for reproducible thesis scripts:

```r
library(testcompass)

d   <- PlantGrowth                      # or read_data("data.xlsx")
nrm <- check_normality(d$weight, d$group)
lev <- check_variance(d$weight, d$group)
s   <- suggest_test("k", independent_obs = TRUE, paired = FALSE,
                    normality = nrm, equal_var = lev$equal_suggested)
s$test                                  # "anova"
r   <- run_test(s$test, y = d$weight, group = d$group)
r$apa                                   # "F(2, 27) = 4.85, p = .016, η² = 0.26"
```

Pass `lang = "tr"` to any function to get Turkish output.

## License

MIT © Emre Sağlamcı
