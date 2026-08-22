#' Validate Extracted Study Data
#'
#' Performs quality checks on extracted study characteristics for cognitive
#' and lifestyle intervention meta-analysis.
#' Returns flagged issues for manual review.
#'
#' @param data Data frame or list. Extracted study data.
#' @param output_report Character. Optional path to save validation report.
#'
#' @return Data frame with validation flags and comments.
#' @export
#'
#' @examples
#' \dontrun{
#' validated <- validate_extracted_data(extracted_results)
#' }
validate_extracted_data <- function(data, output_report = NULL) {
  
  if (is.list(data) && !is.data.frame(data)) {
    data <- dplyr::bind_rows(data)
  }
  
  logger::log_info("Validating {nrow(data)} studies")
  
  # Initialize validation columns
  data$validation_status <- "pass"
  data$validation_issues <- NA_character_
  
  # Check 1: Negative standard deviations
  data <- check_negative_sd(data)
  
  # Check 2: Zero or missing sample sizes
  data <- check_sample_sizes(data)
  
  # Check 3: Age range logical order
  data <- check_age_ranges(data)
  
  # Check 4: Confidence scores
  data <- check_confidence_scores(data)
  
  # Check 5: Required fields
  data <- check_required_fields(data)
  
  # Check 6: Lifestyle intervention type validity
  data <- check_intervention_types(data)
  
  # Check 7: Cognitive function validity
  data <- check_cognitive_functions(data)
  
  # Check 8: Outlier detection
  data <- check_outliers(data)
  
  # Summary
  pass_count <- sum(data$validation_status == "pass", na.rm = TRUE)
  flag_count <- sum(data$validation_status == "flag", na.rm = TRUE)
  
  logger::log_info("Validation complete: {pass_count} passed, {flag_count} flagged")
  
  # Export report if requested
  if (!is.null(output_report)) {
    readr::write_csv(data, output_report)
    logger::log_info("Validation report exported to {output_report}")
  }
  
  return(data)
}

#' Check Negative Standard Deviations
#' @keywords internal
check_negative_sd <- function(data) {
  sd_cols <- c("intervention_group_sd", "cognitive_outcome_sd")
  
  for (col in sd_cols) {
    if (col %in% names(data)) {
      negative_sd <- data[[col]] < 0 & !is.na(data[[col]])
      if (any(negative_sd, na.rm = TRUE)) {
        indices <- which(negative_sd)
        for (idx in indices) {
          issue <- paste0(col, " is negative")
          data$validation_issues[idx] <- paste(
            data$validation_issues[idx], issue, sep = "; "
          )
          data$validation_status[idx] <- "flag"
        }
      }
    }
  }
  
  return(data)
}

#' Check Sample Sizes
#' @keywords internal
check_sample_sizes <- function(data) {
  n_cols <- c("control_group_n", "experimental_group_n")
  
  for (col in n_cols) {
    if (col %in% names(data)) {
      invalid_n <- (data[[col]] <= 0 | is.na(data[[col]])) & !is.na(data[[col]])
      if (any(invalid_n, na.rm = TRUE)) {
        indices <- which(invalid_n)
        for (idx in indices) {
          issue <- paste0(col, " is missing or invalid")
          data$validation_issues[idx] <- paste(
            data$validation_issues[idx], issue, sep = "; "
          )
          data$validation_status[idx] <- "flag"
        }
      }
    }
  }
  
  return(data)
}

#' Check Age Ranges
#' @keywords internal
check_age_ranges <- function(data) {
  if ("population_age_range_min" %in% names(data) && 
      "population_age_range_max" %in% names(data)) {
    
    invalid_range <- data$population_age_range_min > data$population_age_range_max &
                     !is.na(data$population_age_range_min) &
                     !is.na(data$population_age_range_max)
    
    if (any(invalid_range, na.rm = TRUE)) {
      indices <- which(invalid_range)
      for (idx in indices) {
        issue <- "Age min > age max"
        data$validation_issues[idx] <- paste(
          data$validation_issues[idx], issue, sep = "; "
        )
        data$validation_status[idx] <- "flag"
      }
    }
  }
  
  return(data)
}

