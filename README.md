# Meta-Analysis Data Extractor - Cognitive & Lifestyle Interventions

An R tool for AI-assisted extraction of study characteristics from scientific PDF papers focusing on **cognitive outcomes and lifestyle interventions** for meta-analysis workflows.

## Features

- 🧠 **Cognitive Function Focus**: Extracts specific cognitive domains (working memory, episodic memory, inhibition, cognitive flexibility, attention, global cognitive performance)
- 🏃 **Lifestyle Intervention Types**: Captures physical activity, diet, sleep, cognitive training, emotional regulation, and combinations
- 📊 **Structured Data**: Automatically extracts means, standard deviations, sample sizes, and outcome measures
- 🤖 **AI-Powered**: Uses Claude/OpenAI APIs with domain-specific prompts for accurate extraction
- 📦 **Batch Processing**: Process ~130 studies efficiently with parallel processing
- ✅ **Quality Control**: Built-in validation for data consistency and outlier detection
- 📈 **Meta-Analysis Ready**: CSV export formatted for immediate use in R meta-analysis packages

## Installation

### Prerequisites

- R >= 4.1.0
- API Key from Claude (Anthropic) or OpenAI

### Install Package

```r
# Install dependencies
install.packages(c("pdftools", "httr2", "jsonlite", "dplyr", "tidyr", "readr", "glue", "logger"))

# Install this package from GitHub
devtools::install_github("Mams2709/metanalysis-data-extractor")
```

## Quick Start

### 1. Set up API credentials

Set your LLM API key as an environment variable:

```r
# Option A: Claude (Anthropic) - Recommended for accuracy
Sys.setenv(ANTHROPIC_API_KEY = "your-anthropic-api-key")

# Option B: OpenAI
Sys.setenv(OPENAI_API_KEY = "your-openai-api-key")
```

Or add to your `.Renviron` file:

```
ANTHROPIC_API_KEY=your-anthropic-api-key
```

### 2. Extract data from a single PDF

```r
library(metanalysisExtractor)

# Extract study data from PDF
result <- extract_study_data(
  pdf_path = "path/to/study.pdf",
  llm_provider = "claude",  # or "openai"
  study_id = "Study_001"
)

print(result)
```

### 3. Batch process 130 studies

```r
# Process all PDFs in a directory
results <- batch_extract_studies(
  pdf_directory = "path/to/pdf_folder",
  llm_provider = "claude",
  output_csv = "extracted_data.csv",
  parallel_processing = TRUE,
  n_workers = 4  # Adjust based on your CPU cores
)
```

### 4. Validate and export

```r
# Validate extracted data
validated_data <- validate_extracted_data(results)

# Export to CSV for meta-analysis
export_to_csv(
  data = validated_data,
  output_file = "meta_analysis_data.csv"
)

# Get summary statistics
summary <- meta_analysis_summary(validated_data)
print(summary)
```

## Extracted Fields

The tool extracts the following study characteristics:

| Field | Description | Type | Values |
|-------|-------------|------|--------|
| `author` | First author name or "FirstName et al." | character | String |
| `publication_year` | Year of publication | numeric | YYYY |
| `population_age_range_min` | Minimum participant age | numeric | Age in years |
| `population_age_range_max` | Maximum participant age | numeric | Age in years |
| `population_age_mean` | Mean age of participants | numeric | Age in years |
| `lifestyle_intervention_type` | Type of intervention tested | character | physical activity, diet, sleep, cognitive training, emotional regulation, combination, other |
| `lifestyle_intervention_details` | Details for combination/other types | character | Description |
| `cognitive_functions_tested` | All cognitive domains assessed | character | global cognitive performance, working memory, episodic memory, inhibition, cognitive flexibility, attention, other |
| `cognitive_functions_improved` | Functions showing improvement | character | Comma-separated list |
| `cognitive_functions_not_improved` | Functions showing no improvement | character | Comma-separated list |
| `control_group_n` | Control group sample size | numeric | N ≥ 0 |
| `intervention_group_mean` | Mean outcome for intervention group | numeric | Numeric value |
| `intervention_group_sd` | SD for intervention group | numeric | SD ≥ 0 |
| `experimental_group_n` | Experimental group sample size | numeric | N ≥ 0 |
| `cognitive_outcome_mean` | Mean of cognitive outcome measure | numeric | Numeric value |
| `cognitive_outcome_sd` | SD of cognitive outcome measure | numeric | SD ≥ 0 |
| `extraction_confidence` | Confidence score for extraction | numeric | 0 to 1 |
| `notes` | Additional extraction notes | character | String |

