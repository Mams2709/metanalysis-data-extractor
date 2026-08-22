# Example 4: Preparing Data for Meta-Analysis in R
#
# This example demonstrates how to take the extracted data and prepare it
# for use with meta-analysis packages like metafor, meta, or metaphor.

library(metanalysisExtractor)
library(dplyr)
library(tidyr)
library(readr)

# Load validated and exported data
cat("\n=== Loading Meta-Analysis Data ===")
meta_data <- read_csv("results/meta_analysis_data.csv")

cat(sprintf("Loaded %d studies\n", nrow(meta_data)))

# Data preparation for meta-analysis
cat("\n=== Preparing Data for Meta-Analysis ===")

meta_ready <- meta_data %>%
  # Keep only studies with complete cognitive outcome data
  filter(
    !is.na(control_group_n),
    !is.na(experimental_group_n),
    !is.na(cognitive_outcome_mean),
    !is.na(cognitive_outcome_sd)
  ) %>%
  # Calculate effect size (Cohen's d)
  mutate(
    # Calculate pooled standard deviation
    pooled_sd = sqrt(
      ((control_group_n - 1) * intervention_group_sd^2 + 
       (experimental_group_n - 1) * cognitive_outcome_sd^2) /
      (control_group_n + experimental_group_n - 2)
    ),
    
    # Cohen's d effect size
    cohen_d = (cognitive_outcome_mean - intervention_group_mean) / pooled_sd,
    
    # Standard error of d
    se_d = sqrt(
      (1/control_group_n + 1/experimental_group_n) + 
      (cohen_d^2 / (2 * (control_group_n + experimental_group_n)))
    ),
    
    # 95% CI for Cohen's d
    ci_lower = cohen_d - 1.96 * se_d,
    ci_upper = cohen_d + 1.96 * se_d
  ) %>%
  # Remove studies with invalid effect sizes
  filter(
    !is.na(cohen_d),
    !is.infinite(cohen_d),
    !is.na(se_d),
    !is.infinite(se_d)
  )

cat(sprintf(
  "\nPrepared %d studies with complete data for meta-analysis\n",
  nrow(meta_ready)
))

# Summary of studies by intervention type
cat("\n=== Studies by Intervention Type ===")
intervention_summary <- meta_ready %>%
  group_by(lifestyle_intervention_type) %>%
  summarise(
    n_studies = n(),
    mean_n_participants = mean(control_group_n + experimental_group_n),
    mean_effect_size = mean(cohen_d, na.rm = TRUE),
    sd_effect_size = sd(cohen_d, na.rm = TRUE)
  )

print(intervention_summary)

# Summary of studies by cognitive function
cat("\n=== Studies by Cognitive Function ===")
cognitive_summary <- meta_ready %>%
  separate_rows(cognitive_functions_improved, sep = ",") %>%
  mutate(cognitive_functions_improved = trimws(cognitive_functions_improved)) %>%
  filter(!is.na(cognitive_functions_improved)) %>%
  group_by(cognitive_functions_improved) %>%
  summarise(
    n_studies = n(),
    mean_effect_size = mean(cohen_d, na.rm = TRUE),
    sd_effect_size = sd(cohen_d, na.rm = TRUE)
  )

print(cognitive_summary)

# Export for metafor package
cat("\n=== Exporting for metafor Package ===")
meta_for_metafor <- meta_ready %>%
  select(
    study_id, author, publication_year,
    lifestyle_intervention_type,
    cognitive_functions_improved,
    cohen_d, se_d,
    ci_lower, ci_upper,
    control_group_n, experimental_group_n
  )

write_csv(
  meta_for_metafor,
  "results/meta_analysis_metafor.csv"
)

cat("✓ Exported to: results/meta_analysis_metafor.csv\n")

# Example: Fit random-effects meta-analysis model
cat("\n=== Example Meta-Analysis (if metafor is installed) ===")

if (require(metafor, quietly = TRUE)) {
  # Random-effects meta-analysis
  model <- rma(
    yi = cohen_d,
    sei = se_d,
    data = meta_ready,
    method = "REML",
    slab = paste(author, publication_year)
  )
  
  cat("\n--- Overall Effect (Random-Effects Model) ---\n")
  print(model)
  
  # Subgroup analysis by intervention type
  cat("\n--- Subgroup Analysis by Intervention Type ---\n")
  subgroup_model <- rma(
    yi = cohen_d,
    sei = se_d,
    mods = ~lifestyle_intervention_type,
    data = meta_ready,
    method = "REML"
  )
  print(subgroup_model)
  
} else {
  cat("Note: Install 'metafor' package for full meta-analysis:\n")
  cat("install.packages('metafor')\n")
}

cat("\n=== Data Preparation Complete ===")
cat(sprintf(
  "\nSummary:
- Total studies: %d
- Studies with complete data: %d
- Mean effect size (Cohen's d): %.3f (SD = %.3f)
- Date range: %d-%d
",
  nrow(meta_data),
  nrow(meta_ready),
  mean(meta_ready$cohen_d, na.rm = TRUE),
  sd(meta_ready$cohen_d, na.rm = TRUE),
  min(meta_ready$publication_year, na.rm = TRUE),
  max(meta_ready$publication_year, na.rm = TRUE)
))
