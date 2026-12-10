# 07_estimate.R: equation 7 (Figure 4 panel (a)) in two forms and equation 8 (panel (b)).
# Paper: equation 7, lines 894 to 905: log employment of firm i, group s, quarter t on
# 1{t = j} x Adopt_i x Junior_s, with firm-by-quarter, firm-by-seniority and 2018Q1 size-quartile-
# by-seniority-by-quarter effects; equal to the log-ratio regression with firm and size-quartile-by-
# quarter effects (lines 909 to 911). Equation 8, lines 924 to 930: each group separately with firm
# and size-quartile-by-quarter effects. Reference 2022Q3; firm-quarters with positive junior and
# senior employment, 2018Q1 to 2025Q1; standard errors clustered by firm (lines 978 to 983).
# Size quartile of 2018Q1 employment (line 902); firms with no 2018Q1 employment are a fifth
# category (footnote 26, lines 904 to 905); switch 6i for the cut points and the measure.
# Reads OUT_DIR/panel_quarter.csv, adopters.csv, sample_firms.csv; writes OUT_DIR/fig4a_coefficients.csv,
# fig4b_coefficients.csv, fig4a.pdf, fig4b.pdf, 07_identity_checks.csv.
suppressMessages({library(data.table); library(fixest)})
code_dir <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))))
source(file.path(code_dir, "switches.R"))

panel <- fread(file.path(out_dir(), "panel_quarter.csv"), colClasses = list(character = "firm_id"))
ad <- fread(file.path(out_dir(), "adopters.csv"), colClasses = list(character = "firm_id"))
smp <- fread(file.path(out_dir(), "sample_firms.csv"), colClasses = "character")
panel <- panel[firm_id %chin% smp$firm_id]
panel <- merge(panel, ad[, .(firm_id, adopt)], by = "firm_id")

# Size category (switch 6i): quartiles of 2018Q1 employment, cut points over sample firms with
# positive 2018Q1 employment; firms with none are category 0.
base <- panel[quarter == S$size_base_quarter]
base[, size_x := if (S$size_measure == "emp_all") emp_all else emp_junior + emp_senior]
pos_x <- base[size_x > 0, size_x]
cuts <- quantile(pos_x, probs = seq_len(S$size_n_groups - 1L) / S$size_n_groups, names = FALSE)
base[, sizeq := fifelse(size_x > 0, findInterval(size_x, cuts, left.open = TRUE) + 1L, 0L)]
panel <- merge(panel, base[, .(firm_id, sizeq)], by = "firm_id")

# Estimation sample: 2018Q1 to 2025Q1, firm-quarters with positive junior and senior employment.
qi <- quarter_index(panel$quarter)
est <- panel[qi >= quarter_index(S$first_quarter) & qi <= quarter_index(S$last_quarter) & emp_junior > 0 & emp_senior > 0]
ref <- S$ref_quarter

# Form 1: stacked by seniority group.
long <- rbind(est[, .(firm_id, quarter, sizeq, adopt, junior = 1L, emp = emp_junior)],
              est[, .(firm_id, quarter, sizeq, adopt, junior = 0L, emp = emp_senior)])
long[, adopt_junior := adopt * junior]
fm <- function(txt) as.formula(gsub("REF", ref, txt, fixed = TRUE))
m7 <- feols(fm("log(emp) ~ i(quarter, adopt_junior, ref = 'REF') | firm_id^quarter + firm_id^junior + sizeq^junior^quarter"),
            data = long, cluster = ~firm_id)
# Form 2: log ratio of junior to senior employment.
m7r <- feols(fm("log(emp_junior / emp_senior) ~ i(quarter, adopt, ref = 'REF') | firm_id + sizeq^quarter"),
             data = est, cluster = ~firm_id)
# Equation 8, each group on the same firm-quarters.
m8j <- feols(fm("log(emp_junior) ~ i(quarter, adopt, ref = 'REF') | firm_id + sizeq^quarter"), data = est, cluster = ~firm_id)
m8s <- feols(fm("log(emp_senior) ~ i(quarter, adopt, ref = 'REF') | firm_id + sizeq^quarter"), data = est, cluster = ~firm_id)

