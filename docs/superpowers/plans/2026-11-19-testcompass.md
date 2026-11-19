# testcompass Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** An R package plus a Shiny app that read a student's data, check assumptions, suggest a parametric or nonparametric test, then run it and report the result with an effect size, in English or Turkish.

**Architecture:** Plain, tested R functions in `R/` hold all the statistics and the decision logic. The Shiny app in `inst/app/app.R` (started with `run_app()`) only collects answers and calls those functions. Every user-facing string comes from `inst/i18n/messages.csv` through `tr()`.

**Tech Stack:** R 4.6.1 (`D:/R-4.6.1/bin/Rscript.exe`), roxygen2, testthat 3e, readxl, haven, nortest, rstatix (+car), shiny.

**Spec:** `docs/superpowers/specs/2026-11-19-testcompass-design.md`. Read it first. `CLAUDE.md` holds the project rules.

## Global Constraints

- Normality decision: skewness (G1) AND excess kurtosis (G2) both within [-1, +1] → normal. No other cut-off.
- R defaults are the numeric reference, not SPSS. Levene = `car::leveneTest` default (median-centred).
- Core functions never prompt (no `readline()`/`menu()`); user answers are arguments.
- Every user-facing string goes through `tr(key, lang, ...)`. Every key has both `en` and `tr`. Default `lang = "en"`.
- Numbers in text go through `fmt_num()`/`fmt_p()`: Turkish uses a decimal comma, English a point.
- α = 0.05 and `alternative = "two.sided"` are the defaults; both can be changed through arguments.
- Missing values: listwise deletion per analysis; the number of dropped cases is reported.
- Post-hoc tests run only when the omnibus p < α.
- No CRAN. MIT license. `devtools::check()` must report 0 errors and 0 warnings.
- Run R code from script files (inline `-e` quoting breaks in this shell). Commits: not a git repo yet. Skip the commit steps until the user runs `git init`.

## Review Focus

1. A group with n < 3, or a constant variable: Shapiro-Wilk returns NA with a translated reason. No crash. (Task 3)
2. A Turkish CSV with `;` separators and `,` decimals: numbers are read as numeric, not character. (Task 2)
3. Two-sample analysis with a grouping variable that does not have exactly 2 levels after removing NAs: a translated error. (Task 6)
4. A non-numeric dependent variable, or one with NAs: a translated error, or listwise deletion with the `n_dropped` count. (Tasks 3 and 6)
5. n > 5000: Shapiro-Wilk is reported as not applicable, and the other tests and the ±1 decision still run. (Task 3)

---

### Task 1: Package skeleton + i18n + number formatting

**Files:**
- Create: `DESCRIPTION`, `LICENSE`, `LICENSE.md`, `NAMESPACE` (roxygen), `R/testcompass-package.R`, `R/i18n.R`, `inst/i18n/messages.csv`, `tests/testthat.R`, `tests/testthat/test-i18n.R`, `.Rbuildignore` (ignore `docs`, `CLAUDE.md`)

**Interfaces:**
- Produces: `tr(key: chr, lang = "en", ...) -> chr` (runs `sprintf` with `...`); `fmt_num(x: num, digits = 2, lang = "en") -> chr`; `fmt_p(p: num, lang = "en") -> chr`, which returns `"= .031"` / `"< .001"` in en and `"= 0,031"` / `"< 0,001"` in tr; `interpret_effect(value: num, type = c("d","r","eta2","w")) -> chr key` (`"effect_negligible"|"effect_small"|"effect_medium"|"effect_large"`).
- Interpretation thresholds, on the absolute value: d 0.2/0.5/0.8, r 0.1/0.3/0.5, eta2 0.01/0.06/0.14, w 0.1/0.3/0.5.

- [ ] **Step 1: Create the skeleton.** Run `usethis::create_package(".")` and `usethis::use_mit_license()`. Set `Imports: readxl, haven, nortest, rstatix, car, shiny, graphics, stats, utils` and `Suggests: testthat (>= 3.0.0)`. Run `usethis::use_testthat(3)`.
- [ ] **Step 2: Write the failing tests** in `test-i18n.R`:

