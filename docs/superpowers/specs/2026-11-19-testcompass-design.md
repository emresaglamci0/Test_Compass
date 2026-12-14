# testcompass — Design

Date: 2026-11-19
Status: draft, awaiting approval

## 1. Intent and why

`testcompass` is an R package with a Shiny app for undergraduate and graduate students.
It takes a student from raw data to a correct hypothesis test:

1. read the data,
2. check the assumptions (normality, independence, and where needed paired/independent and equal variances),
3. say whether the data can be treated as normal and therefore whether to use a parametric or nonparametric test,
4. run the suggested test and report it with an effect size.

Two goals, equally important:

- **Teaching:** at every step the student sees *why* a decision was made, in plain language.
- **Doing:** thesis and homework analyses come out fast and correct, ready to report.

Interface and all output are bilingual, English (default) and Turkish.
Later the Shiny app is packaged as a simple Windows .exe.

## 2. Goals, non-goals, anti-goals

**Goals**
- Read Excel (.xlsx/.xls), CSV, SPSS (.sav) and .dat files laid out as classic rows = cases, columns = variables.
- Normality assessment with skewness/kurtosis (±1 rule), Shapiro-Wilk, Kolmogorov-Smirnov, Lilliefors,
  sample-size-aware commentary, histogram with optional normal curve, and a plain recommendation.
- Ask the user about independence of observations, paired vs independent design and equal variances.
- One-sample, two-sample and k-sample tests with their nonparametric counterparts, effect sizes and post-hoc tests.
- Every core function usable from the R console as well as from the Shiny app.
- English and Turkish for every user-facing string.

**Non-goals (v1)**
- Correlation, chi-square, ANCOVA, two-way/mixed ANOVA, multilevel models.
- Update: simple and multiple linear regression were added later; see `docs/superpowers/specs/2026-12-07-regression-design.md`.
- Downloadable Word/PDF reports (results are shown on screen and can be copied).
- Data editing, recoding or missing-value imputation inside the app.
- Running in the browser without R (shinylive/webR) — may be tried later.

**Anti-goals (would be a failure even if it works)**
- Recommending a test without showing the student the reason.
- Numbers that disagree with R for the same data and settings. **R (base R and the chosen packages, with their
  default settings) is the reference**, not SPSS. Where SPSS would differ (e.g. exact vs asymptotic p in
  Mann-Whitney/Wilcoxon, Levene centring), the app follows R and may add a one-line note.
- A "black box" decision the student cannot override where the design says the student decides.

## 3. Constraints

- Target audience is students: the normality rule is **only** ±1 for skewness and excess kurtosis. No other cut-offs.
- Core logic must be testable without Shiny; core functions never prompt (no `readline()`/`menu()`).
- Default language English; Turkish selectable.
- Dependencies kept small because they will be bundled into the .exe.
- Developer machine: Windows; R is installed but not on PATH.
- Distribution: GitHub (install with `remotes::install_github()`) and the Windows .exe. **No CRAN release**, so a
  clean `R CMD check` is wanted but CRAN-specific extras (vignettes, CRAN review) are not required.
- Not yet a git repository; the user will initialise it later.

## 4. Approaches considered

| Approach | Trade-off | Decision |
|---|---|---|
| **A. Core package + thin Shiny layer** | All statistics in plain, tested R functions; app calls them. Console use for reproducible thesis scripts. First screen comes a few days later. | **Chosen** — serves both teaching and correct analysis; testable; clean base for the .exe. |
| B. Shiny-only app | Fastest first demo, but no console use, hard to test, translations scattered in UI code. | Rejected |
| C. Browser-only (shinylive/webR) | No R install needed, but package availability in webR (SPSS reading, post-hoc) uncertain, slow start, file-size limits. | Rejected for now; can be tried on top of A later. |

.exe packaging (decided later, after A works): portable R (R-Portable) + the package, bundled with Inno Setup;
a desktop icon starts the app and opens the browser.

## 5. Data input

Supported formats and readers:

