#' Call LLM API for Data Extraction
#'
#' Sends PDF text to Claude or OpenAI with structured extraction prompt.
#'
#' @param pdf_text Character. Extracted PDF text.
#' @param llm_provider Character. Either "claude" or "openai".
#' @param temperature Numeric. LLM temperature.
#' @param max_tokens Numeric. Maximum response tokens.
#' @param timeout Numeric. API timeout in seconds.
#'
#' @return List with extracted structured data.
call_llm_for_extraction <- function(
    pdf_text,
    llm_provider = "claude",
    temperature = 0.2,
    max_tokens = 2000,
    timeout = 60) {
  
  if (llm_provider == "claude") {
    return(call_claude_api(pdf_text, temperature, max_tokens, timeout))
  } else if (llm_provider == "openai") {
    return(call_openai_api(pdf_text, temperature, max_tokens, timeout))
  } else {
    stop("Unknown LLM provider: ", llm_provider)
  }
}

#' Call Claude API
#'
#' @keywords internal
call_claude_api <- function(
    pdf_text,
    temperature = 0.2,
    max_tokens = 2000,
    timeout = 60) {
  
  api_key <- Sys.getenv("ANTHROPIC_API_KEY")
  if (api_key == "") {
    stop("ANTHROPIC_API_KEY environment variable not set")
  }
  
  prompt <- build_extraction_prompt(pdf_text)
  
  tryCatch({
    response <- httr2::request("https://api.anthropic.com/v1/messages") |>
      httr2::req_headers(
        "x-api-key" = api_key,
        "anthropic-version" = "2023-06-01",
        "content-type" = "application/json"
      ) |>
      httr2::req_body_json(list(
        model = "claude-3-sonnet-20240229",
        max_tokens = max_tokens,
        temperature = temperature,
        messages = list(
          list(
            role = "user",
            content = prompt
          )
        )
      )) |>
      httr2::req_timeout(timeout) |>
      httr2::req_perform()
    
    result <- httr2::resp_body_json(response)
    
    # Extract JSON from response
    response_text <- result$content[[1]]$text
    extracted_json <- jsonlite::fromJSON(response_text)
    
    extracted_json$extraction_status <- "success"
    extracted_json$llm_provider <- "claude"
    
    return(extracted_json)
    
  }, error = function(e) {
    logger::log_error("Claude API error: {e$message}")
    return(list(
      extraction_status = "failed",
      error = paste("Claude API error:", e$message)
    ))
  })
}

#' Call OpenAI API
#'
#' @keywords internal
call_openai_api <- function(
    pdf_text,
    temperature = 0.2,
    max_tokens = 2000,
    timeout = 60) {
  
  api_key <- Sys.getenv("OPENAI_API_KEY")
  if (api_key == "") {
    stop("OPENAI_API_KEY environment variable not set")
  }
  
  prompt <- build_extraction_prompt(pdf_text)
  
  tryCatch({
    response <- httr2::request("https://api.openai.com/v1/chat/completions") |>
      httr2::req_headers(
        "Authorization" = paste("Bearer", api_key),
        "Content-Type" = "application/json"
      ) |>
      httr2::req_body_json(list(
        model = "gpt-4-turbo",
        temperature = temperature,
        max_tokens = max_tokens,
        messages = list(
          list(
            role = "system",
            content = "You are an expert research data extractor specializing in cognitive and lifestyle intervention studies. Extract study characteristics from scientific papers and return valid JSON with precise numeric values."
          ),
          list(
            role = "user",
            content = prompt
          )
        )
      )) |>
      httr2::req_timeout(timeout) |>
      httr2::req_perform()
    
    result <- httr2::resp_body_json(response)
    
    # Extract JSON from response
    response_text <- result$choices[[1]]$message$content
    extracted_json <- jsonlite::fromJSON(response_text)
    
    extracted_json$extraction_status <- "success"
    extracted_json$llm_provider <- "openai"
    
    return(extracted_json)
    
  }, error = function(e) {
    logger::log_error("OpenAI API error: {e$message}")
    return(list(
      extraction_status = "failed",
      error = paste("OpenAI API error:", e$message)
    ))
  })
}

#' Build Extraction Prompt
#'
#' Creates the structured prompt for LLM to extract study data specific to
#' cognitive and lifestyle intervention meta-analysis.
#'
#' @keywords internal
build_extraction_prompt <- function(pdf_text) {
  glue::glue(
    "Extract study characteristics from the following scientific paper about lifestyle interventions and cognitive outcomes. Return ONLY valid JSON with these exact fields:\n\n",
    "{{\n",
    '  "author": "string (First name(s) of first author, or \\"FirstName et al.\\" if multiple authors)",\n',
    '  "publication_year": number,\n',
    '  "population_age_range_min": number or null (minimum age in years),\n',
    '  "population_age_range_max": number or null (maximum age in years),\n',
    '  "population_age_mean": number or null (mean age of participants),\n',
    '  "lifestyle_intervention_type": "string (Choose from: physical activity, diet, sleep, cognitive training, emotional regulation, other, combination - if combination or other, specify details)",\n',
    '  "lifestyle_intervention_details": "string or null (Details if intervention is other/combination type)",\n',
    '  "cognitive_functions_tested": "string (List of cognitive functions tested. Choose from: global cognitive performance, working memory, episodic memory, inhibition, cognitive flexibility, attention, other. If other, specify.)",\n',
    '  "cognitive_functions_improved": "string or null (Which cognitive functions showed improvement from intervention)",\n',
    '  "cognitive_functions_not_improved": "string or null (Which cognitive functions showed no improvement)",\n',
    '  "control_group_n": number (sample size of control group),\n',
    '  "intervention_group_mean": number or null (mean outcome value for lifestyle intervention group),\n',
    '  "intervention_group_sd": number or null (standard deviation for lifestyle intervention group),\n',
    '  "experimental_group_n": number (sample size of experimental/intervention group),\n',
    '  "cognitive_outcome_mean": number or null (mean of the cognitive outcome measure),\n',
    '  "cognitive_outcome_sd": number or null (standard deviation of the cognitive outcome measure),\n',
    '  "extraction_confidence": number between 0 and 1,\n',
    '  "notes": "string or null (Any extraction difficulties or clarifications)"\n',
    "}}\n\n",
    "CRITICAL RULES:\n",
    "1. Return ONLY valid JSON, no additional text or explanation\n",
    "2. Author: Use format \\"FirstName et al.\\" if >1 author. Use first author's first name. If initials only, use \\"Initial et al.\\" format\n",
    "3. Use null for any values that cannot be reliably extracted from the paper\n",
    "4. All numeric values must be numbers (not strings)\n",
    "5. Standard deviations and sample sizes must be positive\n",
    "6. For lifestyle_intervention_type: Only use the exact categories listed. Use 'combination' if multiple interventions tested\n",
    "7. For cognitive_functions_tested: List ALL functions mentioned, using exact names from the list\n",
    "8. cognitive_functions_improved/not_improved: Only include functions where the paper explicitly states results\n",
    "9. extraction_confidence: 1.0 = all data found with certainty, 0.5 = some data unclear, 0 = unable to extract\n",
    "10. Look specifically in Results/Findings sections for numerical outcomes\n",
    "11. If multiple cognitive outcomes reported, provide the primary outcome\n\n",
    "PDF TEXT:\n",
    "{pdf_text}"
  )
}