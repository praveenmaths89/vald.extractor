# Contributing to vald.extractor

Thank you for considering a contribution. vald.extractor is an R package that prepares VALD ForceDecks API data for analysis. The maintainers welcome bug reports, additional sport-taxonomy patterns, tests, and documentation improvements.

## How to report a problem

Open a GitHub issue at https://github.com/praveenmaths89/vald.extractor/issues with:

- Package and R versions (`packageVersion("vald.extractor")`, `R.version.string`)
- Whether the failure is in extraction, metadata, taxonomy, or splitting
- A minimal example that does **not** include client secrets, tenant IDs, or athlete-identifiable data

Credentials must stay in environment variables or a local untracked file. Do not commit `.env` files with secrets.

## Development setup

```r
install.packages(c("devtools", "testthat", "knitr", "rmarkdown"))
devtools::load_all()
devtools::test()
devtools::check()
```

Live API checks require VALD credentials via `valdr::set_credentials()`. Default tests should remain runnable without a network call.

## Pull requests

1. Fork the repository and create a topic branch from `main`.
2. For a new sport string, add a pattern in `classify_sports()` and a unit test with synthetic group names.
3. Keep `valdr` as the authentication/client layer; do not duplicate OAuth in this package.
4. Run `devtools::document()` after changing exported functions.
5. Open a pull request that explains the laboratory or research workflow the change unblocks.

## Support expectations

The authors review issues as time permits. There is no service-level agreement. Questions about the VALD API itself should go to VALD support; this repository covers the open-source pipeline only.
