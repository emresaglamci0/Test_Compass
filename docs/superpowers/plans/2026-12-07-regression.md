# Linear Regression and Kurtosis Label Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add simple and multiple linear regression with student-decided assumptions (residual normality automatic, ±1), and change the Turkish normality label "fazla basıklık" to "basıklık".

**Architecture:** New core file `R/regression.R` with `check_regression()` (diagnostics + suggestions, never prompts) and `run_regression()` (student decisions as arguments; stops or returns a `tc_result`). Shiny gets a fourth analysis kind `"reg"` that only collects inputs and calls these functions. Word/PNG export gets a regression branch.

**Tech Stack:** R ≥ 4.4, `stats::lm`, `car` (ncvTest, vif), `nortest` via existing `check_normality()`, shiny, officer/flextable, testthat 3e.

**Spec:** `docs/superpowers/specs/2026-12-07-regression-design.md`

## Global Constraints

- Core first, Shiny thin: no statistics in `inst/app/app.R`; core functions never prompt.
- Every user-facing string via `inst/i18n/messages.csv` (`key,en,tr`), both columns filled.
- Normality decision rule stays ±1 only (skewness and kurtosis, G1/G2 from `skew_kurt()`).
- No new dependency (DESCRIPTION Imports unchanged).
- R defaults are the numeric reference (`summary(lm())`, `car`).
- Any assumption decided as not met → analysis stops, no estimates shown.
- Run R by full path: `D:/R-4.6.1/bin/Rscript.exe`; put code with `~`/`<-` in a script file.
- Project is not a git repository: skip commit steps (user initialises git later).

## Review Focus

1. Missing values in outcome or any predictor → listwise deletion, `n_dropped` reported (test in Task 3).
2. A constant predictor or two perfectly collinear predictors → translated error, not a crash or NA rows (test in Task 3).
3. Too few rows for the number of predictors (n < k + 3) → translated error (test in Task 3).
4. Non-numeric outcome/predictor (factor, character) → translated error (test in Task 3).
5. Student picks the outcome also as a predictor in the app → translated validation message (test in Task 5).

---

### Task 1: Turkish kurtosis label

**Files:**
- Modify: `inst/i18n/messages.csv` (rows `nrm_group_normal`, `nrm_group_not_normal`, `col_kurtosis`, `modern_normality_note`; `tr` column only)
- Test: `tests/testthat/test-i18n.R`

- [ ] **Step 1: Write the failing test** in `test-i18n.R`

```r
test_that("Turkish normality text says basıklık, not fazla basıklık", {
  keys <- c("nrm_group_normal", "nrm_group_not_normal", "col_kurtosis", "modern_normality_note")
  tr_text <- vapply(keys, function(k) testcompass:::i18n_table()$tr[match(k, testcompass:::i18n_table()$key)], "")
  expect_false(any(grepl("fazla bas", tr_text, ignore.case = TRUE)))
  expect_true(all(grepl("bas\u0131kl\u0131k", tr_text, ignore.case = TRUE)))
  expect_equal(tr("col_kurtosis", "en"), "Excess kurtosis")
})
```

- [ ] **Step 2: Run, expect FAIL** — `D:/R-4.6.1/bin/Rscript.exe -e "devtools::test(filter = 'i18n')"`
- [ ] **Step 3: Edit the 4 `tr` cells:** "fazla basıklık" → "basıklık", "Fazla basıklık" → "Basıklık". English untouched.
- [ ] **Step 4: Run, expect PASS** (same command).

### Task 2: f² effect-size type

**Files:**
- Modify: `R/i18n.R:52-64` (`interpret_effect`)
- Test: `tests/testthat/test-i18n.R`

**Interfaces:** Produces `interpret_effect(value, type = c("d", "r", "eta2", "w", "f2"))`; `"f2"` cut-offs `c(0.02, 0.15, 0.35)`.

- [ ] **Step 1: Failing test**

```r
test_that("f2 magnitudes use Cohen's .02/.15/.35", {
  expect_equal(interpret_effect(0.01, "f2"), "effect_negligible")
  expect_equal(interpret_effect(0.02, "f2"), "effect_small")
  expect_equal(interpret_effect(0.20, "f2"), "effect_medium")
  expect_equal(interpret_effect(0.35, "f2"), "effect_large")
})
```