| Format | Reader | Notes |
|---|---|---|
| .xlsx / .xls | `readxl::read_excel()` | user picks the sheet |
| .csv | `utils::read.csv()` | user can set separator (`,` `;` tab) and decimal mark (`.` `,`); Turkish CSVs often use `;` and `,` |
| .sav | `haven::read_sav()` | value labels kept (1 = Female → "Female") via `haven::as_factor()` for grouping variables |
| .dat | `utils::read.table()` | whitespace/tab separated by default; user can change separator and decimal mark; header on by default |

Layout is always rows = cases, columns = variables:

- **Independent groups:** one grouping column + one dependent (numeric) column.
- **Paired / repeated:** each measurement in its own column (2 columns → paired, 3+ → repeated).
- **One sample:** one numeric column + a test value μ₀ typed by the user.

Missing values: dropped listwise per analysis; the number of dropped cases is reported.
Non-numeric dependent variable → clear error message, no analysis.

## 6. Normality assessment

Computed for each group / difference / measurement column as described in §7.

Reported values:
- n
- Skewness and **excess** kurtosis, bias-corrected (the same G1/G2 formulas SPSS uses), so normal = 0.
- Shapiro-Wilk (`shapiro.test`, valid for 3 ≤ n ≤ 5000; outside that range shown as "not applicable" with the reason).
- Kolmogorov-Smirnov against a normal with mean and SD estimated from the data (`ks.test`), shown with a note that
  it is too lenient when parameters are estimated.
- Lilliefors (`nortest::lillie.test`), the corrected version of KS.
- Histogram, optional normal curve with the sample mean and SD (base R graphics).

**Decision rule:** skewness and excess kurtosis both within [−1, +1] → "can be treated as normal"; otherwise
"not normal → use the nonparametric test".

**Sample-size commentary** (explanation only, does not override the ±1 decision):
- n < 30: small sample, tests have low power — passing a test does not prove normality; look at the histogram.
- n < 50: Shapiro-Wilk is the most informative test.
- n ≥ 50: Lilliefors / KS are also commonly reported.
- Large n (≥ 300): tests flag tiny, unimportant deviations as significant; rely on ±1 and the histogram.
- When a test disagrees with the ±1 decision, the app says so and explains why it can happen.

## 7. Questions asked to the user and the decision flow

The Shiny app asks; the console functions take the answers as arguments.

1. **Analysis type:** one sample / two samples / more than two samples.
2. **Independence of observations** (each case is a different, unrelated participant/unit; one participant does not
   affect another): yes / no.
   If **no** → the app stops, explains that these tests require independent observations, and suggests designs that
   handle dependence (e.g. multilevel models, outside the scope). No test is run.
3. **For two or more samples: paired/repeated or independent?**
   Answered by the layout too (grouping column vs measurement columns), but asked explicitly so the student learns it.
4. **Normality** — computed (§6), with the recommendation shown. The student can see it but the parametric/nonparametric
   choice follows the ±1 rule.
5. **Equal variances** (independent two-sample and k-sample, parametric path only): Levene's test is computed and shown
   with a suggestion ("p = 0.03 → variances look unequal"); the **student makes the final choice**.

Where normality is checked:
- one sample → the variable;
- independent groups → each group separately; all groups must pass for the parametric path;
- paired → the differences;
- repeated → each measurement column; all must pass.

## 8. Test map

| Situation | Parametric | Nonparametric | Effect size | Post-hoc |
|---|---|---|---|---|
| One sample vs μ₀ | One-sample t | Wilcoxon signed-rank | Cohen's d / r | — |
| Two independent groups | Student t (equal var) / Welch t (unequal) | Mann-Whitney U | Cohen's d / r | — |
| Two paired measurements | Paired t | Wilcoxon signed-rank | Cohen's d (d_z) / r | — |
| 3+ independent groups | One-way ANOVA (equal var) / Welch ANOVA (unequal) | Kruskal-Wallis | η² (ω² optional) / ε² | Tukey HSD / Games-Howell; Dunn (Bonferroni-Holm) |
| 3+ repeated measurements | Repeated-measures ANOVA (Mauchly; Greenhouse-Geisser if sphericity violated) | Friedman | partial η² / Kendall's W | paired t with Bonferroni / Wilcoxon with Bonferroni |