```r
test_that("tr returns language and fills placeholders", {
  expect_equal(tr("app_title", "en"), "testcompass")
  expect_equal(tr("n_dropped", "tr", 3), "Eksik değer nedeniyle 3 gözlem çıkarıldı.")
  expect_error(tr("no_such_key"), "no_such_key")
})
test_that("every key has en and tr", {
  m <- utils::read.csv(system.file("i18n/messages.csv", package = "testcompass"), encoding = "UTF-8")
  expect_false(any(m$en == "" | m$tr == ""))
})
test_that("number formatting follows language", {
  expect_equal(fmt_num(1.234, 2, "tr"), "1,23")
  expect_equal(fmt_p(0.0312, "en"), "= .031")
  expect_equal(fmt_p(0.0004, "tr"), "< 0,001")
  expect_equal(interpret_effect(0.55, "d"), "effect_medium")
  expect_equal(interpret_effect(-0.9, "d"), "effect_large")
})
```

- [ ] **Step 3: Run the tests to verify they fail.** Run `devtools::test(filter = "i18n")`. Expected: FAIL, `could not find function "tr"`.
- [ ] **Step 4: Implement `R/i18n.R`.** Read the CSV once with `fileEncoding = "UTF-8"` and cache it in a package environment. Seed `messages.csv` with `app_title`, `n_dropped` ("%d observations removed due to missing values." / "Eksik değer nedeniyle %d gözlem çıkarıldı.") and the four `effect_*` keys. Later tasks add their own keys.
- [ ] **Step 5: Run the tests to verify they pass.** Run `devtools::test(filter = "i18n")`. Expected: PASS.
- [ ] **Step 6: Commit.** `feat: package skeleton, i18n and number formatting`

### Task 2: read_data()

**Files:** Create `R/read_data.R` and `tests/testthat/test-read_data.R`.

**Interfaces:**
- Produces: `read_data(path: chr, sheet = 1, sep = NULL, dec = ".", header = TRUE, lang = "en") -> data.frame`. Type is chosen by extension: xlsx/xls → `readxl::read_excel`; csv → `read.csv` (when `sep = NULL`, use `;` if the first line contains `;` and otherwise `,`); sav → `haven::read_sav`, then `haven::as_factor(levels = "labels")` on labelled columns and `haven::zap_labels` on the rest; dat → `read.table` (`sep = ""` when NULL). Any other extension → `stop(tr("err_file_type", lang, ext))`.

- [ ] **Step 1: Write the failing tests**, using files written with `withr::local_tempfile()` (add `withr` to Suggests):
  - `"reads Turkish CSV"`: write `"grup;puan\nA;1,5\nB;2,5\n"`, then `read_data(f, dec = ",")` → `is.numeric(d$puan)` and `d$puan == c(1.5, 2.5)`. (Review Focus 2)
  - `"reads dat whitespace"`: write `"g y\nA 1\nB 2\n"` → 2 rows, `y` numeric.
  - `"reads xlsx"`: `read_data(readxl::readxl_example("datasets.xlsx"))` → `nrow == 150`.
  - `"sav keeps value labels"`: `haven::write_sav(data.frame(g = haven::labelled(c(1,2), c(Female = 1, Male = 2)), y = c(3,4)), f)` → `levels(d$g) == c("Female","Male")`.
  - `"unknown extension errors"`: `expect_error(read_data("x.txt"), "txt")`.
- [ ] **Step 2: Run the tests to verify they fail.** Run `devtools::test(filter = "read_data")`. Expected: FAIL.
- [ ] **Step 3: Implement `read_data()`** as in the Interfaces block. Return a plain `data.frame`, not a tibble.
- [ ] **Step 4: Run the tests to verify they pass.** Expected: PASS.
- [ ] **Step 5: Commit.** `feat: read_data for xlsx/csv/sav/dat`

### Task 3: Normality — check_normality() and plot_histogram()

**Files:** Create `R/normality.R`, `R/plots.R` and `tests/testthat/test-normality.R`.