- [ ] **Step 2: Run, expect FAIL** ("'arg' should be one of").
- [ ] **Step 3: Add `"f2"` to the type choices and `f2 = c(0.02, 0.15, 0.35)` to the `switch`; update the roxygen `@param type` line.**
- [ ] **Step 4: Run, expect PASS.**

### Task 3: `check_regression()`

**Files:**
- Create: `R/regression.R`
- Modify: `inst/i18n/messages.csv` (new keys below)
- Test: `tests/testthat/test-regression.R`

**Interfaces:**
- Consumes: `check_normality(x, group = NULL, lang)`, `tr()`, `fmt_num()`, `fmt_p()`.
- Produces: `check_regression(y, x, alpha = 0.05, lang = "en")` → object of class `tc_regression_check`, a list:
  - `fit`: the `lm` object (complete cases; formula `y ~ <predictor names>` on a data frame named `.y` + predictors)
  - `data`: data frame of complete cases (outcome column `.y`, then predictors)
  - `predictors`: character vector of predictor names; `multiple`: `length(predictors) > 1`
  - `n`, `n_dropped` (integers)
  - `reset`: `list(F, df1, df2, p, suggested)`; `suggested = p >= alpha`
  - `dw`: `list(statistic, suggested)`; `suggested = statistic >= 1.5 && statistic <= 2.5`
  - `bp`: `list(chisq, df, p, suggested)`; `suggested = p >= alpha`
  - `vif`: named numeric (NULL when one predictor); `vif_suggested`: `all(vif < 10)` or NULL
  - `normality`: `tc_normality` from `check_normality(residuals(fit), lang = lang)`
  - `notes`: character, one translated suggestion sentence per diagnostic (+ `n_dropped` note when > 0)
  - `lang`

Rules:
- `y` numeric; `x` a data frame (a numeric vector is accepted and wrapped as one column named `"x"`); every column numeric; else `stop(tr("err_reg_types", lang))`.
- Listwise deletion over `y` and all `x` columns (`is.finite`).
- `n < ncol(x) + 3` → `stop(tr("err_reg_too_few", lang, ncol(x) + 3))`.
- `y` constant, or any `NA` in `coef(fit)` (constant/aliased predictor) → `stop(tr("err_reg_singular", lang))`.
- RESET: `anova(fit, update(fit, . ~ . + I(fitted(fit)^2) + I(fitted(fit)^3)))` — take F, Df, Res.Df, Pr(>F) of row 2. Build the augmented model on `data` with a `.fit` column to avoid environment lookups.
- DW: `sum(diff(e)^2) / sum(e^2)` with `e <- residuals(fit)` (same statistic as `car::durbinWatsonTest()$dw`, but without its bootstrap p, which consumes the RNG).
- BP: `car::ncvTest(fit)` → `ChiSquare`, `Df`, `p`.
- VIF: `car::vif(fit)` only when `multiple`.

New message keys (write student-friendly `en` and `tr`; placeholders as shown):
`err_reg_types`, `err_reg_too_few` (%d), `err_reg_singular`,
`reg_reset_ok` / `reg_reset_bad` (%s F, %s p), `reg_dw_ok` / `reg_dw_bad` (%s DW),
`reg_bp_ok` / `reg_bp_bad` (%s χ², %s p), `reg_vif_ok` / `reg_vif_bad` (%s max VIF),
`reg_normality_ok` / `reg_normality_bad` (residuals pass/fail ±1; the analysis stops if they fail),
`reg_dw_order_note` (DW uses rows in file order).

- [ ] **Step 1: Write failing tests** in `test-regression.R`

