# TestCompass

R package that guides undergraduate and graduate students through hypothesis testing:
read data -> check assumptions -> suggest parametric or nonparametric test -> run it -> report with effect size.
Two goals at once: students learn the reasoning, and thesis/homework analyses are fast and correct.

Design: `docs/superpowers/specs/2026-11-19-testcompass-design.md` (read it before changing behavior).

## Architecture (do not break)

- **Core first, Shiny thin.** All statistics and decision logic live in plain R functions under `R/`.
  The Shiny app (`inst/app/`, started with `run_app()`) only collects input and calls core functions.
  Never put statistical logic in Shiny server code.
- **Core functions never prompt.** Assumptions the user must answer (independence, paired/independent,
  equal variances) are function arguments. The Shiny app asks the questions; console users pass arguments.
- **Bilingual.** Every user-facing string goes through the translation table `inst/i18n/messages.csv`
  (`key,en,tr`). Default language is English (`lang = "en"`), Turkish is `lang = "tr"`.
  No hard-coded user-facing text in R code. Add both `en` and `tr` for every new key.

## Fixed statistical decisions

- Normality decision rule: skewness AND excess kurtosis both within [-1, +1] -> "can be treated as normal" (also on residuals in regression, automatic ±1).
  Only ±1 is used (target audience is students); do not add other cut-offs.
- Normality tests are reported alongside with explanations: Shapiro-Wilk, Kolmogorov-Smirnov, Lilliefors.
- Normality is checked per group (independent groups), on differences (paired), per measurement (repeated).
- Levene's test is computed and shown as a suggestion; the user makes the final equal-variance decision. Regression assumptions other than residual normality (linearity, independence, equal variances, multicollinearity) are also student decisions.
- Every test result includes an effect size.

## Conventions

- Package name `testcompass`, functions in snake_case (`check_normality()`, `suggest_test()`, `run_test()`).
- Tests with testthat in `tests/testthat/`. R (base R and package defaults) is the numeric reference, not SPSS.
- Distribution: GitHub + Windows .exe. No CRAN release.
- Keep dependencies small; justify each new one.

## Commands

R 4.6.1 is not on PATH on this machine; call it by full path: `D:/R-4.6.1/bin/Rscript.exe`.
Put R code with `~` or `<-` in a script file and run that; inline `-e` quoting breaks in this shell.

- Run tests: `Rscript -e "devtools::test()"`
- Full check: `Rscript -e "devtools::check()"`
- Run app: `Rscript -e "testcompass::run_app()"`
