# =============================================================================
# 03_factorial_analysis.R
# Formal analysis of the replicated 2^3 full factorial (n = 4 per cell).
#
#   Step 1: sign table by hand -> contrasts, effects, sums of squares
#           (the method from our proposal: SS = Contrast^2 / (n * 2^k))
#   Step 2: the same model with lm() + anova() to get F statistics and
#           p-values, and to confirm the hand calculation
#   Step 3: Pareto chart of standardised effects
# =============================================================================

source(file.path(if (basename(getwd()) == "code") "." else "code", "00_setup.R"))

dat <- read_csv(path_clean, show_col_types = FALSE)

k <- 3                                   # number of factors
n <- nrow(dat) / 2^k                     # replicates per cell (= 4)
N <- nrow(dat)                           # total runs (= 32)

# ---- Step 1: sign table by hand ---------------------------------------------
# Add the interaction columns (products of the coded main-effect columns).
signs <- dat %>%
  mutate(AB = A * B, AC = A * C, BC = B * C, ABC = A * B * C)

terms <- c("A", "B", "C", "AB", "AC", "BC", "ABC")
term_labels <- c(A = "Tension pin", B = "Stop pin", C = "Hook position",
                 AB = "Tension x Stop", AC = "Tension x Hook",
                 BC = "Stop x Hook", ABC = "Tension x Stop x Hook")

hand_calc <- tibble(term = terms) %>%
  rowwise() %>%
  mutate(
    contrast = sum(signs[[term]] * signs$distance_in),
    effect   = contrast / (n * 2^(k - 1)),     # avg(+) - avg(-)
    SS       = contrast^2 / (n * 2^k)
  ) %>%
  ungroup()

SS_total <- sum((dat$distance_in - mean(dat$distance_in))^2)
SS_error <- SS_total - sum(hand_calc$SS)
df_error <- N - 2^k                       # 32 - 8 = 24
MS_error <- SS_error / df_error

hand_calc <- hand_calc %>%
  mutate(description = term_labels[term],
         MS        = SS / 1,              # each effect has 1 df
         F_value   = MS / MS_error,
         p_value   = pf(F_value, 1, df_error, lower.tail = FALSE),
         pct_of_SS = 100 * SS / SS_total,
         significant = p_value < ALPHA) %>%
  select(term, description, contrast, effect, SS, MS, F_value, p_value,
         pct_of_SS, significant)

cat("\n==== Sign-table (hand) calculation ====\n")
print(hand_calc, width = Inf)
cat(sprintf("\nSS_error = %.2f on %d df, MS_error = %.3f\n",
            SS_error, df_error, MS_error))
write_csv(hand_calc, file.path(dir_tables, "effects_sign_table.csv"))

# ---- Step 2: same model with lm() -------------------------------------------
# Coded -1/+1 numeric predictors: coefficients are half the effects.
fit_full <- lm(distance_in ~ A * B * C, data = dat)

anova_full <- anova(fit_full)
cat("\n==== ANOVA: full 2^3 model (lm) ====\n")
print(anova_full)

cat("\n==== Model summary ====\n")
print(summary(fit_full))

# Confirm hand calculation matches lm (effect = 2 * coefficient)
coef_effects <- 2 * coef(fit_full)[-1]
names(coef_effects) <- gsub(":", "", names(coef_effects))
stopifnot(isTRUE(all.equal(unname(coef_effects[terms]),
                           hand_calc$effect, tolerance = 1e-8)))
cat("\nHand-calculated effects match lm() coefficients x 2.\n")

save_txt(c(capture.output(print(anova_full)), "",
           capture.output(print(summary(fit_full)))),
         "anova_full_model.txt")

# Save the fitted model for later scripts
saveRDS(fit_full, file.path(dir_tables, "fit_full.rds"))

# ---- Step 3: Pareto chart of standardised effects ---------------------------
# t = effect / SE(effect), SE(effect) = 2 * sqrt(MS_error / N)
se_effect <- 2 * sqrt(MS_error / N)
t_crit    <- qt(1 - ALPHA / 2, df_error)

pareto <- hand_calc %>%
  mutate(t_abs = abs(effect) / se_effect,
         label = paste0(term, ": ", description),
         label = reorder(label, t_abs))

p_pareto <- ggplot(pareto, aes(x = label, y = t_abs, fill = significant)) +
  geom_col() +
  geom_hline(yintercept = t_crit, linetype = "dashed", colour = "firebrick") +
  annotate("text", x = 0.6, y = t_crit, hjust = -0.05, vjust = -0.4,
           label = sprintf("t crit = %.2f", t_crit),
           colour = "firebrick", size = 3.5) +
  coord_flip() +
  scale_fill_manual(values = c(`TRUE` = "steelblue", `FALSE` = "grey70"),
                    labels = c(`TRUE` = "p < 0.05", `FALSE` = "p >= 0.05"),
                    name = NULL) +
  labs(title = "Pareto chart of standardised effects",
       subtitle = "|effect| / SE(effect), 24 error df",
       x = NULL, y = "|t|")
save_fig(p_pareto, "05_pareto_effects.png", width = 8)

# Effect sizes in inches (easier to brief than t values)
p_effects <- ggplot(pareto, aes(x = label, y = effect, fill = significant)) +
  geom_col() +
  geom_errorbar(aes(ymin = effect - t_crit * se_effect,
                    ymax = effect + t_crit * se_effect), width = 0.25) +
  geom_hline(yintercept = 0) +
  coord_flip() +
  scale_fill_manual(values = c(`TRUE` = "steelblue", `FALSE` = "grey70"),
                    guide = "none") +
  labs(title = "Estimated effects with 95% confidence intervals",
       subtitle = "Effect = mean at + level minus mean at - level",
       x = NULL, y = "Effect on distance (in)")
save_fig(p_effects, "06_effect_estimates.png", width = 8)

cat("\nFactorial analysis outputs saved.\n")