## Data Quality Checks

The validation function performs:

- ✓ No negative standard deviations
- ✓ No zero/missing sample sizes
- ✓ Age ranges in logical order (min ≤ max)
- ✓ Confidence scores between 0 and 1
- ✓ Valid intervention type (must be from predefined list)
- ✓ Valid cognitive functions (must be from predefined list)
- ✓ Required fields populated (author, year, group sizes, intervention type, cognitive functions)
- ✓ Outlier detection for means and SDs

## Configuration

Create a configuration file at the top of your script:

```r
# config/extraction_settings.R
EXTRACTION_CONFIG <- list(
  llm_provider = "claude",
  model = "claude-3-sonnet-20240229",
  temperature = 0.2,     # Lower = more consistent, higher = more creative
  max_tokens = 2000,     # Increase if responses are truncated
  timeout = 60,          # Seconds to wait for API response
  retry_attempts = 3,    # Number of retries on API failure
  log_level = "INFO"
)
```

## Performance & Cost Estimates

| Metric | Value |
|--------|-------|
| Single study extraction | 5-10 seconds (including API latency) |
| Batch of 130 studies | 10-15 minutes (with 4 parallel workers) |
| Cost per study | ~$0.05-0.15 (Claude), ~$0.03-0.10 (GPT-4) |
| Total cost for 130 studies | ~$6.50-19.50 |

**Optimization tips:**
- Use `parallel_processing = TRUE` with appropriate `n_workers` based on CPU cores
- Increase `n_workers` for faster processing (e.g., 8-16 on modern systems)
- Consider using Claude for better accuracy on scientific text

## Usage Examples

See the `examples/` directory for complete workflows:

### Basic Single Study
```r
source("examples/run_extraction.R")
```

### Batch Processing 130 Studies
```r
source("examples/batch_processing.R")
```

### Full Workflow with Validation
```r
source("examples/validation_workflow.R")
```

### Preparing Data for Meta-Analysis
```r
source("examples/meta_analysis_prep.R")
```

## Troubleshooting

### API Authentication Issues

```r
# Check if API key is set
Sys.getenv("ANTHROPIC_API_KEY")

# If empty, set it:
Sys.setenv(ANTHROPIC_API_KEY = "sk-ant-...")
```

### PDF Text Extraction Problems

Some PDFs are image-based (scanned documents) and require OCR:

```r
# Extract and inspect raw text
raw_text <- extract_text_from_pdf("study.pdf")
cat(raw_text)  # Check if text is readable

# If text is unreadable, consider OCR tools like:
# - tesseract (system library)
# - pdfplumber with OCR support
```

### Low Confidence Extractions

Manually review studies with `extraction_confidence < 0.7`:

```r
low_confidence <- validated_data %>%
  filter(extraction_confidence < 0.7)

print(low_confidence)
```

Adjust extraction prompts in `R/llm_interface.R` for domain-specific improvements.

## Meta-Analysis Workflow Integration

Once data is exported to CSV, use with popular R meta-analysis packages:

```r
library(metafor)

# Load extracted data
meta_data <- read.csv("meta_analysis_data.csv")

# Calculate effect sizes (e.g., Cohen's d)
meta_data <- meta_data %>%
  mutate(
    # Cohen's d calculation
    cohen_d = (cognitive_outcome_mean) / cognitive_outcome_sd,
    se_d = sqrt(1/control_group_n + 1/experimental_group_n)
  )

# Fit random-effects meta-analysis model
model <- rma(yi = cohen_d, 
             sei = se_d, 
             data = meta_data,
             method = "REML")

summary(model)
```

## Contributing

Contributions welcome! Please:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Citation

If you use this tool in your research, please cite:

```bibtex
@software{metanalysis_extractor_2024,
  title = {Meta-Analysis Data Extractor: AI-Assisted Extraction of Cognitive and Lifestyle Intervention Studies},
  author = {Researcher, Your Name},
  year = {2024},
  url = {https://github.com/Mams2709/metanalysis-data-extractor}
}
```

## License

MIT License - see LICENSE file for details

## Support

For issues, questions, or suggestions:
- Open an [Issue](https://github.com/Mams2709/metanalysis-data-extractor/issues)
- Check existing [Issues](https://github.com/Mams2709/metanalysis-data-extractor/issues?q=is%3Aissue) for solutions

## Disclaimer

This tool uses AI models (Claude/OpenAI) for data extraction. While we implement quality checks and validation, **extracted data should always be verified by domain experts before use in meta-analysis**. The tool aims to accelerate the screening and extraction process but does not replace manual review.
