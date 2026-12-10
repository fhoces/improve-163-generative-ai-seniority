# Switches for every step the paper states without all its parameters.
# Defaults follow the improvement plan (items 6a to 6i). Paper line numbers are lines
# of the December 1, 2026 text. See CHOICES.md for the alternatives.
# To change a switch for one run without editing this file, point the environment
# variable SWITCHES_FILE at an R file that assigns new values into S, e.g. S$activity_min_positions <- 2.

S <- list(
  # Footnote 15 (lines 654 to 656): positions starting before 2015 from the May 2025
  # download, from 2015 on from the April 2026 download. "none" keeps every line.
  download_rule = "mixed",            # "mixed" | "none"
  download_old = "2025-05",
  download_new = "2026-04",
  download_cut_month = "2015-01",

  # 6e, footnote 20 (lines 728 to 730).
  fn20_order = "truncate_first",      # "truncate_first" | "contain_first"
  fn20_more_senior = "level",         # "level" (1 to 7) | "group" (junior to senior only)
  fn20_truncate_end = "same_month",   # cut position ends in the start month of the later one | "month_before"
  fn20_contain = "any_order",         # "any_order": dropped if inside a position of the same or lower level,
                                      #   whatever the start order | "later_start": container starts on or after
                                      #   the contained one (literal reading: fires on start ties only) | "off"

  # 6d (line 705): a position spans a month if start <= month <= end (open end = ongoing).
  span_rule = "inclusive",            # "inclusive" | "full_months" (start and end months not counted)

  # Spells (lines 708 to 712): gaps of up to three months kept in one spell (inclusive).
  spell_gap_months = 3,

  # 6f (lines 688 to 690): activity rule.
  activity_min_positions = 20,
  activity_from = "2020-01", activity_to = "2022-09",     # 2020Q1 to 2022Q3
  activity_count = "positions",       # "positions" | "new_hires" (spell starts)
  activity_match = "posting_in_window", # "posting_in_window" (at least one posting Aug 2021 to Mar 2025) | "any_posting"

  # 6g (lines 722 to 727, 2912 to 2915): order and base of the drops of footnote 19.
  drop_order = c("staffing", "no_junior_or_senior", "no_firm_record", "largest", "postings_per_hire"),
  staffing_naics_prefix = "5613",
  largest_n = 789,                    # ranked over all firms by new hires since January 2021
  largest_from = "2021-01", largest_to = "2025-03",
  ratio_top_share = 0.01,             # top 1 percent of postings per new hire
  ratio_from = "2021-08", ratio_to = "2022-09",
  ratio_round = "up",                 # "up" | "nearest" | "down"
  ratio_zero_hires = "rank_top",      # firms with postings and no hire in the window: "rank_top" (ratio infinite) | "skip"
  ratio_postings = "all",             # "all" postings | "with_description"

  # 6h (line 722): no junior or no senior employees in 2022Q3, on the quarterly mean.
  check_quarter = "2022Q3",

  # 6c (lines 731 to 734, 759 to 760): keyword matching for the 27 terms other than LLM, GPT and RAG.
  kw_other_match = "substring",       # "substring" | "whole_word"
  kw_gen_ai_also_genai = FALSE,       # TRUE: "Gen AI" also matches "GenAI"
  posting_from = "2021-08", posting_to = "2025-03",

  # 6b (lines 5221 to 5222): the user message has one coded form (see user_message() in 05_classify.R).
  prompt_chars = "as_printed",        # "as_printed" (en-dash bullets and arrow of the PDF) | "ascii" ("-" and "->")

  # 6a (lines 737 to 740, 5238, 5246 to 5251): which output makes a posting an integrator.
  integrator_rule = "integrator_eq_1", # "integrator_eq_1" | "role_type_integrator_or_both"

  # 6i (lines 902, 904 to 905): size quartiles of 2018Q1 employment.
  size_base_quarter = "2018Q1",
  size_measure = "emp_all",           # "emp_all" (all workers counted once) | "junior_plus_senior"
  # Cut points: over sample firms with positive 2018Q1 employment (one coded value, no alternative).
  size_n_groups = 4,

  # Equation 7 and 8 (lines 894 to 905, 924 to 930, 978 to 983).
  first_quarter = "2018Q1", last_quarter = "2025Q1", ref_quarter = "2022Q3",

  # Block size for the monthly expansion in 02 (firms per block).
  block_firms = 5000
)

sw_file <- Sys.getenv("SWITCHES_FILE")
if (nzchar(sw_file)) source(sw_file, local = TRUE)

# Helpers shared by the scripts.
month_index <- function(x) {
  x <- as.character(x)
  out <- rep(NA_integer_, length(x))
  ok <- !is.na(x) & grepl("^[0-9]{4}-[0-9]{2}$", x)
  out[ok] <- as.integer(substr(x[ok], 1, 4)) * 12L + as.integer(substr(x[ok], 6, 7)) - 1L
  out
}
quarter_label <- function(m) paste0(m %/% 12L, "Q", (m %% 12L) %/% 3L + 1L)
quarter_index <- function(q) as.integer(substr(q, 1, 4)) * 4L + as.integer(substr(q, 6, 6)) - 1L
data_dir <- function() { d <- Sys.getenv("DATA_DIR"); if (!nzchar(d)) stop("set DATA_DIR"); d }
out_dir <- function() { d <- Sys.getenv("OUT_DIR"); if (!nzchar(d)) stop("set OUT_DIR"); dir.create(d, FALSE, TRUE); d }
# Read an input CSV; a first line starting with "#" (the made-up files carry one) is skipped.
read_in <- function(path, ...) {
  first <- readLines(path, n = 1L)
  data.table::fread(path, skip = if (length(first) && startsWith(first, "#")) 1L else 0L, header = TRUE, ...)
}
