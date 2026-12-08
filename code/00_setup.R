# =============================================================================
# 00_setup.R
# Shared setup for every analysis script: packages, file paths, plot theme,
# and the factor coding used throughout the project.
#
# Every other script calls source("code/00_setup.R") (or the equivalent path),
# so all settings live in one place.
# =============================================================================

# ---- Packages ---------------------------------------------------------------
# Install any missing packages once, then load them quietly.
required_pkgs <- c("readr", "dplyr", "tidyr", "stringr", "ggplot2", "car")

missing_pkgs <- required_pkgs[!vapply(required_pkgs, requireNamespace,
                                      logical(1), quietly = TRUE)]
if (length(missing_pkgs) > 0) {
  install.packages(missing_pkgs, repos = "https://cloud.r-project.org")
}

suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
  library(tidyr)
  library(stringr)
  library(ggplot2)
  library(car)      # leveneTest()
})

# ---- Paths ------------------------------------------------------------------
# Scripts can be run from the repository root OR from inside code/.
proj_root <- if (basename(getwd()) == "code") ".." else "."

path_raw        <- file.path(proj_root, "data", "statapult_raw.csv")
path_clean      <- file.path(proj_root, "data", "statapult_clean.csv")
path_targeting  <- file.path(proj_root, "data", "targeting_day.csv")
dir_figures     <- file.path(proj_root, "output", "figures")
dir_tables      <- file.path(proj_root, "output", "tables")

dir.create(dir_figures, showWarnings = FALSE, recursive = TRUE)
dir.create(dir_tables,  showWarnings = FALSE, recursive = TRUE)

# ---- Project constants ------------------------------------------------------
TARGET_IN <- 70     # assigned target distance (inches)
ALPHA     <- 0.05   # significance level for all tests

# ---- Factor coding ----------------------------------------------------------
# The coding follows the standard-order column in our data-collection sheet:
#   A = Tension pin   : pin 1 -> -1, pin 4 -> +1
#   B = Stop pin      : pin 1 -> -1, pin 4 -> +1
#   C = Hook position : POS 5 -> -1, POS 2 -> +1
# (Standard runs 1-4 use hook POS 5 and runs 5-8 use hook POS 2, so POS 2 is
#  the "+" level of C in Yates order.)
code_A <- function(tension_pin) ifelse(tension_pin == 4, 1, -1)
code_B <- function(stop_pin)    ifelse(stop_pin == 4, 1, -1)
code_C <- function(hook_pos)    ifelse(hook_pos == 2, 1, -1)

# ---- Plot theme -------------------------------------------------------------
theme_set(theme_minimal(base_size = 12) +
            theme(plot.title = element_text(face = "bold"),
                  panel.grid.minor = element_blank()))

# Helper: save a ggplot to output/figures with consistent size
save_fig <- function(plot, name, width = 7, height = 4.5) {
  ggsave(file.path(dir_figures, name), plot,
         width = width, height = height, dpi = 300, bg = "white")
}

# Helper: write console-style text output to output/tables
save_txt <- function(expr_output, name) {
  writeLines(expr_output, file.path(dir_tables, name))
}
