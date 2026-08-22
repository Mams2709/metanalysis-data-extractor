# Example 3: Full Validation Workflow
#
# This example shows how to validate extracted data, identify issues,
# and prepare data for meta-analysis.

library(metanalysisExtractor)
library(dplyr)
library(readr)
library(logger)

# Configure logging
logger::log_threshold(logger::INFO)
logger::log_appender(logger::appender_console())

# Load previously extracted data (or extract new)
cat("\n=== Loading Extracted Data ===")
extracted_data <- read_csv("results/raw_extraction_results.csv")

cat(sprintf(
  "Loaded %d studies\nSuccessful extractions: %d\n",
  nrow(extracted_data),
  sum(extracted_data$extraction_status == "success", na.rm = TRUE)
))

# Filter to only successful extractions
data_to_validate <- extracted_data %>%
  filter(extraction_status == "success")

cat(sprintf("\nValidating %d successful extractions...\n", nrow(data_to_validate)))

# Validate data quality
cat("\n=== Running Data Validation ===")
validated_data <- validate_extracted_data(
  data = data_to_validate,
  output_report = "results/validation_report.csv"
)

# Summary of validation results
cat("\n=== Validation Summary ===")
pass_count <- sum(validated_data$validation_status == "pass", na.rm = TRUE)
flag_count <- sum(validated_data$validation_status == "flag", na.rm = TRUE)

cat(sprintf(
  "Passed validation: %d (%.1f%%)
Flagged for review: %d (%.1f%%)
",
  pass_count,
  (pass_count / nrow(validated_data)) * 100,
  flag_count,
  (flag_count / nrow(validated_data)) * 100
))

# Show flagged studies
if (flag_count > 0) {
  cat("\n=== Studies Flagged for Manual Review ===")
  flagged <- validated_data %>%
    filter(validation_status == "flag") %>%
    select(study_id, author, validation_issues)
  
  # Print each flagged study
  for (i in 1:nrow(flagged)) {
    cat(sprintf(
      "\n  %d. %s (%s)
     Issues: %s
",
      i,
      flagged$study_id[i],
      flagged$author[i],
      flagged$validation_issues[i]
    ))
  }
}

# Data quality statistics
cat("\n=== Data Quality Statistics ===")

# Check for missing critical values
critical_fields <- c(
  "control_group_n", "experimental_group_n",
  "cognitive_outcome_mean", "cognitive_outcome_sd"
)

for (field in critical_fields) {
  if (field %in% names(validated_data)) {
    missing <- sum(is.na(validated_data[[field]]) | 
                   validated_data[[field]] == "")
    pct <- (missing / nrow(validated_data)) * 100
    cat(sprintf(
      "  %s: %d missing (%.1f%%)\n",
      field, missing, pct
    ))
  }
}

# Extraction confidence distribution
cat("\n=== Extraction Confidence Distribution ===")
conf_summary <- validated_data %>%
  mutate(
    confidence_level = case_when(
      extraction_confidence >= 0.9 ~ "Very High (0.9-1.0)",
      extraction_confidence >= 0.7 ~ "High (0.7-0.9)",
      extraction_confidence >= 0.5 ~ "Moderate (0.5-0.7)",
      extraction_confidence >= 0.3 ~ "Low (0.3-0.5)",
      TRUE ~ "Very Low (<0.3)"
    )
  ) %>%
  group_by(confidence_level) %>%
  summarise(count = n(), pct = (n() / nrow(validated_data)) * 100)

print(conf_summary)

# Export cleaned data for meta-analysis
cat("\n=== Exporting Cleaned Data ===")
export_to_csv(
  data = validated_data,
  output_file = "results/meta_analysis_data.csv",
  include_validation = TRUE
)

cat("✓ Meta-analysis ready data exported to: results/meta_analysis_data.csv\n")
cat("✓ Validation report exported to: results/validation_report.csv\n")

# Generate summary statistics
cat("\n=== Meta-Analysis Summary ===")
summary_stats <- meta_analysis_summary(validated_data)
print(summary_stats)
