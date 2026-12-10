# 01_positions.R: clean the vendor's positions.
# Paper (December 1, 2026 version): US positions with seniority levels (lines 640 to 649);
# two downloads mixed by start year (footnote 15, lines 654 to 656); positions with no end
# date are ongoing and the two rules of footnote 20 (lines 728 to 730), switch 6e.
# Reads DATA_DIR/positions.csv; writes OUT_DIR/positions_clean.csv and OUT_DIR/01_counts.csv.
suppressMessages(library(data.table))
code_dir <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))))
source(file.path(code_dir, "switches.R"))

OPEN <- 999999L  # stands for "no end date" in comparisons (ongoing, line 728)
counts <- list()

pos <- read_in(file.path(data_dir(), "positions.csv"), colClasses = "character", na.strings = c("", "NA"))
counts$read <- nrow(pos)

# US positions only.
pos <- pos[country == "US"]
counts$after_us <- nrow(pos)

pos[, start_m := month_index(start_month)]
pos[, end_m := month_index(end_month)]
pos[, seniority := as.integer(seniority)]

# No start month, or an end before the start: dropped (ours, not stated in the paper).
pos <- pos[!is.na(start_m) & !is.na(seniority) & seniority %in% 1:7]
pos <- pos[is.na(end_m) | end_m >= start_m]
counts$after_valid <- nrow(pos)

# Footnote 15: which download each position comes from.
if (S$download_rule == "mixed") {
  cut <- month_index(S$download_cut_month)
  pos <- pos[(start_m < cut & download == S$download_old) | (start_m >= cut & download == S$download_new)]
}
counts$after_download <- nrow(pos)

# Juniors: levels 1 and 2 (Entry, Junior); seniors: 3 and above (lines 647 to 649, 5005 to 5006).
pos[, group := ifelse(seniority <= 2L, "junior", "senior")]
pos[, pid := .I]
pos[, end_eff := fifelse(is.na(end_m), OPEN, end_m)]

# Pairs of positions of the same worker at the same firm (only worker-firms with two or more).
pairs_of <- function(p) {
  multi <- p[, .N, by = .(worker_id, firm_id)][N > 1L]
  a <- p[multi, on = .(worker_id, firm_id), .(worker_id, firm_id, pid, start_m, end_eff, seniority, group)]
  merge(a, a, by = c("worker_id", "firm_id"), allow.cartesian = TRUE, suffixes = c("", ".q"))[pid != pid.q]
}

# Rule 1: a later, more senior position at the same firm ends the earlier one when it starts.
truncate <- function(p) {
  pr <- pairs_of(p)
  if (S$fn20_more_senior == "level") pr <- pr[start_m.q > start_m & seniority.q > seniority]
  else pr <- pr[start_m.q > start_m & group.q == "senior" & group == "junior"]
  # Equal start dates are not "later": both positions are kept as they are.
  cutm <- pr[, .(first_later = min(start_m.q)), by = pid]
  p <- merge(p, cutm, by = "pid", all.x = TRUE)
  new_end <- if (S$fn20_truncate_end == "same_month") p$first_later else p$first_later - 1L
  hit <- !is.na(p$first_later) & new_end < p$end_eff
  counts$truncated <<- sum(hit)
  p[hit, end_eff := new_end[hit]]
  p[, first_later := NULL]
  p[]
}

# Rule 2: a position contained within a later position of the same or lower seniority is dropped.
contain <- function(p) {
  if (S$fn20_contain == "off") { counts$contained <<- 0L; return(p) }
  pr <- pairs_of(p)
  pr <- pr[seniority.q <= seniority & start_m.q <= start_m & end_eff.q >= end_eff]
  if (S$fn20_contain == "later_start") pr <- pr[start_m.q >= start_m]
  # Two identical positions (same span and level) would drop each other: keep the first line.
  same <- pr$start_m.q == pr$start_m & pr$end_eff.q == pr$end_eff & pr$seniority.q == pr$seniority
  pr <- pr[!same | pid.q < pid]
  drop <- unique(pr$pid)
  counts$contained <<- length(drop)
  p[!pid %in% drop]
}

if (S$fn20_order == "truncate_first") { pos <- truncate(pos); pos <- contain(pos) } else { pos <- contain(pos); pos <- truncate(pos) }
counts$kept <- nrow(pos)

pos[, end_m := fifelse(end_eff == OPEN, NA_integer_, end_eff)]
setorder(pos, worker_id, firm_id, start_m, pid)
fwrite(pos[, .(worker_id, firm_id, start_m, end_m, seniority, group)], file.path(out_dir(), "positions_clean.csv"))
fwrite(data.table(step = names(counts), n = unlist(counts)), file.path(out_dir(), "01_counts.csv"))
cat("01_positions: done\n")
