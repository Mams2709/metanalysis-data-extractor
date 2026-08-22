# Example 1: Extract Data from a Single PDF Study
#
# This example shows how to extract study characteristics from a single PDF file
# and display the results.

library(metanalysisExtractor)
library(dplyr)

# Set up API key (do this once per session or add to .Renviron)
Sys.setenv(ANTHROPIC_API_KEY = "your-api-key-here")

# Define the PDF path
pdf_file <- "data/raw_pdfs/study_001.pdf"

# Extract study data
cat("\n=== Extracting Study Data ===")
cat("\nProcessing:", pdf_file, "\n")

result <- extract_study_data(
  pdf_path = pdf_file,
  llm_provider = "claude",
  study_id = "Study_001"
)

# Display results
cat("\n=== Extraction Results ===")
print(result)

# Extract specific fields
cat("\n=== Key Study Information ===")
cat(sprintf(
  "Author: %s

Year: %d
Intervention: %s
Cognitive Functions: %s
Control N: %d
Experimental N: %d
Extraction Confidence: %.2f
Status: %s
",
  result$author,
  result$publication_year,
  result$lifestyle_intervention_type,
  result$cognitive_functions_tested,
  result$control_group_n,
  result$experimental_group_n,
  result$extraction_confidence,
  result$extraction_status
))

# If there are issues, display them
if (!is.na(result$notes)) {
  cat("\nExtraction Notes:", result$notes, "\n")
}