#' Check Confidence Scores
#' @keywords internal
check_confidence_scores <- function(data) {
  if ("extraction_confidence" %in% names(data)) {
    invalid_conf <- (data$extraction_confidence < 0 | 
                     data$extraction_confidence > 1) &
                    !is.na(data$extraction_confidence)
    
    if (any(invalid_conf, na.rm = TRUE)) {
      indices <- which(invalid_conf)
      for (idx in indices) {
        issue <- "Confidence score outside 0-1 range"
        data$validation_issues[idx] <- paste(
          data$validation_issues[idx], issue, sep = "; "
        )
        data$validation_status[idx] <- "flag"
      }
    }
  }
  
  return(data)
}

#' Check Required Fields
#' @keywords internal
check_required_fields <- function(data) {
  required_fields <- c(
    "study_id", "author", "publication_year",
    "control_group_n", "experimental_group_n",
    "lifestyle_intervention_type", "cognitive_functions_tested"
  )
  
  for (field in required_fields) {
    if (field %in% names(data)) {
      missing <- is.na(data[[field]]) | data[[field]] == ""
      if (any(missing)) {
        indices <- which(missing)
        for (idx in indices) {
          issue <- paste0(field, " is missing")
          data$validation_issues[idx] <- paste(
            data$validation_issues[idx], issue, sep = "; "
          )
          data$validation_status[idx] <- "flag"
        }
      }
    }
  }
  
  return(data)
}

#' Check Intervention Type Validity
#' @keywords internal
check_intervention_types <- function(data) {
  valid_types <- c(
    "physical activity", "diet", "sleep", "cognitive training",
    "emotional regulation", "other", "combination"
  )
  
  if ("lifestyle_intervention_type" %in% names(data)) {
    invalid_types <- !tolower(data$lifestyle_intervention_type) %in% tolower(valid_types) &
                     !is.na(data$lifestyle_intervention_type)
    
    if (any(invalid_types)) {
      indices <- which(invalid_types)
      for (idx in indices) {
        issue <- paste0(
          "Invalid intervention type: ",
          data$lifestyle_intervention_type[idx],
          " (must be one of: ",
          paste(valid_types, collapse = ", "),
          ")"
        )
        data$validation_issues[idx] <- paste(
          data$validation_issues[idx], issue, sep = "; "
        )
        data$validation_status[idx] <- "flag"
      }
    }
  }
  
  return(data)
}

#' Check Cognitive Functions Validity
#' @keywords internal
check_cognitive_functions <- function(data) {
  valid_functions <- c(
    "global cognitive performance", "working memory", "episodic memory",
    "inhibition", "cognitive flexibility", "attention", "other"
  )
  
  if ("cognitive_functions_tested" %in% names(data)) {
    # Note: functions_tested can be comma-separated list
    for (idx in seq_len(nrow(data))) {
      if (!is.na(data$cognitive_functions_tested[idx])) {
        functions_list <- strsplit(
          tolower(data$cognitive_functions_tested[idx]),
          ","
        )[[1]]
        functions_list <- trimws(functions_list)
        
        invalid_funcs <- !functions_list %in% tolower(valid_functions)
        
        if (any(invalid_funcs)) {
          invalid_str <- paste(functions_list[invalid_funcs], collapse = ", ")
          issue <- paste0(
            "Invalid cognitive functions: ",
            invalid_str,
            " (valid: ",
            paste(valid_functions, collapse = ", "),
            ")"
          )
          data$validation_issues[idx] <- paste(
            data$validation_issues[idx], issue, sep = "; "
          )
          data$validation_status[idx] <- "flag"
        }
      }
    }
  }
  
  return(data)
}

#' Check for Outliers
#' @keywords internal
check_outliers <- function(data) {
  numeric_cols <- c(
    "intervention_group_mean", "cognitive_outcome_mean",
    "intervention_group_sd", "cognitive_outcome_sd",
    "population_age_mean"
  )
  
  for (col in numeric_cols) {
    if (col %in% names(data)) {
      values <- data[[col]][!is.na(data[[col]])]
      
      if (length(values) >= 3) {
        Q1 <- quantile(values, 0.25, na.rm = TRUE)
        Q3 <- quantile(values, 0.75, na.rm = TRUE)
        IQR <- Q3 - Q1
        
        outliers <- data[[col]] < (Q1 - 3*IQR) | data[[col]] > (Q3 + 3*IQR)
        
        if (any(outliers, na.rm = TRUE)) {
          indices <- which(outliers)
          for (idx in indices) {
            issue <- paste0(col, " is statistical outlier")
            data$validation_issues[idx] <- paste(
              data$validation_issues[idx], issue, sep = "; "
            )
            # Note: Flag but don't necessarily mark as failed - reviewer should inspect
          }
        }
      }
    }
  }
  
  return(data)
}