**Interfaces:**
- Produces: `skew_kurt(x: num) -> c(skewness = G1, kurtosis = G2)` (bias-corrected, excess).
- Produces: `check_normality(x: num, group = NULL, lang = "en") -> tc_normality`. This is a list with:
  - `table`: a data.frame with one row per group, columns `group, n, skewness, kurtosis, sw_p, ks_p, lillie_p, normal`;
  - `all_normal`: lgl;
  - `n_dropped`: int;
  - `notes`: a chr vector of translated sentences, covering the ±1 decision per group, the sample-size commentary from spec §6 (thresholds n < 30, n < 50, n ≥ 50, n ≥ 300), and a note whenever a test with p < .05 disagrees with the ±1 decision.
- Produces: a `print.tc_normality()` method.
- Produces: `plot_histogram(x: num, normal_curve = TRUE, main = NULL, lang = "en")`. It uses base graphics: `hist(freq = FALSE)` plus `curve(dnorm(x, mean, sd), add = TRUE)`, and invisibly returns the `hist` object.
- KS = `ks.test(x, "pnorm", mean(x), sd(x))`, with warnings suppressed. Lillie = `nortest::lillie.test` (needs n ≥ 5, otherwise NA). SW applies only to 3 ≤ n ≤ 5000; otherwise NA, with a note key `sw_not_applicable`.

- [ ] **Step 1: Write the failing tests:**

```r
test_that("G1/G2 match hand-computed values", {
  expect_equal(unname(skew_kurt(c(2,4,4,5,7,9,15))), c(1.3568, 1.8910), tolerance = 1e-4)
})
test_that("±1 rule decides", {
  set.seed(1); r <- check_normality(rnorm(100))
  expect_true(r$all_normal)
  r2 <- check_normality(c(2,4,4,5,7,9,15)); expect_false(r2$all_normal)  # G1 1.36 > 1
})
test_that("per group, with NA dropped", {
  r <- check_normality(c(PlantGrowth$weight, NA), c(as.character(PlantGrowth$group), "ctrl"))
  expect_equal(nrow(r$table), 3); expect_equal(r$n_dropped, 1)
  expect_equal(r$table$sw_p[1], shapiro.test(PlantGrowth$weight[1:10])$p.value)
})
test_that("edge cases do not crash", {                       # Review Focus 1, 4, 5
  expect_true(is.na(check_normality(c(1, 2))$table$sw_p))
  expect_true(is.na(check_normality(rep(5, 10))$table$sw_p))
  set.seed(2); big <- check_normality(rnorm(6000))
  expect_true(is.na(big$table$sw_p)); expect_false(is.na(big$table$lillie_p))
  expect_error(check_normality(c("a", "b", "c")), class = "error")
})
test_that("histogram draws", {
  pdf(NULL); on.exit(dev.off()); expect_s3_class(plot_histogram(rnorm(50)), "histogram")
})
```

- [ ] **Step 2: Run the tests to verify they fail.** Run `devtools::test(filter = "normality")`. Expected: FAIL.
- [ ] **Step 3: Implement the functions** listed in the Interfaces block. A constant variable gives NA for skewness, kurtosis and every test p, sets `normal = FALSE`, and adds the note key `constant_variable`. Add all new keys to `messages.csv` in both languages.
- [ ] **Step 4: Run the tests to verify they pass.** Expected: PASS.
- [ ] **Step 5: Commit.** `feat: normality assessment and histogram`

### Task 4: check_variance() and suggest_test()

**Files:** Create `R/variance.R`, `R/suggest.R`, `tests/testthat/test-variance.R` and `tests/testthat/test-suggest.R`.