```r
test_that("check_regression diagnostics match R references (multiple)", {
  d <- mtcars
  chk <- check_regression(d$mpg, d[c("wt", "hp")])
  ref <- lm(mpg ~ wt + hp, d)
  expect_s3_class(chk, "tc_regression_check")
  expect_true(chk$multiple)
  expect_equal(unname(coef(chk$fit)), unname(coef(ref)))
  expect_equal(chk$dw$statistic, unname(car::durbinWatsonTest(ref)$dw))
  bp <- car::ncvTest(ref)
  expect_equal(chk$bp$p, bp$p); expect_equal(chk$bp$chisq, bp$ChiSquare)
  expect_equal(unname(chk$vif), unname(car::vif(ref)))
  f <- fitted(ref); aug <- lm(mpg ~ wt + hp + I(f^2) + I(f^3), d)
  expect_equal(chk$reset$p, anova(ref, aug)[2, "Pr(>F)"])
  expect_equal(chk$normality$table$n, 32)
})

test_that("simple regression has no VIF", {
  chk <- check_regression(trees$Volume, trees["Girth"])
  expect_false(chk$multiple); expect_null(chk$vif); expect_null(chk$vif_suggested)
})

test_that("check_regression handles bad input with translated errors", {
  d <- data.frame(y = c(1, 2, NA, 4, 5, 7, 8), a = c(1, 3, 2, NA, 5, 4, 6))
  expect_equal(check_regression(d$y, d["a"])$n_dropped, 2L)
  expect_error(check_regression(1:6 + 0, data.frame(a = 1:6, b = 2 * (1:6))), tr("err_reg_singular", "en"), fixed = TRUE)
  expect_error(check_regression(c(1, 2, 3, 5), data.frame(a = c(1, 2, 4, 3), b = c(2, 1, 1, 2))),
               tr("err_reg_too_few", "en", 5L), fixed = TRUE)
  expect_error(check_regression(iris$Sepal.Length, iris["Species"], lang = "tr"),
               tr("err_reg_types", "tr"), fixed = TRUE)
})

test_that("check_regression does not touch the random seed", {
  withr::local_seed(1); before <- .Random.seed
  check_regression(mtcars$mpg, mtcars[c("wt", "hp")])
  expect_identical(.Random.seed, before)
})
```

- [ ] **Step 2: Run, expect FAIL** — `D:/R-4.6.1/bin/Rscript.exe -e "devtools::test(filter = 'regression')"`
- [ ] **Step 3: Implement `check_regression()` in `R/regression.R`** with roxygen (`@export`), add the keys to `messages.csv`, run `devtools::document()` so NAMESPACE exports it.
- [ ] **Step 4: Run, expect PASS.**

### Task 4: `run_regression()`

**Files:**
- Modify: `R/regression.R`, `inst/i18n/messages.csv`
- Test: `tests/testthat/test-regression.R`

**Interfaces:**
- Consumes: `check_regression()` (Task 3), `new_tc_result()` (`R/run_test.R`), `interpret_effect(, "f2")` (Task 2).
- Produces: `run_regression(y, x, independent_obs, linear, independent_errors, equal_var, no_multicollinearity = NULL, alpha = 0.05, lang = "en")`
  - Each decision must be a single non-NA logical, else `stop(tr("err_flag", lang, name))`; `no_multicollinearity` required (same error) only when `x` has 2+ columns, ignored otherwise.
  - `alpha` must be in (0, 1) (reuse the check in `association_alpha()` style).
  - `independent_obs = FALSE` → returns `list(test = "none", reasons = tr("stop_not_independent", lang), check = NULL)` without computing anything.
  - Otherwise computes `check_regression()`; collects one reason per `FALSE` decision (`reg_stop_linear`, `reg_stop_errors`, `reg_stop_equal_var`, `reg_stop_vif`) plus `reg_stop_normality` when `!check$normality$all_normal`. Any reason → `list(test = "none", reasons = reasons, check = check)`.
  - All met → `new_tc_result(test = if multiple "reg_multiple" else "reg_simple", statistic = c(F = F), df = c(df1, df2), p, effect = list(name = "f\u00b2", value = R2 / (1 - R2), magnitude_key = interpret_effect(f2, "f2")), apa, alpha, n_dropped = check$n_dropped, lang = lang)`, then add `$regression = list(check = check, model = list(F, df1, df2, p, r2, adj_r2), coefficients = data.frame(term, B, SE, beta, t, p))`.
  - `beta` = `B * sd(x_j) / sd(y)` on complete cases; `NA` for the intercept.
  - APA: `"R² = .42, F(2, 29) = 69.21, p < .001"` built with `fmt_num(r2, 2, lang)` (English drops the leading zero as `fmt_p` does), `fmt_num(F, 2, lang)`, `fmt_p()`.
  - Explanation: keep `new_tc_result`'s `expl_sig`/`expl_nonsig` text.

