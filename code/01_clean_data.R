# =============================================================================
# 01_clean_data.R
# Read the raw data-collection sheet, convert the hand-written distances
# ("9 ft 10 inches", "5 inches", ...) to inches, add coded factor columns,
# and save a tidy file to data/statapult_clean.csv.
#
# Note on the raw sheet: during collection the distances were typed into the
# "Notes / issues" column instead of "Distance (in)". The "Distance (in)"
# column holds only one note (run 1: "messed this one up") and the last column
# holds one tape note (run 1: "1 inch off"). This script reads each column by
# position so the shift is handled explicitly.
# =============================================================================

source(file.path(if (basename(getwd()) == "code") "." else "code", "00_setup.R"))

# ---- Read raw sheet (all columns as text) -----------------------------------
raw <- read_csv(path_raw, col_types = cols(.default = col_character()))

# Rename by position: the original headers contain spaces and symbols.
names(raw) <- c("run_order", "std_order", "tension_pin", "stop_pin",
                "projectile", "hook_position", "arm_angle",
                "recording_note", "distance_text", "tape_note")

# ---- Convert "X ft Y inches" text to a number of inches ---------------------
parse_distance_in <- function(x) {
  x    <- str_to_lower(str_squish(x))
  ft   <- as.numeric(str_match(x, "(\\d+)\\s*ft")[, 2])
  inch <- as.numeric(str_match(x, "(\\d+)\\s*inch")[, 2])
  ft[is.na(ft)]     <- 0
  inch[is.na(inch)] <- 0
  out <- ft * 12 + inch
  out[is.na(x) | x == ""] <- NA_real_
  out
}

# ---- Build the clean data set -----------------------------------------------
clean <- raw %>%
  filter(!is.na(run_order)) %>%
  mutate(
    run_order     = as.integer(run_order),
    std_order     = as.integer(std_order),
    tension_pin   = as.integer(tension_pin),
    stop_pin      = as.integer(stop_pin),
    hook_pos      = as.integer(str_extract(hook_position, "\\d+")),
    projectile    = str_squish(projectile),
    distance_in   = parse_distance_in(distance_text),
    # coded -1/+1 levels for the 2^3 analysis
    A = code_A(tension_pin),
    B = code_B(stop_pin),
    C = code_C(hook_pos),
    # readable treatment label, e.g. "T1 / S4 / H5"
    treatment = paste0("T", tension_pin, " / S", stop_pin, " / H", hook_pos),
    recording_note = replace_na(str_squish(recording_note), ""),
    tape_note      = replace_na(str_squish(tape_note), "")
  ) %>%
  select(run_order, std_order, tension_pin, stop_pin, hook_pos, projectile,
         A, B, C, treatment, distance_in, distance_text,
         recording_note, tape_note) %>%
  arrange(run_order)

# ---- Sanity checks -----------------------------------------------------------
stopifnot(
  nrow(clean) == 32,                    # 32 shots allowed
  !any(is.na(clean$distance_in)),       # every distance parsed
  all(table(clean$std_order) == 4)      # balanced: 8 cells x 4 replicates
)

# Each standard-order number must map to exactly one factor combination
design_check <- clean %>% distinct(std_order, A, B, C) %>% count(std_order)
stopifnot(all(design_check$n == 1))

write_csv(clean, path_clean)

cat("Clean data written to", path_clean, "\n")
cat("Runs:", nrow(clean), "| Distance range:",
    min(clean$distance_in), "-", max(clean$distance_in), "in\n")
cat("Flagged runs (notes in sheet):\n")
print(clean %>% filter(recording_note != "" | tape_note != "") %>%
        select(run_order, treatment, distance_in, recording_note, tape_note))
