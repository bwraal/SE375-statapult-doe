# =============================================================================
# 04_model_diagnostics.R
# Check the ANOVA assumptions for the full 2^3 model:
#   1. Normality of residuals        (Q-Q plot, Shapiro-Wilk)
#   2. Constant variance             (residuals vs fitted, Levene, Bartlett)
#   3. Independence                  (residuals vs run order)
# Then two sensitivity checks to see whether conclusions depend on choices:
#   a. drop the largest residual (run 13, 101 in vs a cell mean of ~90 in)
#   b. analyse log(distance) instead of distance
# =============================================================================

source(file.path(if (basename(getwd()) == "code") "." else "code", "00_setup.R"))

dat      <- read_csv(path_clean, show_col_types = FALSE)
fit_full <- lm(distance_in ~ A * B * C, data = dat)

diag_df <- dat %>%
  mutate(fitted   = fitted(fit_full),
         residual = resid(fit_full),
         std_res  = rstandard(fit_full))

# ---- 1. Normality ------------------------------------------------------------
p_qq <- ggplot(diag_df, aes(sample = std_res)) +
  stat_qq(size = 2) +
  stat_qq_line(colour = "firebrick") +
  labs(title = "Normal Q-Q plot of standardised residuals",
       x = "Theoretical quantiles", y = "Standardised residuals")
save_fig(p_qq, "07_qq_residuals.png", width = 5.5, height = 4.5)

shapiro <- shapiro.test(diag_df$residual)

# ---- 2. Constant variance ----------------------------------------------------
p_rvf <- ggplot(diag_df, aes(x = fitted, y = residual)) +
  geom_hline(yintercept = 0, linetype = "dashed") +
  geom_point(size = 2) +
  geom_text(data = filter(diag_df, abs(std_res) > 2),
            aes(label = paste("run", run_order)), vjust = -0.8, size = 3) +
  labs(title = "Residuals vs fitted values",
       x = "Fitted distance (in)", y = "Residual (in)")
save_fig(p_rvf, "08_residuals_vs_fitted.png", width = 5.5, height = 4.5)

levene   <- leveneTest(distance_in ~ factor(std_order), data = dat)  # median-centred
bartlett <- bartlett.test(distance_in ~ factor(std_order), data = dat)

# ---- 3. Independence ---------------------------------------------------------
p_order <- ggplot(diag_df, aes(x = run_order, y = residual)) +
  geom_hline(yintercept = 0, linetype = "dashed") +
  geom_point(size = 2) +
  geom_line(alpha = 0.4) +
  labs(title = "Residuals vs run order",
       x = "Run order", y = "Residual (in)")
save_fig(p_order, "09_residuals_vs_order.png", width = 7, height = 4)

# ---- Print / save assumption tests -------------------------------------------
diag_out <- c(
  "==== Normality: Shapiro-Wilk on residuals ====",
  capture.output(print(shapiro)),
  "==== Constant variance: Levene (median-centred) across the 8 cells ====",
  capture.output(print(levene)),
  "==== Constant variance: Bartlett across the 8 cells ====",
  capture.output(print(bartlett)),
  "==== Largest standardised residuals ====",
  capture.output(print(diag_df %>% arrange(desc(abs(std_res))) %>%
                         select(run_order, treatment, distance_in, fitted,
                                residual, std_res) %>% head(5)))
)
cat(diag_out, sep = "\n")
save_txt(diag_out, "diagnostics.txt")

# ---- Sensitivity a: drop the largest residual ------------------------------
worst_run <- diag_df$run_order[which.max(abs(diag_df$std_res))]
fit_drop  <- lm(distance_in ~ A * B * C, data = filter(dat, run_order != worst_run))

# ---- Sensitivity b: log scale ----------------------------------------------
fit_log <- lm(log(distance_in) ~ A * B * C, data = dat)

pvals <- function(fit) {
  a <- anova(fit)
  tibble(term = gsub(":", "", rownames(a))[-nrow(a)],
         p    = a$`Pr(>F)`[-nrow(a)])
}

sens <- pvals(fit_full) %>% rename(p_full = p) %>%
  left_join(pvals(fit_drop) %>% rename(p_drop_worst = p), by = "term") %>%
  left_join(pvals(fit_log)  %>% rename(p_log = p),        by = "term") %>%
  mutate(across(starts_with("p_"), ~ signif(.x, 3)),
         sig_full = p_full < ALPHA,
         sig_drop = p_drop_worst < ALPHA,
         sig_log  = p_log < ALPHA)

cat(sprintf("\n==== Sensitivity: p-values (full / without run %d / log scale) ====\n",
            worst_run))
print(sens, width = Inf)
write_csv(sens, file.path(dir_tables, "sensitivity_pvalues.csv"))

cat("\nShapiro-Wilk on log-scale residuals:\n")
print(shapiro.test(resid(fit_log)))