New keys: `test_reg_simple`, `test_reg_multiple`, `reg_stop_linear`, `reg_stop_errors`, `reg_stop_equal_var`, `reg_stop_vif`, `reg_stop_normality`, `reg_col_term`, `reg_col_b`, `reg_col_se`, `reg_col_beta`, `reg_intercept`, `reg_r2`, `reg_adj_r2`, `reg_coefficients`, `reg_diagnostics`, `reg_col_check`, `reg_col_value`, `reg_col_suggestion`, `reg_met`, `reg_not_met`.

- [ ] **Step 1: Failing tests**

```r
yes4 <- list(independent_obs = TRUE, linear = TRUE, independent_errors = TRUE, equal_var = TRUE)

test_that("run_regression matches summary(lm()) and reports f2", {
  r <- do.call(run_regression, c(list(trees$Volume, trees[c("Girth", "Height")]), yes4,
                                no_multicollinearity = TRUE))
  s <- summary(lm(Volume ~ Girth + Height, trees))
  expect_s3_class(r, "tc_result")
  expect_equal(unname(r$statistic), unname(s$fstatistic[1]))
  expect_equal(unname(r$df), unname(s$fstatistic[2:3]))
  expect_equal(r$regression$model$r2, s$r.squared)
  expect_equal(r$regression$model$adj_r2, s$adj.r.squared)
  expect_equal(r$regression$coefficients$B, unname(s$coefficients[, 1]))
  expect_equal(r$regression$coefficients$p, unname(s$coefficients[, 4]))
  expect_equal(r$effect$value, s$r.squared / (1 - s$r.squared))
  expect_equal(r$regression$coefficients$beta[2],
               unname(coef(lm(scale(Volume) ~ scale(Girth) + scale(Height), trees))[2]))
  expect_match(r$apa, "F(2, 28)", fixed = TRUE)
})

test_that("each 'not met' decision stops with its reason", {
  x <- trees[c("Girth", "Height")]
  for (arg in c("linear", "independent_errors", "equal_var", "no_multicollinearity")) {
    a <- c(yes4, no_multicollinearity = TRUE); a[[arg]] <- FALSE
    r <- do.call(run_regression, c(list(trees$Volume, x), a))
    expect_equal(r$test, "none")
    expect_length(r$reasons, 1)
  }
  r <- do.call(run_regression, c(list(trees$Volume, x), modifyList(yes4, list(independent_obs = FALSE)),
                                no_multicollinearity = TRUE))
  expect_equal(r$reasons, tr("stop_not_independent", "en"))
})

test_that("residual normality outside ±1 stops automatically", {
  set.seed(2); x <- 1:60; y <- x + c(rexp(57, 0.2), 80, 90, 100)
  r <- do.call(run_regression, c(list(y, data.frame(x = x)), yes4))
  expect_equal(r$test, "none")
  expect_true(tr("reg_stop_normality", "en") %in% r$reasons)
})

test_that("simple regression ignores no_multicollinearity; multiple requires it", {
  expect_s3_class(do.call(run_regression, c(list(trees$Volume, trees["Girth"]), yes4)), "tc_result")
  expect_error(do.call(run_regression, c(list(trees$Volume, trees[c("Girth", "Height")]), yes4)),
               tr("err_flag", "en", "no_multicollinearity"), fixed = TRUE)
})
```

Note: if `trees$Volume ~ Girth (+ Height)` residuals fail ±1, swap to a data set whose residuals pass (check with `skew_kurt(residuals(...))` first) and keep the same assertions.

- [ ] **Step 2: Run, expect FAIL.**
- [ ] **Step 3: Implement `run_regression()`** (roxygen `@export`), add keys, `devtools::document()`.
- [ ] **Step 4: Run, expect PASS** — then the whole suite: `D:/R-4.6.1/bin/Rscript.exe -e "devtools::test()"`.

### Task 5: Tables, plot, Word report

