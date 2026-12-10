# 06_adopters.R: the adopter flag.
# Paper: a firm is a GenAI adopter if it posts at least one GenAI integrator vacancy between
# August 2021 and March 2025 (lines 746 to 747); the month of its first integrator posting dates
# adoption (Figure 2, lines 750 to 754).
# Reads OUT_DIR/classified.csv, postings_flagged.csv, sample_firms.csv; writes OUT_DIR/adopters.csv
# (every sample firm: adopt 0 or 1, first_month "YYYY-MM" or empty).
suppressMessages(library(data.table))
code_dir <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))))
source(file.path(code_dir, "switches.R"))

cls <- fread(file.path(out_dir(), "classified.csv"), colClasses = list(character = "posting_id"))
flg <- fread(file.path(out_dir(), "postings_flagged.csv"), select = c("posting_id", "firm_id", "posting_m"),
             colClasses = list(character = c("posting_id", "firm_id")))
smp <- fread(file.path(out_dir(), "sample_firms.csv"), colClasses = "character")

x <- merge(cls[integrator_flag == 1L, .(posting_id)], flg, by = "posting_id")
x <- x[posting_m >= month_index(S$posting_from) & posting_m <= month_index(S$posting_to)]
first <- x[, .(first_m = min(posting_m)), by = firm_id]
ad <- merge(smp, first, by = "firm_id", all.x = TRUE)
ad[, adopt := as.integer(!is.na(first_m))]
ad[, first_month := fifelse(is.na(first_m), NA_character_, sprintf("%04d-%02d", first_m %/% 12L, first_m %% 12L + 1L))]
fwrite(ad[, .(firm_id, adopt, first_month)], file.path(out_dir(), "adopters.csv"))
cat("06_adopters: done\n")
