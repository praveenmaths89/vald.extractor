# vald.extractor (development version)

* Added GitHub Actions workflows for R CMD check and test coverage.

# vald.extractor 0.1.2

## Bug fixes

* `fetch_vald_metadata()` now authenticates against the VALD OAuth token
  endpoint `https://auth.prd.vald.com/oauth/token` and sends
  `audience = "vald-api-external"`, as required since VALD's March 2026
  authentication migration. The retired endpoint
  `https://security.valdperformance.com/connect/token` is no longer used.
* `fetch_vald_metadata()` now respects its `region` argument when building the
  profile and tenant API URLs (previously the Australia East endpoints were
  always used). Invalid region codes now raise an error.
* `standardize_vald_metadata()` now reports a clear error when no profile ID
  column is found (the previous check never triggered).
* `fetch_vald_batch()` now returns empty results instead of failing when no
  tests are found for the requested start date, and resets the `valdr` start
  date on failure.

## Changes

* `fetch_vald_batch()` returns an additional `failed_chunks` element listing
  chunks whose trial download failed, and warns when some chunks failed.
* The minimum `valdr` version is now 2.2.0, the first release that uses the
  new VALD token endpoint.
* Removed the broken R-CMD-check badge from the README.
* Corrected the spelling of Usha Ananthakumar's name in `LICENSE` and the
  package documentation.

# vald.extractor 0.1.1

## Metadata Fix

* Corrected spelling of author name in package metadata.

# vald.extractor 0.1.0

## Initial Release

First CRAN submission of vald.extractor package.

### Core Features

* **Fault-Tolerant Data Extraction**
  - `fetch_vald_batch()`: Chunked trial extraction with configurable batch sizes
  - Automatic error logging without halting entire extraction
  - Support for large datasets (5000+ tests)

* **Metadata Management**
  - `fetch_vald_metadata()`: OAuth2 authentication for profiles and groups
  - `standardize_vald_metadata()`: Unnest group memberships and create unified athlete records
  - `classify_sports()`: Automated sports taxonomy with 15+ sport patterns
  - `patch_metadata()`: Import corrections from Excel/CSV files

* **Data Transformation**
  - `split_by_test()`: Split wide-format data by test type with suffix removal
  - Generic programming support for DRY analysis code
  - Automatic handling of multiple test types (CMJ, DJ, ISO, etc.)

* **Analysis & Visualization**
  - `summary_vald_metrics()`: Generate grouped summary statistics
  - `plot_vald_trends()`: Longitudinal trend visualization
  - `plot_vald_compare()`: Cross-sectional group comparisons
  - Professional ggplot2 themes

### Documentation

* Comprehensive vignette: "End-to-End Pipeline: From API to Multi-Sport Analysis"
* Complete roxygen2 documentation for all exported functions
* Detailed README with use cases and comparison to manual workflow

### Package Infrastructure

* CRAN-compliant DESCRIPTION with proper dependencies
* MIT license
* .Rbuildignore and .gitignore configurations
* Modular code structure (fetch.R, metadata.R, transform.R, visualize.R, utils.R)
