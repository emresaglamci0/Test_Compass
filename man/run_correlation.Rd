\name{run_correlation}
\alias{run_correlation}
\title{Test Correlation Between Two Variables}
\usage{
run_correlation(x, y, method = c("auto", "pearson", "spearman"),
  alpha = 0.05, lang = "en")
}
\arguments{
\item{x, y}{Equal-length numeric vectors or ordered factors.}
\item{method}{\code{"auto"}, \code{"pearson"} or \code{"spearman"}.}
\item{alpha}{Significance level and complement of the Pearson confidence level.}
\item{lang}{Result language, either \code{"en"} or \code{"tr"}.}
}
\value{
A \code{tc_result} with the correlation coefficient and an association component that records the method, sample size, distribution checks and Pearson confidence interval when available.
}
\description{
Tests for correlation after removing incomplete pairs. Automatic selection uses Spearman for ordered variables or if either numeric variable falls outside the package's marginal normality rule. It otherwise suggests Pearson.
}
\details{
The two values in each pair are measured on the same unit. The standard tests assume independence between observation pairs. Pearson targets linear association. Spearman targets monotonic association. Inspect a scatterplot and the analysis context before interpreting the result. For numeric variables the method can be selected explicitly.
}