**Files:**
- Modify: `R/regression.R` (helpers), `R/report.R` (`write_analysis_report` branch)
- Test: `tests/testthat/test-report.R`

**Interfaces:**
- Produces (internal, not exported):
  - `regression_tables(check, result = NULL, lang)` → `list(diagnostics = data.frame(check, value, suggestion), coefficients = data.frame(...) or NULL)`; columns named with `reg_col_*` keys; suggestion column `reg_met`/`reg_not_met`; values formatted with `fmt_num`/`fmt_p`; VIF row only for multiple (max VIF).
  - `draw_regression_plot(check, palette = "color", lang)` → residuals vs fitted scatter with `abline(h = 0)` and a `lowess` line; colours as in `draw_association_plot`; axis/title keys `reg_plot_x`, `reg_plot_y`, `reg_plot_title` (new).
  - `write_regression_png(file, check, palette, lang)` (8 × 5 in, 300 dpi, like `write_association_png`).
  - `write_analysis_report(...)`: when `!is.null(result$regression)` write design (test name, independence note, variables, dropped), assumptions (diagnostics table, residual normality table reusing the existing moments/tests table code, check notes), result section (existing `result_section()`), coefficients table, figure; then return like the association branch. `prep` carries `variable_labels` (outcome first).

- [ ] **Step 1: Failing test** in `test-report.R`

```r
test_that("regression Word report and tables are produced", {
  args <- list(trees$Volume, trees[c("Girth", "Height")], independent_obs = TRUE, linear = TRUE,
               independent_errors = TRUE, equal_var = TRUE, no_multicollinearity = TRUE, lang = "tr")
  r <- do.call(run_regression, args)
  tabs <- testcompass:::regression_tables(r$regression$check, r, "tr")
  expect_equal(nrow(tabs$coefficients), 3)
  expect_true(any(grepl("VIF", tabs$diagnostics[[1]])))
  f <- withr::local_tempfile(fileext = ".docx")
  testcompass:::write_analysis_report(f, r, prep = list(variable_labels = c("Volume", "Girth", "Height")),
                                      source_name = "trees", lang = "tr")
  expect_gt(file.size(f), 10000)
  txt <- officer::docx_summary(officer::read_docx(f))$text
  expect_true(any(grepl(tr("reg_coefficients", "tr"), txt, fixed = TRUE)))
})
```

- [ ] **Step 2: Run, expect FAIL** — `devtools::test(filter = 'report')`.
- [ ] **Step 3: Implement the helpers and the report branch; add the 3 plot keys.**
- [ ] **Step 4: Run, expect PASS.**

### Task 6: Shiny "Regression" analysis kind

**Files:**
- Modify: `inst/app/app.R`, `inst/i18n/messages.csv`
- Test: `tests/testthat/test-app.R`

**Interfaces:** Consumes `check_regression()`, `run_regression()`, `regression_tables()`, `draw_regression_plot()`, `write_regression_png()`, `write_analysis_report()`.

UI decisions:
- `analysis_kind` gets a 4th choice `"reg"` (label key `analysis_reg`). Replace the condition `association <- "input.analysis_kind != 'compare'"` with `"input.analysis_kind == 'chisq' || input.analysis_kind == 'cor'"`, and in the server replace every `analysis_kind() != "compare"` test that means "association" with `analysis_kind() %in% c("chisq", "cor")`; add explicit `"reg"` branches.
- Design page (reg): `selectInput("reg_y")` numeric columns, `selectInput("reg_x", multiple = TRUE)` numeric columns; hint key `reg_vars_hint`; independence question/help/stop text keys `ui_reg_indep_q`, `ui_reg_indep_help` (stop reuses `stop_not_independent`).
- Assumptions page (reg): one card `reg_diagnostics` with the diagnostics table, `yes_no()` inputs `reg_linear`, `reg_errors`, `reg_equal_var`, and `reg_vif` (shown only for 2+ predictors) with question keys `ui_reg_linear_q`, `ui_reg_errors_q`, `ui_reg_equal_var_q`, `ui_reg_vif_q`; preselect each from its `suggested` value only when the suggestion changes (same pattern as `last_suggested` for Levene). Residual normality card: same columns as `nrm_table` built from `reg_check()$normality` (extract the existing table builder into a local function `normality_table(nr, l)` and use it for both). Plot: `plotOutput("reg_plot")` via `draw_regression_plot()`.
- Result page (reg): `result_table` works unchanged; add a `reg_coefficients` card (`tableOutput("reg_coef")`); `suggest_ui` shows the test name and the check notes. If `run_regression()` returns `test == "none"`, `result()` fails validation with the reasons joined by a space, and `step_error(3)` returns that message so the wizard does not advance.
- Exports: `result_png` → `write_regression_png()`; `report_docx` → `write_analysis_report(file, r, prep = list(variable_labels = c(input$reg_y, input$reg_x)), alpha, source_name, lang, palette)`.
- Reactives: `reg_inputs()` (validate outcome chosen, ≥1 predictor, outcome not among predictors → key `reg_need_vars`), `reg_check()` = `safe(check_regression(...))`, `reg_fit()` = `safe(run_regression(..., independent_obs = yes("indep"), linear = yes("reg_linear"), ...))`.

