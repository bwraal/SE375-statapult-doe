# =============================================================================
# 02_exploratory_plots.R
# Visual first look at the data before formal testing:
#   - distance for every treatment combination (all replicates shown)
#   - main-effect plots for A, B, C
#   - two-factor interaction plots (AB, AC, BC)
#   - distance vs. run order (checks for drift, e.g. a tiring rubber band)
# =============================================================================

source(file.path(if (basename(getwd()) == "code") "." else "code", "00_setup.R"))

dat <- read_csv(path_clean, show_col_types = FALSE)

# ---- Cell summary table -----------------------------------------------------
cell_summary <- dat %>%
  group_by(std_order, tension_pin, stop_pin, hook_pos, A, B, C, treatment) %>%
  summarise(n = n(),
            mean_in = mean(distance_in),
            sd_in   = sd(distance_in),
            min_in  = min(distance_in),
            max_in  = max(distance_in),
            .groups = "drop") %>%
  arrange(std_order)

write_csv(cell_summary, file.path(dir_tables, "cell_summary.csv"))
print(cell_summary)

# ---- 1. Distance by treatment combination -----------------------------------
p_cells <- ggplot(dat, aes(x = reorder(treatment, std_order), y = distance_in)) +
  geom_hline(yintercept = TARGET_IN, linetype = "dashed", colour = "firebrick") +
  geom_jitter(width = 0.12, height = 0, size = 2, alpha = 0.7) +
  stat_summary(fun = mean, fun.min = mean, fun.max = mean,
               geom = "crossbar", width = 0.5, colour = "steelblue") +
  annotate("text", x = 0.6, y = TARGET_IN + 5, label = "Target = 70 in",
           hjust = 0, colour = "firebrick", size = 3.5) +
  labs(title = "Launch distance by treatment combination",
       subtitle = "Points = individual shots (4 per cell); bar = cell mean",
       x = "Tension pin / Stop pin / Hook position",
       y = "Distance (in)") +
  theme(axis.text.x = element_text(angle = 30, hjust = 1))
save_fig(p_cells, "01_distance_by_treatment.png", width = 8)

# ---- 2. Main-effect plots ----------------------------------------------------
main_long <- dat %>%
  transmute(distance_in,
            `A: Tension pin`  = factor(tension_pin),
            `B: Stop pin`     = factor(stop_pin),
            `C: Hook position` = factor(hook_pos, levels = c(5, 2))) %>%
  pivot_longer(-distance_in, names_to = "factor", values_to = "level") %>%
  group_by(factor, level) %>%
  summarise(mean_in = mean(distance_in), .groups = "drop")

p_main <- ggplot(main_long, aes(x = level, y = mean_in, group = 1)) +
  geom_line(colour = "steelblue", linewidth = 1) +
  geom_point(size = 3, colour = "steelblue") +
  geom_hline(yintercept = mean(dat$distance_in), linetype = "dotted") +
  facet_wrap(~ factor, scales = "free_x") +
  labs(title = "Main effects",
       subtitle = "Dotted line = grand mean; left level = coded -1, right level = coded +1",
       x = "Level", y = "Mean distance (in)")
save_fig(p_main, "02_main_effects.png", width = 8, height = 3.8)

# ---- 3. Two-factor interaction plots ----------------------------------------
interaction_plot <- function(data, xvar, tracevar, xlab, tracelab) {
  data %>%
    group_by(x = factor(.data[[xvar]]), trace = factor(.data[[tracevar]])) %>%
    summarise(mean_in = mean(distance_in), .groups = "drop") %>%
    ggplot(aes(x = x, y = mean_in, colour = trace, group = trace)) +
    geom_line(linewidth = 1) +
    geom_point(size = 3) +
    labs(x = xlab, y = "Mean distance (in)", colour = tracelab)
}

p_AB <- interaction_plot(dat, "tension_pin", "stop_pin", "Tension pin", "Stop pin") +
  ggtitle("AB: Tension x Stop")
p_AC <- interaction_plot(dat, "tension_pin", "hook_pos", "Tension pin", "Hook pos") +
  ggtitle("AC: Tension x Hook")
p_BC <- interaction_plot(dat, "stop_pin", "hook_pos", "Stop pin", "Hook pos") +
  ggtitle("BC: Stop x Hook")

save_fig(p_AB, "03a_interaction_AB.png", width = 5, height = 4)
save_fig(p_AC, "03b_interaction_AC.png", width = 5, height = 4)
save_fig(p_BC, "03c_interaction_BC.png", width = 5, height = 4)

# ---- 4. Distance vs run order -----------------------------------------------
p_order <- ggplot(dat, aes(x = run_order, y = distance_in, colour = treatment)) +
  geom_point(size = 2.5) +
  geom_line(aes(group = treatment), alpha = 0.4) +
  labs(title = "Distance in the order shots were fired",
       subtitle = "Flat lines within a treatment = no drift over the session",
       x = "Run order", y = "Distance (in)", colour = "Treatment")
save_fig(p_order, "04_distance_vs_run_order.png", width = 8)

cat("Exploratory figures saved to", dir_figures, "\n")