# Coefficients in log points (100 x log); 95 percent interval as coefficient +/- 1.96 standard
# errors (ours: the paper does not say whether a normal or t quantile is used).
tab <- function(m, label = NULL) {
  b <- coef(m); s <- se(m)
  q <- sub("^quarter::([0-9]{4}Q[1-4]).*$", "\\1", names(b))
  d <- data.table(quarter = q, coef_lp = 100 * unname(b), se_lp = 100 * unname(s))
  d[, `:=`(ci_low_lp = coef_lp - qnorm(0.975) * se_lp, ci_high_lp = coef_lp + qnorm(0.975) * se_lp)]
  if (!is.null(label)) d[, group := label]
  setorder(d, quarter)
  d[]
}
a <- tab(m7); ar <- tab(m7r); bj <- tab(m8j, "junior"); bs <- tab(m8s, "senior")
fwrite(a, file.path(out_dir(), "fig4a_coefficients.csv"))
fwrite(rbind(bj, bs), file.path(out_dir(), "fig4b_coefficients.csv"))

# Identity checks (lines 909 to 911; panel (b) junior minus senior = panel (a), lines 936 to 938 and 913).
k <- merge(merge(a, ar, by = "quarter", suffixes = c("", ".ratio")),
           merge(bj, bs, by = "quarter", suffixes = c(".j", ".s")), by = "quarter")
chk <- data.table(
  check = c("eq7 stacked vs log ratio, max abs diff of coefficients (log points)",
            "eq8 junior minus senior vs eq7, max abs diff (log points)",
            "quarters with a coefficient", "estimation firm-quarters"),
  value = c(max(abs(k$coef_lp - k$coef_lp.ratio)), max(abs((k$coef_lp.j - k$coef_lp.s) - k$coef_lp)),
            nrow(a), nrow(est)))
chk[, pass := c(value[1] < 1e-8 * 100, value[2] < 1e-8 * 100, NA, NA)]
fwrite(chk, file.path(out_dir(), "07_identity_checks.csv"))
# Standard errors of the two forms side by side (expected equal up to the small-sample factor).
fwrite(k[, .(quarter, se_lp_stacked = se_lp, se_lp_ratio = se_lp.ratio)], file.path(out_dir(), "07_se_side_by_side.csv"))

yr <- function(q) as.integer(substr(q, 1, 4)) + (as.integer(substr(q, 6, 6)) - 1) / 4
pdf(file.path(out_dir(), "fig4a.pdf"), 7, 4.5)
plot(yr(a$quarter), a$coef_lp, pch = 19, ylim = range(c(a$ci_low_lp, a$ci_high_lp, 0)),
     xlab = "", ylab = "Log points, relative to 2022Q3", main = "Junior relative to senior employment (eq. 7)")
arrows(yr(a$quarter), a$ci_low_lp, yr(a$quarter), a$ci_high_lp, angle = 90, code = 3, length = 0.02)
abline(h = 0, lty = 2); abline(v = 2022.75, lty = 3)
invisible(dev.off())
pdf(file.path(out_dir(), "fig4b.pdf"), 7, 4.5)
plot(yr(bj$quarter), bj$coef_lp, pch = 19, col = "firebrick",
     ylim = range(c(bj$ci_low_lp, bj$ci_high_lp, bs$ci_low_lp, bs$ci_high_lp, 0)),
     xlab = "", ylab = "Log points, relative to 2022Q3", main = "Junior and senior employment (eq. 8)")
points(yr(bs$quarter) + 0.05, bs$coef_lp, pch = 17, col = "steelblue")
legend("bottomright", c("Junior", "Senior"), pch = c(19, 17), col = c("firebrick", "steelblue"), bty = "n")
abline(h = 0, lty = 2); abline(v = 2022.75, lty = 3)
invisible(dev.off())
cat("07_estimate: done\n")
