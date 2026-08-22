#' Export Data to CSV for Meta-Analysis
#'
#' Converts extracted study data to a clean CSV format suitable for meta-analysis in R.
#'
#' @param data Data frame. Validated extracted study data.
#' @param output_file Character. Path to output CSV file.
#' @param include_validation Logical. Include validation columns? Default: TRUE.
#'  
#' @return Invisibly returns the exported data frame.
#' @export
#'
#' @examples
#' \dontrun{
#' export_to_csv(
#'   data = validated_results,
#'   output_file = "meta_analysis_data.csv"
#' )
#' }
export_to_csv <- function(
    data,
    output_file,
    include_validation = TRUE) {
  
  if (is.list(data) && !is.data.frame(data)) {
    data <- dplyr::bind_rows(data)
  }
  
  # Select core columns for meta-analysis (cognitive + lifestyle intervention focus)
  export_cols <- c(
    "study_id",
    "author",
    "publication_year",
    "population_age_range_min",
    "population_age_range_max",
    "population_age_mean",
    "lifestyle_intervention_type",
    "lifestyle_intervention_details",
    "cognitive_functions_tested",
    "cognitive_functions_improved",
    "cognitive_functions_not_improved",
    "control_group_n",
    "intervention_group_mean",
    "intervention_group_sd",
    "experimental_group_n",
    "cognitive_outcome_mean",
    "cognitive_outcome_sd",
    "extraction_confidence"
  )
  
  if (include_validation) {
    export_cols <- c(
      export_cols,
      "validation_status",
      "validation_issues",
      "notes"
    )
  }
  
  # Filter to available columns
  available_cols <- export_cols[export_cols %in% names(data)]
  
  export_data <- data |>
    dplyr::select(dplyr::all_of(available_cols))
  
  # Write to CSV
  readr::write_csv(export_data, output_file, na = "")
  
  logger::log_info("Exported {nrow(export_data)} studies to {output_file}")
  
  return(invisible(export_data))
}

#' Generate Meta-Analysis Summary
#'
#' Creates a summary report of extracted data for meta-analysis planning,
#' with focus on cognitive and lifestyle intervention characteristics.
#'
#' @param data Data frame. Extracted study data.
#'
#' @return Data frame with summary statistics.
#' @export
meta_analysis_summary <- function(data) {
  if (is.list(data) && !is.data.frame(data)) {
    data <- dplyr::bind_rows(data)
  }
  
  # Count intervention types
  intervention_breakdown <- table(data$lifestyle_intervention_type)
  
  # Count cognitive functions
  cognitive_breakdown <- table(data$cognitive_functions_tested)
  
  summary_stats <- list(
    total_studies = nrow(data),
    successful_extractions = sum(data$extraction_status == "success", na.rm = TRUE),
    mean_confidence = mean(data$extraction_confidence, na.rm = TRUE),
    total_control_participants = sum(data$control_group_n, na.rm = TRUE),
    total_intervention_participants = sum(data$experimental_group_n, na.rm = TRUE),
    year_range = paste(
      min(data$publication_year, na.rm = TRUE),
      "-",
      max(data$publication_year, na.rm = TRUE)
    ),
    intervention_types = paste(names(intervention_breakdown), collapse = ", "),
    cognitive_functions = paste(names(cognitive_breakdown), collapse = ", "),
    validation_issues = sum(data$validation_status == "flag", na.rm = TRUE)
  )
  
  logger::log_info("Meta-analysis summary:")
  logger::log_info("  Total studies: {summary_stats$total_studies}")
  logger::log_info("  Successful extractions: {summary_stats$successful_extractions}")
  logger::log_info("  Mean extraction confidence: {round(summary_stats$mean_confidence, 3)}")
  logger::log_info("  Total control participants: {summary_stats$total_control_participants}")
  logger::log_info("  Total intervention participants: {summary_stats$total_intervention_participants}")
  logger::log_info("  Intervention types: {summary_stats$intervention_types}")
  logger::log_info("  Cognitive functions: {summary_stats$cognitive_functions}")
  
  return(as.data.frame(summary_stats))
}