- [ ] **Step 1: Failing tests** in `test-app.R` (use existing `csv_of()`)

```r
test_that("regression: student decisions drive stop vs result", {
  file <- csv_of(trees)
  f <- summary(lm(Volume ~ Girth + Height, trees))$fstatistic
  p_ref <- unname(pf(f[1], f[2], f[3], lower.tail = FALSE))
  shiny::testServer(shiny::shinyAppDir(app_dir()), {
    session$setInputs(file = file, analysis_kind = "reg", indep = "yes", reg_y = "Volume",
                      reg_x = c("Girth", "Height"), reg_linear = "yes", reg_errors = "yes",
                      reg_equal_var = "yes", reg_vif = "yes", alpha = 0.05)
    expect_equal(result()$p, p_ref)
    expect_match(output$reg_coef, "Girth", fixed = TRUE)
    session$setInputs(reg_equal_var = "no")
    expect_error(result(), tr("reg_stop_equal_var", "en"), fixed = TRUE)
  })
})

test_that("regression: outcome chosen as predictor gives a translated message", {
  file <- csv_of(trees)
  shiny::testServer(shiny::shinyAppDir(app_dir()), {
    session$setInputs(lang = "tr", file = file, analysis_kind = "reg", indep = "yes",
                      reg_y = "Volume", reg_x = c("Volume"))
    expect_error(reg_inputs(), tr("reg_need_vars", "tr"), fixed = TRUE)
  })
})

test_that("existing analysis kinds still work after adding regression", {
  file <- csv_of(mtcars[c("mpg", "wt")])
  shiny::testServer(shiny::shinyAppDir(app_dir()), {
    session$setInputs(file = file, analysis_kind = "cor", indep = "yes", assoc_x = "mpg", assoc_y = "wt")
    expect_equal(result()$p, cor.test(mtcars$mpg, mtcars$wt)$p.value)
  })
})
```

- [ ] **Step 2: Run, expect FAIL** — `devtools::test(filter = 'app')`.
- [ ] **Step 3: Implement the UI and server changes; add the UI keys.**
- [ ] **Step 4: Run, expect PASS**, then the full suite.
- [ ] **Step 5: Manual check:** `D:/R-4.6.1/bin/Rscript.exe -e "testcompass::run_app()"` after `devtools::install()`: run trees (Volume ~ Girth + Height) in both languages, switch one decision to "no" and see the stop message, download Word and PNG.

### Task 7: Docs and full check

**Files:**
- Modify: `docs/superpowers/specs/2026-11-19-testcompass-design.md` (§2: remove "regression" from non-goals, add a line pointing to the regression spec), `CLAUDE.md` (normality line: add "on residuals (regression, automatic ±1)"; Levene line: add that regression assumptions other than residual normality are also student decisions), `DESCRIPTION` (Description mentions simple and multiple linear regression), `README.md` and `README.tr.md` (one short regression paragraph each, same place as the correlation text).

- [ ] **Step 1: Edit the files above.**
- [ ] **Step 2: Full check** — `D:/R-4.6.1/bin/Rscript.exe -e "devtools::check()"`; expected `0 errors | 0 warnings` (notes allowed only if they existed before; compare with a run before Task 1).