**Interfaces:**
- Produces: `check_variance(y: num, group, alpha = 0.05, lang = "en") -> list(F, df1, df2, p, equal_suggested: lgl, note: chr)`, using `car::leveneTest(y ~ factor(group))`.
- Produces: `suggest_test(design = c("one","two","k"), independent_obs: lgl, paired = FALSE, normality: tc_normality, equal_var = NULL, lang = "en") -> list(test: chr, parametric: lgl, reasons: chr)`.
- Test ids, used by Tasks 5–7 and the app: `"none"`, `"t_one"`, `"wilcox_one"`, `"t_student"`, `"t_welch"`, `"mann_whitney"`, `"t_paired"`, `"wilcox_paired"`, `"anova"`, `"welch_anova"`, `"kruskal"`, `"rm_anova"`, `"friedman"`.
- Rules:
  - `independent_obs = FALSE` → `"none"`, with the reason `stop_not_independent`.
  - When `normality$all_normal` is TRUE, the test is parametric. Otherwise the test is nonparametric, with the reason key `suggest_nonparametric` ("Assumptions not met — use the nonparametric test …").
  - On the independent parametric path, `equal_var` is required (`stop(tr("err_need_equal_var"))` if NULL): TRUE → student/anova, FALSE → welch.
  - The nonparametric path ignores `equal_var`.
  - The parametric reason key is `suggest_parametric`, which names the test.

- [ ] **Step 1: Write the failing tests.**
  - `check_variance(PlantGrowth$weight, PlantGrowth$group)$p` equals `0.3412`, tolerance 1e-4, and `equal_suggested` is TRUE.
  - A table-driven test covers every row of the spec §8 map plus `"none"`. Build `tc_normality` stubs as `structure(list(all_normal = TRUE), class = "tc_normality")`. Check, for example:
    - `suggest_test("two", TRUE, FALSE, norm_ok, equal_var = FALSE)$test == "t_welch"`;
    - `suggest_test("k", TRUE, TRUE, norm_bad)$test == "friedman"`;
    - `suggest_test("one", FALSE, normality = norm_ok)$test == "none"`;
    - `expect_error(suggest_test("k", TRUE, FALSE, norm_ok))`.
- [ ] **Step 2: Run the tests to verify they fail.** Expected: FAIL.
- [ ] **Step 3: Implement both functions** as in the Interfaces block, and add the new message keys in both languages.
- [ ] **Step 4: Run the tests to verify they pass.** Expected: PASS.
- [ ] **Step 5: Commit.** `feat: Levene check and test suggestion`

### Task 5: run_test() core + one-sample and two-sample tests

**Files:** Create `R/run_test.R`, `R/tests_two.R` and `tests/testthat/test-run_two.R`.

**Interfaces:**
- Produces: `run_test(test: chr, y = NULL, group = NULL, measures = NULL, mu = 0, alpha = 0.05, alternative = "two.sided", lang = "en") -> tc_result`, which dispatches on `test` to internal functions.
- Inputs by design:
  - one-sample: `y`;
  - independent: `y` + `group`;
  - paired/repeated: `measures`, a data.frame with one column per measurement.
- `tc_result` is a list with:
  - `test`, `statistic` (named num), `df` (num or NULL), `p`;
  - `effect = list(name, value, magnitude_key)`;
  - `posthoc` (data.frame or NULL), `n_dropped`;
  - `apa` (chr), `explanation` (chr).
- Produces: a `print.tc_result()` method.
- Effect sizes:
  - t tests: `rstatix::cohens_d` (paired → `paired = TRUE`; one-sample → `mu`);
  - Wilcoxon / Mann-Whitney: `rstatix::wilcox_effsize`.
- APA keys, with values filled through `fmt_num`/`fmt_p`:
  - `apa_t`: "t(%s) = %s, p %s, d = %s";
  - `apa_wilcox`: "W = %s, p %s, r = %s".

- [ ] **Step 1: Write the failing tests:**

