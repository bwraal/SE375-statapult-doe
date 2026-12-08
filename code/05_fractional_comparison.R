# =============================================================================
# 05_fractional_comparison.R
# What would the 2^(3-1) half fraction from our proposal have told us?
#
# We take the 16 shots whose treatments satisfy the generator I = +ABC
# (standard runs 2, 3, 5, 8), fit a main-effects model, and compare its
# estimates with the full factorial. In the half fraction each main effect
# is aliased with a two-factor interaction:
#     A = BC,   B = AC,   C = AB
# so the half-fraction "A effect" is really A + BC, and so on.
# =============================================================================

source(file.path(if (basename(getwd()) == "code") "." else "code", "00_setup.R"))

dat <- read_csv(path_clean, show_col_types = FALSE)

half <- dat %>% filter(A * B * C == 1)
cat("Half fraction (I = +ABC) uses standard runs:",
    paste(sort(unique(half$std_order)), collapse = ", "),
    "with", nrow(half), "shots\n")

# Confirm the aliasing in the half fraction: A column equals BC column, etc.
stopifnot(all(half$A == half$B * half$C),
          all(half$B == half$A * half$C),
          all(half$C == half$A * half$B))

fit_half <- lm(distance_in ~ A + B + C, data = half)
cat("\n==== ANOVA: half fraction, main effects only ====\n")
print(anova(fit_half))

# Effects from the full factorial
fit_full <- lm(distance_in ~ A * B * C, data = dat)
eff_full <- 2 * coef(fit_full)
names(eff_full) <- gsub(":", "", names(eff_full))

comparison <- tibble(
  term            = c("A", "B", "C"),
  alias           = c("BC", "AC", "AB"),
  half_estimate   = 2 * coef(fit_half)[c("A", "B", "C")],
  full_main       = eff_full[c("A", "B", "C")],
  full_alias      = eff_full[c("BC", "AC", "AB")],
  full_main_plus_alias = full_main + full_alias
)

cat("\n==== Half-fraction estimates vs full factorial ====\n")
print(comparison, width = Inf)
cat("\nhalf_estimate equals full_main + full_alias: the half fraction cannot",
    "separate a main effect from its aliased interaction.\n")

write_csv(comparison, file.path(dir_tables, "fractional_vs_full.csv"))
save_txt(c(capture.output(print(anova(fit_half))), "",
           capture.output(print(comparison, width = Inf))),
         "fractional_vs_full.txt")
