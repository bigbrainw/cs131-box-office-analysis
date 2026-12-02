# CS131 Box Office Analysis

## TODO

- [ ] Complete the final report with the dataset source, cleaning decisions, methods, findings, limitations, and conclusions.
- [ ] Fill in the team roster and each member's contributions.
- [ ] Review the workflow and cleaning decisions together, then rerun the analysis using the instructor-altered CSV.
- [ ] Convert the finished report to PDF.
- [ ] Prepare the final submission according to the professor's instructions.

A Unix workflow for investigating, cleaning, and analyzing the instructor-altered Movies Box Office Dataset (2000–2024).

## Run

Use a POSIX shell with awk, sort, uniq, cut, sed, iconv, shasum, mktemp, cmp, find, cat, date, dirname, basename, mkdir, and mv. The workflow was verified using the macOS system tools.

Provide the instructor-altered CSV as an external input.

```sh
./analyze.sh '/path/to/enhanced_box_office_data(2000-2024)u (1).csv'
```

An optional second argument specifies a dedicated output directory.

```sh
./analyze.sh '/path/to/input.csv' '/path/to/run-directory'
```

Generated outputs appear in `run/` by default. Existing output directories must have been created by this workflow. Failed runs preserve diagnostics and return a nonzero status.

## Files

- `analyze.sh` orchestrates the workflow.
- `scripts/` contains the awk source files.
- `results/` contains numerical analysis and processing counts from the saved run.
- `tables/` contains yearly, genre, language, rating-band, and top-ten summaries.
- `logs/` contains cleaning, data-quality, runtime, and execution logs. The saved input path is represented as `/path/to/` for portability.
- `diagnostics/` contains missing-value counts, year counts, repeated-title review, and the quarantined original record.

The script produces cleaned CSV, escaped TSV, quarantined records, numerical tables, logs, and `analysis.txt`. The intermediate TSV escapes backslashes, tabs, carriage returns, and newlines. The awk report-rendering helpers are included with the source code.

## Cleaning and verification

The workflow validates UTF-8, CSV quoting, headers, field counts, numeric formats, and ranges. It logs recoverable formatting changes and retains arithmetic discrepancies with explicit quality flags. Optional metadata stays blank, and language summaries group missing codes as Unknown.

The saved instructor-altered input has 5,000 records. The saved run accepts 4,999 and quarantines one malformed record. It identifies 63 revenue discrepancies and five percentage discrepancies. The workflow corrects the year typo supported by neighboring ranks, normalizes a decimal-comma rating, and normalizes title whitespace.

Verification covered repeatability, input preservation, CSV quoting, multiline fields, CRLF, missing final newlines, invalid numeric ranges, duplicate records, missing files, malformed headers, invalid UTF-8, and preservation of prior successful output after failure. The published entry script was also tested independently of the written-report template.

## Dataset source

The original dataset is Movies Box Office Dataset (2000–2024), uploaded by aditya126. The saved results use the instructor-altered course copy. Reproducing those results requires that exact input. [Original dataset](https://www.kaggle.com/datasets/aditya126/movies-box-office-dataset-2000-2024)