```r
test_that("two-sample results equal base R", {
  r <- run_test("t_student", y = sleep$extra, group = sleep$group)
  expect_equal(r$p, t.test(extra ~ group, sleep, var.equal = TRUE)$p.value)
  expect_equal(r$effect$value, -0.8322, tolerance = 1e-4)
  expect_equal(run_test("t_welch", y = sleep$extra, group = sleep$group)$p, t.test(extra ~ group, sleep)$p.value)
  expect_equal(run_test("mann_whitney", y = sleep$extra, group = sleep$group)$p,
               suppressWarnings(wilcox.test(extra ~ group, sleep))$p.value)
})
test_that("paired and one-sample equal base R", {
  m <- data.frame(a = sleep$extra[1:10], b = sleep$extra[11:20])
  expect_equal(run_test("t_paired", measures = m)$p, t.test(m$a, m$b, paired = TRUE)$p.value)
  expect_equal(run_test("t_one", y = sleep$extra, mu = 1)$p, t.test(sleep$extra, mu = 1)$p.value)
})
test_that("bad group levels error", {                         # Review Focus 3
  expect_error(run_test("t_student", y = PlantGrowth$weight, group = PlantGrowth$group), "2")
})
test_that("APA text in Turkish uses comma", {
  expect_match(run_test("t_student", y = sleep$extra, group = sleep$group, lang = "tr")$apa, ",")
})
```

- [ ] **Step 2: Run the tests to verify they fail.** Expected: FAIL.
- [ ] **Step 3: Implement `run_test()` dispatch and the seven tests** (`t_one`, `wilcox_one`, `t_student`, `t_welch`, `mann_whitney`, `t_paired`, `wilcox_paired`). Use base `t.test`/`wilcox.test` with R defaults. Drop rows with NA listwise and record `n_dropped`. When `group` does not have exactly 2 levels after removing NAs, call `stop(tr("err_two_levels", lang, k))`.
- [ ] **Step 4: Run the tests to verify they pass.** Expected: PASS.
- [ ] **Step 5: Commit.** `feat: one- and two-sample tests with effect sizes`

### Task 6: k-sample independent tests + post-hoc

**Files:** Create `R/tests_k.R` and `tests/testthat/test-run_k.R`.

**Interfaces:**
- Consumes: the `run_test()` dispatch and `tc_result` from Task 5.
- Adds these tests:
  - `anova`: `aov`; effect = eta² via `rstatix::eta_squared`; post-hoc = `rstatix::tukey_hsd`.
  - `welch_anova`: `oneway.test(var.equal = FALSE)`; effect = eta² from `aov`; post-hoc = `rstatix::games_howell_test`.
  - `kruskal`: `kruskal.test`; effect = `rstatix::kruskal_effsize` (ε²); post-hoc = `rstatix::dunn_test(p.adjust.method = "holm")`.
- `group` must have at least 3 levels; otherwise `err_k_levels`.

- [ ] **Step 1: Write the failing tests:**
  - `run_test("welch_anova", y = PlantGrowth$weight, group = PlantGrowth$group)$p` equals `0.0174` (tolerance 1e-4), and its `posthoc` is not NULL.
  - The `anova` p equals `summary(aov(weight ~ group, PlantGrowth))[[1]][1, 5]`.
  - The `kruskal` effect value equals `0.2218` (tolerance 1e-4).
  - The post-hoc is NULL when p ≥ α: take `y = rnorm(30)` with `set.seed(3)` and 3 groups, and first check that p > .05 for that seed.
- [ ] **Step 2: Run the tests to verify they fail.** Expected: FAIL.
- [ ] **Step 3: Implement the three tests** with the APA keys `apa_f` ("F(%s, %s) = %s, p %s, η² = %s") and `apa_kw` ("H(%s) = %s, p %s, ε² = %s").
- [ ] **Step 4: Run the tests to verify they pass.** Expected: PASS.
- [ ] **Step 5: Commit.** `feat: k-sample independent tests and post-hoc`

### Task 7: Repeated measures — rm_anova and friedman

**Files:** Create `R/tests_rm.R` and `tests/testthat/test-run_rm.R`.

