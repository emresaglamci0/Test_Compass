\name{run_chisq}
\alias{run_chisq}
\title{Test Independence of Two Categorical Variables}
\usage{
run_chisq(x, y, alpha = 0.05, lang = "en")
}
\arguments{
\item{x, y}{Equal-length categorical vectors. Factors, character labels, logical values and numeric category codes are accepted.}
\item{alpha}{Significance level.}
\item{lang}{Result language, either \code{"en"} or \code{"tr"}.}
}
\value{
A \code{tc_result} with Cramer's V, observed and expected counts, the p-value method and optional cell comparisons.
}
\description{
Computes Pearson's chi-square statistic without a continuity correction after removing incomplete observations.
}
\details{
When an expected count is below one or more than 20 percent of expected counts are below five, the p-value uses 19,999 fixed-margin Monte Carlo samples with a reproducible seed. A significant overall test triggers two-sided Fisher exact tests of category combinations against the remaining categories, with Holm correction across unique contrasts. The result includes the direction of the difference from the expected count.
}
