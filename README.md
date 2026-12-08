# Statapult Screening Experiment — SE375 DOE Project

**Section G2, Group C (Major Crocker)** · Fremgen, Wraalstad, Pickett
**Assigned target distance:** 70 in

📹 **Project presentation video:** [(https://youtu.be/G7fqz1PlvvM)]

---

## 1. Problem

The goal is to find which Statapult settings significantly affect launch distance, whether any of those settings interact, and which setting should be used to hit a 70 in target. The Lesson 29 score is the **average of three shots**, so the recommendation also has to say how much the shots will vary.

## 2. Repository layout

```
statapult-doe/
├── README.md                     <- this write-up
├── code/
│   ├── 00_setup.R                <- packages, paths, factor coding, plot theme
│   ├── 01_clean_data.R           <- raw sheet -> tidy data in inches
│   ├── 02_exploratory_plots.R    <- treatment, main-effect, interaction, run-order plots
│   ├── 03_factorial_analysis.R   <- sign table, ANOVA, Pareto chart, effect estimates
│   ├── 04_model_diagnostics.R    <- assumption checks and sensitivity analysis
│   ├── 05_fractional_comparison.R<- what the 2^(3-1) half fraction would have shown
│   ├── 06_targeting.R            <- setting recommendation with prediction intervals
│   └── run_all.R                 <- runs scripts 01-06 in order
├── data/
│   ├── statapult_raw.csv         <- sheet exactly as recorded on Lesson 28
│   ├── statapult_clean.csv       <- produced by 01_clean_data.R
│   └── targeting_day.csv         <- Lesson 29 shots (fill in distance_in)
└── output/
    ├── figures/                  <- every figure in this README
    └── tables/                   <- CSV/TXT copies of every table
```

### How to reproduce

From the repository root, run:

```bash
Rscript code/run_all.R
```

You need R 4.1 or later. `00_setup.R` installs any missing packages (`readr`, `dplyr`, `tidyr`, `stringr`, `ggplot2`, `car`). Every figure and table below is written to `output/` by the scripts.

## 3. Experimental design

### Factors and levels

| Code | Factor | − level | + level | Why |
|---|---|---|---|---|
| A | Tension pin | Pin 1 | Pin 4 | The extremes show the largest possible effect of band tension |
| B | Stop pin | Pin 1 | Pin 4 | The extremes control when the arm stops |
| C | Hook position | POS 5 | POS 2 | Changes the band's lever arm on the throwing arm |

The ± coding follows the standard-order column of our data sheet (standard runs 1–4 use hook POS 5 and runs 5–8 use POS 2).

**Fixed factors:** smooth projectile and the same arm pull-back angle, set before each run. The same operator fired every shot.

### Design

The design was a **2³ full factorial with 4 replicates**: 8 treatment combinations × 4 shots = 32 shots, which uses the full 32-shot allowance. Run order was randomised (see `run_order` vs `std_order` in the data).

> **Changes from the proposal.** The proposal varied projectile type (smooth vs dimpled) and kept hook position fixed. On collection day, hook position was varied and the projectile was fixed as smooth. The approved design was also a replicated full factorial and not the half fraction. We made both changes on the recommendation of our instructor, MAJ Crocker. We expected the difference between smooth and dimpled projectiles to be too small to be useful for targeting, so we chose to vary hook position, a setting we expected to change distance more. Section 5.4 uses our data to show what the half fraction would have estimated.

### Data collection notes

* Distances were measured by tape in feet and inches and converted to inches in `01_clean_data.R`.
* While recording, the distances went into the "Notes / issues" column of the sheet instead of "Distance (in)". The cleaning script reads the columns by position, so the shift is handled and the raw file is left unchanged.
* For run 1 the sheet says *"messed this one up"* and *"1 inch off"*. That shot (118 in) agrees with the other three replicates of the same treatment (117–121 in), so it was kept.

## 4. Exploratory analysis

![Distance by treatment](output/figures/01_distance_by_treatment.png)

| Std | Tension | Stop | Hook | Mean (in) | SD (in) |
|---|---|---|---|---|---|
| 1 | 1 | 1 | 5 | 72.50 | 3.00 |
| 2 | 4 | 1 | 5 | 15.25 | 3.77 |
| 3 | 1 | 4 | 5 | 118.50 | 1.73 |
| 4 | 4 | 4 | 5 | **70.50** | **1.73** |
| 5 | 1 | 1 | 2 | 37.00 | 2.00 |
| 6 | 4 | 1 | 2 | 5.75 | 0.96 |
| 7 | 1 | 4 | 2 | 90.25 | 7.37 |
| 8 | 4 | 4 | 2 | 44.25 | 3.86 |

Shots at the same setting repeat closely (most cell SDs are 1–4 in), while the cell means range from 6 in to 119 in. The factors explain far more of the variation than shot-to-shot noise does.

![Main effects](output/figures/02_main_effects.png)

All three main-effect lines are steep. Raising the stop pin from 1 to 4 adds about 48 in. Moving the tension pin from 1 to 4 removes about 46 in. Moving the hook from POS 5 to POS 2 removes about 25 in.

| | | |
|---|---|---|
| ![AB](output/figures/03a_interaction_AB.png) | ![AC](output/figures/03b_interaction_AC.png) | ![BC](output/figures/03c_interaction_BC.png) |

The AB and BC lines are close to parallel. The AC lines are not: the tension pin matters more at hook POS 5, where it changes distance by about 53 in, than at POS 2, where it changes distance by about 39 in.

![Run order](output/figures/04_distance_vs_run_order.png)

Distance shows no trend with run order, so there is no sign that the rubber band wore out or that the setup drifted during the session.

## 5. Factorial analysis

### 5.1 Effects from the sign table

As in the proposal, each effect is computed as `Contrast / (n·2^(k−1))` and each sum of squares as `SS = Contrast² / (n·2^k)`, with n = 4 and k = 3. `03_factorial_analysis.R` does this by hand and then checks that the results match `lm()`.

| Term | Contrast | Effect (in) | SS | F (1, 24) | p-value | % of total SS |
|---|---|---|---|---|---|---|
| A: Tension | −730 | **−45.63** | 16 653.1 | 1289.3 | 2.3e−22 | 40.3 % |
| B: Stop | 772 | **+48.25** | 18 624.5 | 1441.9 | 6.0e−23 | 45.1 % |
| C: Hook | −398 | **−24.88** | 4 950.1 | 383.2 | 2.9e−16 | 12.0 % |
| AB | −22 | −1.38 | 15.1 | 1.17 | 0.290 | 0.04 % |
| AC | 112 | **+7.00** | 392.0 | 30.35 | 1.2e−05 | 0.95 % |
| BC | −38 | −2.38 | 45.1 | 3.49 | 0.074 | 0.11 % |
| ABC | −96 | **−6.00** | 288.0 | 22.30 | 8.4e−05 | 0.70 % |
| Error | | | 310.0 (24 df) | MSE = 12.92 | | 0.75 % |

The model's R² is 0.992.

![Pareto chart](output/figures/05_pareto_effects.png)
![Effect estimates](output/figures/06_effect_estimates.png)

### 5.2 Interpretation

* **All three main effects are highly significant** (p < 10⁻¹⁵). Together they explain **97.5 %** of the variation in distance. Stop pin and tension pin have roughly equal and opposite effects; hook position has about half that effect.
* **The AC (tension × hook) and ABC interactions are statistically significant but small in practice.** Their effects are 6–7 in against main effects of 25–48 in, and together they explain under 2 % of the variation. They reach significance because replication made the error term small (σ̂ ≈ 3.6 in).
* AB is not significant (p = 0.29), and BC is borderline (p = 0.07).
* Because the three-way interaction is significant, the hierarchy principle says to keep every lower-order term. The full model is therefore the model used for prediction. In this design that means each prediction equals the cell mean.

### 5.3 Model diagnostics

| | |
|---|---|
| ![QQ](output/figures/07_qq_residuals.png) | ![RvF](output/figures/08_residuals_vs_fitted.png) |

![Residuals vs order](output/figures/09_residuals_vs_order.png)

| Check | Test | Result |
|---|---|---|
| Constant variance | Levene (median-centred), 8 cells | p = 0.45, no evidence of unequal variance |
| Constant variance | Bartlett | p = 0.044, borderline; Bartlett is sensitive to non-normality |
| Normality | Shapiro–Wilk on residuals | p = 0.017, mild departure |
| Independence | Residuals vs run order | No pattern |

The non-normality comes mostly from one shot, **run 13** (101 in, against 85–89 in for the other three shots at T1/S4/H2). `04_model_diagnostics.R` runs two sensitivity checks:

| Term | p (all data) | p (without run 13) | p (log distance) |
|---|---|---|---|
| A, B, C | < 1e−15 | < 1e−18 | < 1e−12 |
| AB | 0.29 | 0.46 | **3.7e−12** |
| AC | 1.2e−05 | 1.5e−08 | 0.011 |
| BC | 0.074 | **0.0012** | 3.3e−05 |
| ABC | 8.4e−05 | 1.6e−05 | **0.60** |

**What this shows:** the three main effects are significant in every version of the analysis, so that conclusion is solid. Which small interactions are significant depends on one shot and on the scale of the response. That is a reason not to read much into them. The log scale makes the residuals *less* normal (Shapiro p = 0.001), so the analysis stays in inches. With equal n in every cell, the F-tests are robust to a mild departure like this one.

### 5.4 Comparison with the proposed half fraction (2³⁻¹, I = +ABC)

`05_fractional_comparison.R` takes the 16 shots at standard runs 2, 3, 5 and 8 (the I = +ABC fraction) and fits a model with main effects only:

| Term | Half-fraction estimate | Full-factorial main effect | Aliased interaction | Main + alias |
|---|---|---|---|---|
| A (= BC) | −48.00 | −45.63 | −2.38 | −48.00 |
| B (= AC) | +55.25 | +48.25 | +7.00 | +55.25 |
| C (= AB) | −26.25 | −24.88 | −1.38 | −26.25 |

The half fraction would have found the same three important factors. However, its estimate for the stop pin would have been off by 7 in, because the AC interaction is mixed into it, and it could not have detected the AC or ABC interactions at all. Here the replicated full factorial was worth its cost.

## 6. Targeting recommendation (70 in)

The recommendation uses only settings that were actually tested, because the factor levels are discrete pin and hole positions and the response between them was never measured.

![Targeting](output/figures/10_targeting_prediction.png)

| Setting (T / S / H) | Predicted (in) | Miss | Shot SD | 95 % PI, one shot | 95 % PI, mean of 3 |
|---|---|---|---|---|---|
| **T4 / S4 / H5** | **70.5** | **+0.5** | **1.7** | **62.2 – 78.8** | **64.8 – 76.2** |
| T1 / S1 / H5 | 72.5 | +2.5 | 3.0 | 64.2 – 80.8 | 66.8 – 78.2 |

**Recommendation: tension pin 4, stop pin 4, hook POS 5, smooth projectile, standard arm angle.** This setting averaged 70.5 in over four shots and had the smallest spread of any setting near the target. The 95 % prediction interval for a three-shot average is about **±5.7 in**. It is based on the pooled error from all 32 shots, because 4 shots per cell are too few to estimate each cell's own variance reliably.

### Lesson 29 targeting result

On Lesson 29 we fired **T1 / S1 / H5** (tension pin 1, stop pin 1, hook POS 5). Before targeting day, both T1 / S1 / H5 and T4 / S4 / H5 averaged within 2.5 in of the target on Lesson 28. We chose between them without a formal comparison. The analysis in this README was finished afterwards, and it ranks T4 / S4 / H5 slightly ahead: it was closer to 70 in (70.5 vs 72.5 in) and its shots were more consistent (SD 1.7 vs 3.0 in).

For T1 / S1 / H5 the model predicted **72.5 in**, and the 95 % prediction interval for a three-shot average was **66.8 – 78.2 in**.

| Shot | Distance (in) |
|---|---|
| 1 | 69 |
| 2 | 69 |
| 3 | 67 |
| **Average** | **68.3** |

![Lesson 29 result](output/figures/11_targeting_lesson29.png)

* **Miss vs target:** −1.7 in, so the three-shot average landed 1.7 in short of 70 in.
* **Miss vs prediction:** −4.2 in. This is inside the 95 % prediction interval, so it is consistent with the model.
* The three shots were tightly grouped (range 2 in). The 4 in drop from the Lesson 28 average is consistent with ordinary session-to-session variation: re-setting the pins, band wear, and how the arm is pulled back.
* Adding the Lesson 29 shots to the Lesson 28 shots gives **seven shots at T1 / S1 / H5, averaging 70.7 in (SD 3.2 in)**. Across both days, this setting proved accurate for the 70 in target.

## 7. Conclusions

1. **Stop pin, tension pin and hook position all strongly affect launch distance.** Stop pin and tension pin have the largest effects (about 48 in and 46 in). Hook position has about half that effect (25 in).
2. **Interactions are small.** AC and ABC are statistically significant, but each changes distance by 7 in or less, and which interactions are significant depends on one shot and on the response scale. For targeting, the main effects carry the decision.
3. **Two tested settings hit 70 in: T4 / S4 / H5 and T1 / S1 / H5.** On the Lesson 28 data, T4 / S4 / H5 is slightly better: it was closer to the target and more consistent. T1 / S1 / H5 was the setting tested on targeting day. It averaged 68.3 in, 1.7 in short and inside its prediction interval, which confirms that the model's predictions transfer to a new session. For future shooting we would use T4 / S4 / H5 and expect a three-shot average within about ±6 in of the target. T1 / S1 / H5 is a proven alternative.
4. **Limitations:** only two levels per factor were tested, so the results do not say how distance changes at intermediate pins or hook positions. Projectile type and arm angle were held fixed, and the results apply only to the Statapult and band used on Lesson 28.

## 8. Documentation of assistance

**Acknowledgment of Assistance**

Claude Opus 5.5. Assistance given to the author (received by CDT Wraalstad on behalf of the group), AI. The SE375 project handout authorizes generative AI for the codebase and Readme. We used Claude in one conversation with the following prompts, quoted verbatim:

1. *"Help me create the codebase and readme for this project"* (attached: the SE375 project handout, our Lesson 28 data file `statapult_data.csv`, and our project proposal)
2. A screenshot of RStudio showing the error `cannot open file 'code/run_all.R': No such file or directory` (no text prompt)
3. *"Im on step 6, one thing to note is that we chose 1 and 1 instead of 4 and 4 for the tension and stop. will that affect anything? I corrected it in the data"*
4. *"paste source("code/06_targeting.R") into r?"*
5. Our pasted R output from `06_targeting.R`, followed by: *"can you create a new readme and put it in there? also for why we chose 1/1 was because we just picked between that and 4/4 without much thought, because both seemed viable. after analysis we determined 1/1 was the more optimal choice"*
6. *"CITE IOW DAAW"* (attached: the DAAW, June 2026)

**Portions of the work affected and extent of assistance:**

* **All R code in `code/`** (`00_setup.R` through `06_targeting.R` and `run_all.R`) was written by Claude. This includes:
  * the data cleaning, which handles the distances typed into the wrong column
  * the sign-table calculation of contrasts, effects and sums of squares, the ANOVA, and the Pareto chart
  * the residual diagnostics, and the sensitivity analysis without run 13 and on the log scale
  * the half-fraction comparison
  * the targeting prediction intervals

  The analysis method, a 2³ sign table with SS = Contrast²/(n·2ᵏ), came from our proposal. Claude implemented it and checked it against `lm()`.
* **The Readme draft** (Sections 1–7) was written by Claude. It contains our data and results, including the cell-mean, ANOVA, diagnostics and targeting tables, and the interpretation. We supplied the reason for the design change (Section 3) and the Lesson 29 shot distances and setting choice (Section 6).
* **GitHub and R setup:** Claude gave step-by-step instructions for running the code in RStudio and for creating and uploading the repository. Claude also diagnosed our working-directory error: unzipping had nested the project folder one level down, so R was looking in the wrong place.
* **Lesson 29 correction:** after we said we fired tension pin 1 / stop pin 1, Claude changed `06_targeting.R` to compare our Lesson 29 average against the prediction for the setting we actually used, not the top-ranked one.
* **Correction of our interpretation:** we initially wrote that 1/1 was the more optimal setting. Claude pointed out that our Lesson 28 data ranks 4/4 slightly higher (closer to 70 in, smaller standard deviation). Claude rewrote Sections 6–7 to say that we picked between two viable settings, and that 1/1 was confirmed on Lesson 29.

**How we used and verified the assistance:** We ran the full codebase in R 4.4.2 on our own computers. We checked that the output matched the tables in this Readme and that the script confirms the hand-calculated effects match `lm()`. We entered our own Lesson 29 data and reran the targeting script. *This assistance significantly helped us with the completion of the project, we were able to convey our findings in a way we would not have been able to without the assistance. It also improved our understanding by walking us through our results*

Anthropic, (https://claude.ai). West Point, NY, 07DEC2026.

Chat GPT, Assistance given to author, CDT Fremgen, AI, Chat GPT conversation to generate slides for presentation

https://chatgpt.com/share/6b1771e2-b8fc-83ea-bad6-2c16ad4e4ab0