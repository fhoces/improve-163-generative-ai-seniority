# Data layout the code expects

Every file and variable name below is ours: the paper prints no variable names. The scripts read three CSV files (UTF-8, header line, comma separated) from the folder in the environment variable DATA_DIR and write to the folder in OUT_DIR. Months are written "YYYY-MM". A line in a file that starts with "#" is a comment and is skipped (the made-up test files use one).

## positions.csv (the vendor's positions, one line per position)
- worker_id: the worker's id (text).
- firm_id: the employing firm's id (text).
- start_month: first month of the position, "YYYY-MM". A position with no start month is dropped by 01 (ours; not stated in the paper).
- end_month: last month of the position, "YYYY-MM", or empty. Empty = ongoing (paper line 728).
- seniority: the vendor's seniority level, integer 1 to 7 (1 Entry, 2 Junior, 3 Associate, 4 Manager, 5 Director, 6 Executive, 7 Senior Executive; lines 646 to 647).
- country: country of the position, "US" for the United States.
- download: which download the line comes from, "2025-05" (May 2025) or "2026-04" (April 2026) (footnote 15, lines 654 to 656). A holder of a single download sets switch `download_rule = "none"`.

## postings.csv (the vendor's postings, one line per posting)
- posting_id: the posting's id (text).
- firm_id: the posting firm's id (text, same ids as positions.csv).
- posting_month: month the posting was posted, "YYYY-MM".
- description: the job description text; may be empty (only 156.0 of 196.1 million postings carry one, lines 700 and 721).

## firms.csv (the vendor's firm records, one line per firm)
- firm_id: the firm's id.
- naics: the firm's NAICS code as text (6 digits, or fewer); may be empty. A firm absent from this file has "no record in the firm data" (footnote 19, line 725).

## Files written by the scripts (in OUT_DIR)
- 01: positions_clean.csv (worker_id, firm_id, start_m, end_m, seniority, group). start_m and end_m are integer month indices (year x 12 + month - 1); end_m is empty for ongoing positions; group is "junior" or "senior". Also 01_counts.csv.
- 02: panel_quarter.csv (firm_id, quarter, emp_junior, emp_senior, emp_all): quarterly means of monthly headcounts, 29 quarters 2018Q1 to 2025Q1, zeros kept, every firm in positions_clean.csv. hires_month.csv (firm_id, month_m, hires): spell starts by firm and month, all months, months with no hire left out.
- 03: sample_firms.csv (firm_id), drops.csv (step, rule, dropped, left).
- 04: postings_flagged.csv (posting_id, firm_id, posting_m, signal_detected, keywords, description) and 04_counts.csv.
- 05: classified.csv (posting_id, integrator, user, role_type, department, confidence, parse_ok, integrator_flag).
- 06: adopters.csv (firm_id, adopt, first_month).
- 07: fig4a_coefficients.csv, fig4b_coefficients.csv (quarter, coef_lp, se_lp, ci_low_lp, ci_high_lp; log points = 100 x log), fig4a.pdf, fig4b.pdf, and 07_identity_checks.csv.

## Variables read by each script
- 01: positions.csv: worker_id, firm_id, start_month, end_month, seniority, country, download.
- 02: positions_clean.csv: worker_id, firm_id, start_m, end_m, group.
- 03: positions_clean.csv: firm_id, start_m. panel_quarter.csv: firm_id, quarter, emp_junior, emp_senior. hires_month.csv: firm_id, month_m, hires. postings.csv: firm_id, posting_month (and description when ratio_postings = "with_description"). firms.csv: firm_id, naics.
- 04: postings.csv: posting_id, firm_id, posting_month, description.
- 05: postings_flagged.csv: posting_id, signal_detected, description.
- 06: classified.csv: posting_id, integrator_flag. postings_flagged.csv: posting_id, firm_id, posting_m. sample_firms.csv: firm_id.
- 07: panel_quarter.csv: firm_id, quarter, emp_junior, emp_senior, emp_all. adopters.csv: firm_id, adopt. sample_firms.csv: firm_id.