**Interfaces:**
- Consumes: `measures`, a data.frame with ≥ 3 columns (wide format).
- Reshape the data to long format internally (`id`, `time`, `value`).
- `rm_anova`: `rstatix::anova_test(dv = value, wid = id, within = time, effect.size = "pes")`. Report Mauchly's test. If Mauchly p < .05, use the Greenhouse-Geisser-corrected df and p (`rstatix::get_anova_table(correction = "auto")`) and add the note `sphericity_corrected`. Post-hoc = `rstatix::pairwise_t_test(paired = TRUE, p.adjust.method = "bonferroni")`.
- `friedman`: `rstatix::friedman_test`; effect = `rstatix::friedman_effsize` (Kendall's W); post-hoc = `rstatix::pairwise_wilcox_test(paired = TRUE, p.adjust.method = "bonferroni")`.

- [ ] **Step 1: Write the failing tests.** Build fixed data with `set.seed(4)`: `m <- data.frame(t1 = rnorm(15, 10), t2 = rnorm(15, 11), t3 = rnorm(15, 12))`.
  - `friedman` p equals `friedman.test(as.matrix(m))$p.value`.
  - `rm_anova` p equals the p from `rstatix::get_anova_table(rstatix::anova_test(...), correction = "auto")` on the same long data.
  - Fewer than 3 columns → error `err_k_levels`.
- [ ] **Step 2: Run the tests to verify they fail.** Expected: FAIL.
- [ ] **Step 3: Implement both tests**, with APA keys reusing `apa_f` and adding `apa_friedman` ("χ²(%s) = %s, p %s, W = %s").
- [ ] **Step 4: Run the tests to verify they pass.** Expected: PASS.
- [ ] **Step 5: Commit.** `feat: repeated-measures ANOVA and Friedman`

### Task 8: Shiny app + run_app()

**Files:** Create `R/run_app.R`, `inst/app/app.R` and `tests/testthat/test-app.R`.

**Interfaces:**
- Consumes: `read_data`, `check_normality`, `plot_histogram`, `check_variance`, `suggest_test`, `run_test` and `tr`.
- Produces: `run_app(lang = "en")`, which calls `shiny::runApp(system.file("app", package = "testcompass"), launch.browser = TRUE)` and passes `lang` through `shiny::shinyOptions`.
- The app has a language selector (en/tr) in the header, and every label comes from `tr()`. It runs as a wizard (`tabsetPanel(type = "hidden")` with Back/Next buttons):
  1. **Data:** `fileInput` (xlsx/xls/csv/sav/dat), plus sheet / sep / dec inputs, shown only for the relevant file types, and a preview table.
  2. **Design:** analysis type (one / two / k); a yes/no radio for "observations independent?", explained in plain language; paired vs independent; variable selection (dependent + group, or measure columns, or one column + μ₀).
  3. **Assumptions:** the normality table and notes, a histogram per group with a "normal curve" checkbox, and the Levene result with its suggestion plus an "Equal variances?" yes/no radio (only on the independent parametric path), preselected from `equal_suggested`.
  4. **Result:** the suggested test with its reasons (on the nonparametric path, the "use the nonparametric test" message is shown prominently), the result table, the effect size and its magnitude, the post-hoc table, the APA sentence, and the explanation.
- When independence = No, the app stops at step 2 with the `stop_not_independent` explanation.

- [ ] **Step 1: Write the failing test.** In `test-app.R`, use `shiny::testServer(shiny::shinyAppDir(system.file("app", package = "testcompass")), { ... })`. Set the inputs for a two-sample independent run on `sleep`, written to a temp CSV and supplied through `session$setInputs`. Expect the reactive that holds the suggestion to return `"t_student"` or `"t_welch"`, and the result's `p` to equal the base `t.test` p.
- [ ] **Step 2: Run the test to verify it fails.** Expected: FAIL.
- [ ] **Step 3: Implement the app** as described in the Interfaces block. The server code calls only core functions and contains no statistics.
- [ ] **Step 4: Run the test to verify it passes,** then run `run_app()` by hand. Expected: PASS. Then click through each test id once in each language to check by eye.
- [ ] **Step 5: Run `devtools::document()` and `devtools::check()`.** Expected: 0 errors, 0 warnings.
- [ ] **Step 6: Commit.** `feat: Shiny wizard app`

---

Out of this plan: the .exe packaging (R-Portable + Inno Setup). The spec defers it until this plan is done, so it gets its own plan.
