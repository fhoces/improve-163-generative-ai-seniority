# Improvement of "Generative AI as Seniority-Biased Technological Change" (Hosseini and Lichtinger)

Seyed M. Hosseini and Guy Lichtinger, "Generative AI as Seniority-Biased Technological Change: Evidence from U.S. Resume
and Job Posting Data", working paper, version of December 1, 2026.

**What was improved, and how it was checked: see the report, [IMPROVEMENT-REPORT.md](IMPROVEMENT-REPORT.md).**

This repository holds the code of one improvement made by the census of quantitative analyses of AI and the US economy.
It was carried out on 9 December 2026. It holds code, notes and a test generator only. It holds no data, real or made up.

## What is original and what is improved

| Folder | What it holds | Who wrote it |
|---|---|---|
| `original/` | A README: the authors published no code or data, and where we looked | (nothing of the authors' to copy) |
| `improved/` | R code for the chain to the paper's main output, with every unstated choice as a switch, and a test on made-up files | the census project |

## How to get the data

None of the data is in this repository, and none was obtained in the improvement.

- **Resume positions and job postings** of Revelio Labs, which the paper uses (positions with seniority levels, and
  postings with their text). Sold by Revelio Labs, and offered to universities through Wharton Research Data Services
  (WRDS) by subscription: https://wrds-www.wharton.upenn.edu/ and https://www.reveliolabs.com/. A user needs an
  institutional WRDS subscription that includes Revelio, or a licence from the vendor.
- **Firm records** (industry code, used for one sample drop): from the same vendor's firm tables.
- **The classifier model** (Llama 3.1 8B Instruct, temperature 0), which the paper uses to tell integrator postings from
  others: openly licensed by Meta (https://huggingface.co/meta-llama/Llama-3.1-8B-Instruct, access after accepting
  Meta's licence). The code calls no model by itself; a holder plugs one in (see `improved/README.md`).

The layout the code expects is in `improved/code/00_layout.md`. Column names are ours and must be matched to the
vendor's files by whoever holds them.

## Running

R 4.4 with data.table, fixest and jsonlite; Python 3 only for the made-up test. The test, from `improved/`:

    python3 -I test/make_madeup.py test/data
    bash test/run_test.sh
    python3 -I test/check_test.py out

On real data: set `DATA_DIR` to the folder with the three input files and `OUT_DIR` to an output folder, set
`CLASSIFIER_BACKEND=file` with your model function, and run `code/01_positions.R` to `code/07_estimate.R` in order.
