# =============================================================================
# 06_targeting.R
# Choose Statapult settings to hit the assigned 70 in target, and quantify
# the uncertainty.
#
# Approach: only recommend settings we actually tested (the 8 corners of the
# design). Factor levels are discrete pins/holes, and predicting between them
# would assume a linear response we never measured.
#
# For each cell we report:
#   - the model prediction (= cell mean for the full model)
#   - a 95% prediction interval for ONE new shot
#   - a 95% prediction interval for the MEAN OF THREE new shots
#     (Lesson 29 is scored on the average of three shots)
#
# If data/targeting_day.csv contains the Lesson 29 shots, the script also
# compares them with the prediction.
# =============================================================================

source(file.path(if (basename(getwd()) == "code") "." else "code", "00_setup.R"))

dat      <- read_csv(path_clean, show_col_types = FALSE)
fit_full <- lm(distance_in ~ A * B * C, data = dat)

mse    <- summary(fit_full)$sigma^2
df_err <- fit_full$df.residual
t_crit <- qt(1 - ALPHA / 2, df_err)

cells <- dat %>%
  distinct(std_order, tension_pin, stop_pin, hook_pos, A, B, C, treatment) %>%
  arrange(std_order)

pred <- predict(fit_full, newdata = cells, se.fit = TRUE)

targeting <- cells %>%
  mutate(
    predicted_in = pred$fit,
    se_mean      = pred$se.fit,
    # one new shot
    pi1_low  = predicted_in - t_crit * sqrt(mse + se_mean^2),
    pi1_high = predicted_in + t_crit * sqrt(mse + se_mean^2),
    # average of three new shots
    pi3_low  = predicted_in - t_crit * sqrt(mse / 3 + se_mean^2),
    pi3_high = predicted_in + t_crit * sqrt(mse / 3 + se_mean^2),
    miss_in  = predicted_in - TARGET_IN,
    contains_target = pi3_low <= TARGET_IN & pi3_high >= TARGET_IN
  ) %>%
  left_join(dat %>% group_by(std_order) %>%
              summarise(observed_sd = sd(distance_in), .groups = "drop"),
            by = "std_order") %>%
  arrange(abs(miss_in), observed_sd)

cat("==== Candidate settings ranked by closeness to", TARGET_IN, "in ====\n")
print(targeting %>%
        select(treatment, predicted_in, miss_in, observed_sd,
               pi1_low, pi1_high, pi3_low, pi3_high, contains_target) %>%
        mutate(across(where(is.numeric), ~ round(.x, 1))),
      width = Inf)

best <- targeting %>% slice(1)
cat(sprintf(paste0(
  "\nRecommended setting: Tension pin %d, Stop pin %d, Hook POS %d ",
  "(smooth projectile, fixed arm angle)\n",
  "  Predicted distance: %.1f in (target %d in, miss %+.1f in)\n",
  "  95%% PI, one shot:        %.1f to %.1f in\n",
  "  95%% PI, mean of 3 shots: %.1f to %.1f in\n"),
  best$tension_pin, best$stop_pin, best$hook_pos,
  best$predicted_in, TARGET_IN, best$miss_in,
  best$pi1_low, best$pi1_high, best$pi3_low, best$pi3_high))

write_csv(targeting, file.path(dir_tables, "targeting_candidates.csv"))
save_txt(capture.output(print(targeting %>%
                                mutate(across(where(is.numeric), ~ round(.x, 2))),
                              width = Inf)),
         "targeting_candidates.txt")

# ---- Plot -------------------------------------------------------------------
p_target <- ggplot(targeting,
                   aes(x = reorder(treatment, -abs(miss_in)), y = predicted_in)) +
  geom_hline(yintercept = TARGET_IN, linetype = "dashed", colour = "firebrick") +
  geom_linerange(aes(ymin = pi1_low, ymax = pi1_high),
                 colour = "grey60", linewidth = 1) +
  geom_linerange(aes(ymin = pi3_low, ymax = pi3_high),
                 colour = "steelblue", linewidth = 3) +
  geom_point(size = 3) +
  coord_flip() +
  labs(title = "Targeting: predicted distance at each tested setting",
       subtitle = paste0("Thick bar = 95% PI for mean of 3 shots; thin bar = one shot; ",
                         "dashed = ", TARGET_IN, " in target"),
       x = "Tension / Stop / Hook", y = "Distance (in)")
save_fig(p_target, "10_targeting_prediction.png", width = 8)

# ---- Lesson 29 targeting results (if recorded) -------------------------------
if (file.exists(path_targeting)) {
  td <- read_csv(path_targeting, show_col_types = FALSE)
  if (nrow(td) > 0 && any(!is.na(td$distance_in))) {
    td <- filter(td, !is.na(distance_in))
    avg <- mean(td$distance_in)

    # Compare against the prediction for the setting we ACTUALLY fired,
    # which may differ from the top-ranked recommendation above.
    fired <- td %>% distinct(tension_pin, stop_pin, hook_pos)
    if (nrow(fired) != 1) stop("targeting_day.csv should use one setting for all shots")
    used <- targeting %>%
      filter(tension_pin == fired$tension_pin,
             stop_pin    == fired$stop_pin,
             hook_pos    == fired$hook_pos)
    if (nrow(used) != 1) stop("Targeting-day setting was not one of the tested cells")

    cat("\n==== Lesson 29 targeting shots ====\n")
    print(td)
    cat(sprintf("Setting fired: %s (prediction %.1f in)\n",
                used$treatment, used$predicted_in))
    cat(sprintf("Average of %d shots: %.1f in | miss vs target: %+.1f in | miss vs prediction: %+.1f in\n",
                nrow(td), avg, avg - TARGET_IN, avg - used$predicted_in))
    cat(sprintf("Inside the 95%% PI for the mean of %d (%.1f to %.1f)? %s\n",
                nrow(td), used$pi3_low, used$pi3_high,
                ifelse(avg >= used$pi3_low & avg <= used$pi3_high, "YES", "NO")))

    # Add the Lesson 29 average to the targeting plot
    p_target_l29 <- p_target +
      annotate("point", x = used$treatment, y = avg,
               shape = 23, size = 4, fill = "gold", colour = "black") +
      labs(caption = "Gold diamond = Lesson 29 average at the setting fired")
    save_fig(p_target_l29, "11_targeting_lesson29.png", width = 8)
  } else {
    cat("\ndata/targeting_day.csv has no distances yet: fill it in after Lesson 29.\n")
  }
}
