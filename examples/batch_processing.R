# Example 2: Batch Process 130 Studies with Parallel Processing
#
# This example demonstrates how to process all PDF files in a directory,
# using parallel processing for speed, and export results to CSV.

library(metanalysisExtractor)
library(dplyr)
library(logger)

# Configure logging
logger::log_threshold(logger::INFO)
logger::log_appender(logger::appender_console())

# Set up API key
Sys.setenv(ANTHROPIC_API_KEY = "your-api-key-here")

# Directory containing PDF files
pdf_directory <- "data/raw_pdfs"

# Check if directory exists
if (!dir.exists(pdf_directory)) {
  stop("PDF directory not found: ", pdf_directory)
}

# Count PDFs
pdf_files <- list.files(pdf_directory, pattern = "\\.pdf$", ignore.case = TRUE)
cat(sprintf("\nFound %d PDF files to process\n", length(pdf_files)))

# Process all PDFs with parallel processing
cat("\n=== Starting Batch Extraction ===")
start_time <- Sys.time()

results <- batch_extract_studies(
  pdf_directory = pdf_directory,
  llm_provider = "claude",
  output_csv = "results/raw_extraction_results.csv",
  parallel_processing = TRUE,
  n_workers = 4,  # Adjust based on your CPU cores (typically 2-8)
  temperature = 0.2  # Lower temperature for more consistent extraction
)

end_time <- Sys.time()
processing_time <- difftime(end_time, start_time, units = "mins")

cat(sprintf(
  "\n=== Batch Processing Complete ===",
  "Total time: %.2f minutes\n",
  as.numeric(processing_time)
))

# Display summary statistics
cat("\n=== Results Summary ===")
cat(sprintf(
  "Total studies processed: %d
",
  nrow(results)
))

success_count <- sum(results$extraction_status == "success", na.rm = TRUE)
failed_count <- sum(results$extraction_status == "failed", na.rm = TRUE)

cat(sprintf(
  "Successful extractions: %d (%.1f%%)
Failed extractions: %d (%.1f%%)
Mean extraction confidence: %.3f
",
  success_count,
  (success_count / nrow(results)) * 100,
  failed_count,
  (failed_count / nrow(results)) * 100,
  mean(results$extraction_confidence, na.rm = TRUE)
))

# Show intervention type breakdown
cat("\n=== Intervention Types ===")
intervention_breakdown <- table(results$lifestyle_intervention_type)
print(intervention_breakdown)

# Show failed studies for manual review
if (failed_count > 0) {
  cat("\n=== Failed Extractions (requires manual review) ===")
  failed_studies <- results %>%
    filter(extraction_status == "failed") %>%
    select(study_id, pdf_path, error)
  print(failed_studies)
}

cat("\n✓ Results exported to: results/raw_extraction_results.csv\n")
