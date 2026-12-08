# =============================================================================
# run_all.R
# Reproduce the entire analysis from the raw data. Run from the repository
# root:   Rscript code/run_all.R
# All tables go to output/tables and all figures to output/figures.
# =============================================================================

scripts <- c("01_clean_data.R",
             "02_exploratory_plots.R",
             "03_factorial_analysis.R",
             "04_model_diagnostics.R",
             "05_fractional_comparison.R",
             "06_targeting.R")

code_dir <- if (basename(getwd()) == "code") "." else "code"

for (s in scripts) {
  cat("\n\n##########", s, "##########\n")
  source(file.path(code_dir, s), echo = FALSE)
}

cat("\nDone. See output/figures and output/tables.\n")
