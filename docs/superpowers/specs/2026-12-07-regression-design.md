# testcompass — Linear regression and kurtosis label

Date: 2026-12-07
Status: approved 2026-12-07
Extends: `2026-11-19-testcompass-design.md` (regression moves from non-goal to goal; nothing else there changes)

## 1. Intent and why

Two updates:

1. **Kurtosis label (Turkish only).** In the normality output the Turkish text says "fazla basıklık";
   it should say "basıklık". The value (bias-corrected G2, normal = 0) and the ±1 rule do not change.
   English text stays "excess kurtosis".
2. **Linear regression.** Students can run simple linear regression (one predictor) and multiple linear
   regression (two or more predictors), with the regression assumptions checked. Output looks like the
   other tests: assumption summary, result tables, effect size, APA sentence, short explanation.

## 2. Goals, non-goals, anti-goals

**Goals**
- Simple and multiple linear regression (OLS, `stats::lm`), numeric outcome, numeric predictors.
- Every assumption shown with its diagnostic and a suggestion; the student decides each one
  (except normality of residuals, see §4).
- Any assumption decided as "not met" stops the analysis with the reason. No result is shown.
- EN and TR for every new string.

**Non-goals**
- Logistic, polynomial, hierarchical/stepwise regression, interactions, categorical predictors
  (dummy coding), robust standard errors, outlier removal, prediction for new data.

**Anti-goals**
- Showing regression results when the student said an assumption is not met.
- Statistical logic inside the Shiny server.
- Numbers that differ from `stats::lm` / `car` defaults.

## 3. Constraints

- Core first, Shiny thin; core functions never prompt (CLAUDE.md).
- Normality rule stays ±1 only (CLAUDE.md).
- No new dependency: `stats`, `car` and `nortest` are already imported.

## 4. Assumptions and decisions

| Assumption | Diagnostic shown (suggestion) | Who decides | Not met → |
|---|---|---|---|
| Independence of observations | Explanation text | Student | Stop |
| Linearity | Residuals-vs-fitted plot + Ramsey RESET p (suggest "met" if p ≥ α) | Student | Stop |
| Independence of errors | Durbin-Watson statistic (suggest "met" if 1.5 ≤ DW ≤ 2.5) | Student | Stop |
| Homoscedasticity | Residuals-vs-fitted plot + Breusch-Pagan p (suggest "met" if p ≥ α) | Student | Stop |
| No multicollinearity (multiple only) | VIF per predictor (suggest "met" if all VIF < 10) | Student | Stop |
| Normality of residuals | Skewness/kurtosis ±1 + Shapiro-Wilk, KS, Lilliefors, histogram (existing `check_normality()`) | **Automatic, ±1** | Stop |

Diagnostics:
- RESET: base R, `anova(fit, update(fit, . ~ . + I(fitted^2) + I(fitted^3)))` (powers 2 and 3, the usual default).
- Durbin-Watson: `car::durbinWatsonTest()` statistic (rows taken in file order; the explanation says so).
- Breusch-Pagan: `car::ncvTest()` (score test on fitted values).
- VIF: `car::vif()`.

## 5. Approaches

| Approach | Trade-off | Decision |
|---|---|---|
| **A. Separate analysis kind, like correlation/chi-square** | New `R/regression.R`; app gets "Regression" next to Compare / Chi-square / Correlation. Follows how association analyses were added. | **Chosen** |
| B. Inside `suggest_test()` / `run_test()` | Their `y/group/measures` signature cannot take several predictors; would need a breaking change. | Rejected |
| C. Separate app tab | Splits the sidebar workflow; departs from the existing pattern. | Rejected |

## 6. Core API (`R/regression.R`)

- `check_regression(y, x, alpha = 0.05, lang = "en")`
  `y` numeric vector, `x` data frame of one or more numeric predictors. Listwise deletion, count reported.
  Returns diagnostics and a suggestion per assumption, plus `check_normality()` on the residuals.
  Never prompts.
- `run_regression(y, x, independent_obs, linear, independent_errors, equal_var, no_multicollinearity = NULL,
  alpha = 0.05, lang = "en")`
  Student decisions are logical arguments (`no_multicollinearity` required only with 2+ predictors).
  If any decision is `FALSE`, or residuals fail ±1 → returns the stop reasons, no estimates.
  Otherwise returns a `tc_result` (via `new_tc_result()`) with:
  - model: F, df1, df2, p, R², adjusted R²;
  - coefficients table: B, SE, standardised β, t, p (intercept row without β);
  - effect size: Cohen's f² = R² / (1 − R²), magnitude via `interpret_effect(type = "f2")`
    with cut-offs 0.02 / 0.15 / 0.35 (new type);
  - APA sentence, e.g. "R² = .42, F(2, 47) = 17.03, p < .001";
  - explanation (existing `expl_sig` / `expl_nonsig` pattern).

## 7. Shiny

- New analysis kind "Regression": pick one numeric outcome and one or more numeric predictors.
- Assumption step: shows each diagnostic with its suggestion and a yes/no input per assumption;
  normality of residuals is shown as a computed result, not asked.
- Result step: same layout as other tests. Copy/download behaviour follows the correlation result.

## 8. Kurtosis label

Change only the `tr` column of `col_kurtosis`, `nrm_group_normal`, `nrm_group_not_normal`,
`modern_normality_note` in `inst/i18n/messages.csv`: "fazla basıklık" → "basıklık". README unchanged.

## 9. Tests

- `test-regression.R`: coefficients, R², F, p equal `summary(lm())`; DW, BP, VIF equal `car`;
  RESET equals the `anova()` comparison; each `FALSE` decision stops; residual ±1 failure stops;
  simple regression asks no VIF decision.
- `test-i18n.R` already checks every key has `en` and `tr`.

## 10. My calls (open to correction)

- Predictors numeric only.
- f² as the effect size; R² and adjusted R² also shown.
- RESET with powers 2–3; DW band 1.5–2.5; VIF cut-off 10.
- One `run_regression()` for both simple and multiple (number of columns in `x` decides).
- Design spec §2 updated: regression moved out of non-goals.

## 11. Left to the builder

- Exact wording of explanations in both languages (student-friendly).
- Test data sets (e.g. `mtcars`, `datasets::trees`) and the Shiny layout details.