Defaults: α = 0.05, two-sided; both changeable as function arguments and in the app.
Post-hoc only runs when the omnibus test is significant.

## 9. Output

For each analysis, in the chosen language:
- assumption summary (what was checked, result, decision, and why),
- test result table (statistic, df, p, effect size and its interpretation: small/medium/large),
- an APA-style sentence the student can adapt for a thesis,
- a short "what this means" explanation.

## 10. Package structure (proposed)

```
testcompass/
  DESCRIPTION, NAMESPACE, LICENSE
  R/
    read_data.R        # read_data(path, ...) for xlsx/csv/sav/dat
    normality.R        # check_normality(x, group = NULL, lang)
    variance.R         # check_variance(x, group, lang)  (Levene)
    suggest.R          # suggest_test(design, independent, paired, normal, equal_var, lang)
    run_tests.R        # run_test(...) dispatching to each test + effect size + post-hoc
    plots.R            # plot_histogram(x, normal_curve = TRUE)
    i18n.R             # tr(key, lang, ...) reading inst/i18n/messages.csv
    run_app.R          # run_app()
  inst/
    app/app.R          # Shiny UI/server, only calls core functions
    i18n/messages.csv  # key,en,tr
  tests/testthat/
  docs/superpowers/specs/
```

## 11. Dependencies (proposed)

- `readxl`, `haven` — file reading.
- `nortest` — Lilliefors.
- `rstatix` — Levene, Games-Howell, Dunn, effect sizes, repeated-measures ANOVA with Mauchly/GG correction.
  (Pulls in `car`, `dplyr` etc.; acceptable to avoid re-implementing tested statistics.)
- `shiny` — app.
- `testthat` (Suggests) — tests.

## 12. Decided by the user

- Core package + thin Shiny layer (approach A); .exe later.
- Name: `testcompass`.
- Normality rule: ±1 only for skewness/kurtosis.
- Shapiro-Wilk, KS **and** Lilliefors reported.
- Independence, paired/independent and equal variances are asked to the user.
- Effect sizes included.
- Reference for all numbers: R defaults (not SPSS). Test suite checks against base R / package output.
- Distribution: GitHub + .exe, no CRAN.
- File formats: Excel, CSV, SPSS, .dat; classic rows = cases, columns = variables.
- Bilingual EN/TR, default EN.
- Audience: both learning and fast, correct thesis/homework analyses.

## 13. My calls (open to correction)

- Skewness and excess kurtosis use the bias-corrected G1/G2 formulas (the usual textbook/SPSS ones; base R has no
  built-in, so implemented in a few lines and tested against hand-computed values).
- Levene's test with R's default (`car::leveneTest`, centred on the median = Brown-Forsythe), shown as a suggestion;
  student decides.
- Mann-Whitney / Wilcoxon use R's defaults (exact p for small n without ties, continuity correction otherwise);
  r = Z/√N computed from the normal approximation.
- KS is reported as `ks.test` gives it, with the note that it is too lenient; Lilliefors is reported separately.
- License: MIT.
- Independence = "no" stops the analysis with an explanation.
- Repeated-measures sphericity handled automatically (Mauchly + Greenhouse-Geisser), not asked.
- Repeated-measures normality checked per measurement column.
- Nonparametric path does not ask the equal-variance question.
- Post-hoc only after a significant omnibus test.
- Listwise deletion per analysis, with the count reported.
- No Word/PDF export, no Q-Q plot in v1.
- The normal/non-normal decision is computed internally from the ±1 rule; `suggest_test()` takes the
  normality result, not a user-supplied `normal = TRUE/FALSE`. No override in v1.
- Levene is computed with the median-centred default; the `rstatix` dependency stays (§11).
- Number formatting follows the language: Turkish output uses a decimal comma ("p = 0,03"), English a decimal point.
  All numbers in result strings go through one formatting helper.

## 14. Left to the builder

- Exact Shiny layout (wizard-style steps are suggested: Data → Design → Assumptions → Result).
- Wording of explanations in both languages (must stay student-friendly).
- Test data sets and reference values for the test suite.
