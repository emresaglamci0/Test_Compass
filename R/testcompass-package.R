#' @keywords internal
"_PACKAGE"

# Column names used in rstatix formula/tidy-eval calls (run_rm_anova).
utils::globalVariables(c("id", "time", "value"))

# coin is needed at run time by rstatix::wilcox_effsize() (rstatix only Suggests it);
# this reference tells R CMD check the import is intended.
ignore_unused_imports <- function() coin::pvalue
