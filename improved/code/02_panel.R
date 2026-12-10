# 02_panel.R: monthly headcounts by firm and seniority group, quarterly means, and new hires.
# Paper: a worker counts as employed in a month if one of their positions at the firm spans
# that month (line 705, switch 6d); counted separately by seniority, a worker with a junior and
# a senior position in the same month counts in both groups (Table A.3 notes, lines 5005 to 5007);
# quarter = mean of the three months (lines 706 to 707); monthly panel January 2018 to March 2025
# (line 704). Spells allow gaps of up to three months and a hire is the start of a spell
# (lines 708 to 712).
# Reads OUT_DIR/positions_clean.csv; writes OUT_DIR/panel_quarter.csv and OUT_DIR/hires_month.csv.
# Months are expanded by blocks of firms (switch block_firms) so a large file fits in memory.
suppressMessages(library(data.table))
code_dir <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))))
source(file.path(code_dir, "switches.R"))

OPEN <- 999999L
m0 <- month_index("2018-01"); m1 <- month_index("2025-03")
q_first <- quarter_index(S$first_quarter); q_last <- quarter_index(S$last_quarter)
quarters <- vapply(q_first:q_last, function(k) paste0(k %/% 4L, "Q", k %% 4L + 1L), "")

pos <- fread(file.path(out_dir(), "positions_clean.csv"), colClasses = list(character = c("worker_id", "firm_id")))
pos[, end_eff := fifelse(is.na(end_m), OPEN, as.integer(end_m))]

# Months a position spans inside the panel window (switch 6d).
if (S$span_rule == "inclusive") {
  pos[, lo := pmax(start_m, m0)]; pos[, hi := pmin(end_eff, m1)]
} else {
  pos[, lo := pmax(start_m + 1L, m0)]; pos[, hi := pmin(fifelse(end_eff == OPEN, OPEN, end_eff - 1L), m1)]
}

firms <- sort(unique(pos$firm_id))
blocks <- split(firms, ceiling(seq_along(firms) / S$block_firms))
panel_parts <- vector("list", length(blocks))
for (b in seq_along(blocks)) {
  p <- pos[firm_id %chin% blocks[[b]] & lo <= hi]
  n <- p$hi - p$lo + 1L
  idx <- rep(seq_len(nrow(p)), n)
  mm <- data.table(worker_id = p$worker_id[idx], firm_id = p$firm_id[idx], group = p$group[idx],
                   month_m = p$lo[idx] + sequence(n) - 1L)
  by_group <- unique(mm)[, .(emp = .N), by = .(firm_id, group, month_m)]
  by_all <- unique(mm[, .(worker_id, firm_id, month_m)])[, .(emp = .N), by = .(firm_id, month_m)]
  by_all[, group := "all"]
  m <- rbind(by_group, by_all)
  m[, quarter := quarter_label(month_m)]
  # Quarterly mean of the three monthly headcounts; a month with no worker counts as zero.
  qd <- m[, .(emp = sum(emp) / 3), by = .(firm_id, group, quarter)]
  grid <- CJ(firm_id = blocks[[b]], group = c("junior", "senior", "all"), quarter = quarters)
  qd <- qd[grid, on = .(firm_id, group, quarter)]
  qd[is.na(emp), emp := 0]
  panel_parts[[b]] <- dcast(qd, firm_id + quarter ~ group, value.var = "emp")
}
panel <- rbindlist(panel_parts)
setnames(panel, c("junior", "senior", "all"), c("emp_junior", "emp_senior", "emp_all"))
setcolorder(panel, c("firm_id", "quarter", "emp_junior", "emp_senior", "emp_all"))
setorder(panel, firm_id, quarter)
fwrite(panel, file.path(out_dir(), "panel_quarter.csv"))

# Spells of a worker at a firm, all positions (not only the panel window), gaps of up to
# spell_gap_months empty months kept inside one spell (inclusive). A spell start is a new hire.
setorder(pos, worker_id, firm_id, start_m)
pos[, prev_max_end := shift(cummax(end_eff)), by = .(worker_id, firm_id)]
pos[, new_spell := is.na(prev_max_end) | (start_m - prev_max_end - 1L) > S$spell_gap_months]
hires <- pos[new_spell == TRUE, .(hires = .N), by = .(firm_id, month_m = start_m)]
setorder(hires, firm_id, month_m)
fwrite(hires, file.path(out_dir(), "hires_month.csv"))
cat("02_panel: done\n")
