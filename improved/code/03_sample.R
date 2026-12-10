# 03_sample.R: the sample of firms.
# Paper: firms actively hiring before ChatGPT, at least 20 positions starting at the firm between
# 2020Q1 and 2022Q3 and matched to the postings data (lines 688 to 690, switch 6f); then the drops
# of footnote 19 (lines 722 to 727) in the order of switch 6g: staffing agencies (NAICS 5613),
# no junior or no senior employees in 2022Q3 (switch 6h), no record in the firm data, the largest
# firms ranked over all firms by new hires since 2021 (789 ranked, lines 2912 to 2915), and the
# top 1 percent of postings per new hire in August 2021 to September 2022.
# Reads OUT_DIR/positions_clean.csv, panel_quarter.csv, hires_month.csv, DATA_DIR/postings.csv,
# DATA_DIR/firms.csv; writes OUT_DIR/sample_firms.csv and OUT_DIR/drops.csv.
suppressMessages(library(data.table))
code_dir <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))))
source(file.path(code_dir, "switches.R"))

pos <- fread(file.path(out_dir(), "positions_clean.csv"), select = c("firm_id", "start_m"), colClasses = list(character = "firm_id"))
panel <- fread(file.path(out_dir(), "panel_quarter.csv"), colClasses = list(character = "firm_id"))
hires <- fread(file.path(out_dir(), "hires_month.csv"), colClasses = list(character = "firm_id"))
need_desc <- S$ratio_postings == "with_description"
post <- read_in(file.path(data_dir(), "postings.csv"), colClasses = "character", na.strings = c("", "NA"),
              select = c("firm_id", "posting_month", if (need_desc) "description"))
post[, posting_m := month_index(posting_month)]
firms <- read_in(file.path(data_dir(), "firms.csv"), colClasses = "character", na.strings = c("", "NA"))

in_window <- function(m, from, to) !is.na(m) & m >= month_index(from) & m <= month_index(to)

# Activity rule (switch 6f).
if (S$activity_count == "positions") {
  act <- pos[in_window(start_m, S$activity_from, S$activity_to), .N, by = firm_id]
} else {
  act <- hires[in_window(month_m, S$activity_from, S$activity_to), .(N = sum(hires)), by = firm_id]
}
active <- act[N >= S$activity_min_positions, firm_id]
matched <- if (S$activity_match == "posting_in_window") {
  unique(post[in_window(posting_m, S$posting_from, S$posting_to), firm_id])
} else unique(post$firm_id)
cur <- sort(intersect(active, matched))
n_start <- length(cur)

drop_rule <- function(rule, cur) {
  if (rule == "staffing") {
    st <- firms[!is.na(naics) & startsWith(naics, S$staffing_naics_prefix), firm_id]
    return(intersect(cur, st))
  }
  if (rule == "no_junior_or_senior") {
    q <- panel[quarter == S$check_quarter & firm_id %chin% cur]
    bad <- q[emp_junior <= 0 | emp_senior <= 0, firm_id]
    return(union(bad, setdiff(cur, q$firm_id)))
  }
  if (rule == "no_firm_record") return(setdiff(cur, firms$firm_id))
  if (rule == "largest") {
    h <- hires[in_window(month_m, S$largest_from, S$largest_to), .(h = sum(hires)), by = firm_id]
    setorder(h, -h, firm_id)
    top <- head(h$firm_id, S$largest_n)   # ranked over all firms, not over the sample
    return(intersect(cur, top))
  }
  if (rule == "postings_per_hire") {
    pw <- post[in_window(posting_m, S$ratio_from, S$ratio_to)]
    if (need_desc) pw <- pw[!is.na(description) & nzchar(description)]
    pc <- pw[, .(postings = .N), by = firm_id]
    hc <- hires[in_window(month_m, S$ratio_from, S$ratio_to), .(hires = sum(hires)), by = firm_id]
    r <- merge(data.table(firm_id = cur), pc, by = "firm_id", all.x = TRUE)
    r <- merge(r, hc, by = "firm_id", all.x = TRUE)
    r[is.na(postings), postings := 0L]; r[is.na(hires), hires := 0L]
    r[, ratio := fifelse(hires > 0, postings / hires, fifelse(postings > 0, Inf, 0))]
    if (S$ratio_zero_hires == "skip") r <- r[is.finite(ratio)]
    k <- S$ratio_top_share * length(cur)
    k <- switch(S$ratio_round, up = ceiling(k), nearest = round(k), down = floor(k))
    setorder(r, -ratio, firm_id)
    return(head(r$firm_id, k))
  }
  stop("unknown drop rule: ", rule)
}

drops <- list()
for (i in seq_along(S$drop_order)) {
  rule <- S$drop_order[i]
  d <- drop_rule(rule, cur)
  before <- length(cur)
  cur <- setdiff(cur, d)
  drops[[i]] <- data.table(step = i, rule = rule, before = before, dropped = length(d), left = length(cur))
}
drops <- rbindlist(drops)
fwrite(drops, file.path(out_dir(), "drops.csv"))
fwrite(data.table(firm_id = cur), file.path(out_dir(), "sample_firms.csv"))
fwrite(data.table(step = "active_set", n = n_start), file.path(out_dir(), "03_counts.csv"))
cat("03_sample: done\n")
