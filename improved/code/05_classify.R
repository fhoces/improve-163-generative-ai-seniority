# 05_classify.R: classify keyword-flagged postings as GenAI integrator vacancies or not.
# Paper: Llama 3.1 8B Instruct, temperature 0 (line 5220); the system prompt is printed at lines
# 5223 to 5257 (PDF pp. A.63 to A.64), copied in system_prompt.txt; the user message holds the
# description, the hint SignalDetected and the instruction "Return JSON only." (lines 5221 to 5222,
# switch 6b; its exact wording is not printed); the integrator flag follows switch 6a.
# Reads OUT_DIR/postings_flagged.csv; writes OUT_DIR/classified.csv.
#
# The model sits behind one function argument, model_fn(system, user, model, temperature), which
# returns the model's reply as text. No model is called by this code as shipped:
#   CLASSIFIER_BACKEND unset or "none": stop with a message (the default).
#   CLASSIFIER_BACKEND = "file": source the R file in CLASSIFIER_FILE, which must define model_fn.
#   CLASSIFIER_BACKEND = "stub_every_third": a stub for the made-up test files only; it calls no
#     model and answers integrator 1 for every third posting.
suppressMessages({library(data.table); library(jsonlite)})
code_dir <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))))
source(file.path(code_dir, "switches.R"))

MODEL <- "Llama 3.1 8B Instruct"
TEMPERATURE <- 0

system_prompt <- paste(readLines(file.path(code_dir, "system_prompt.txt"), encoding = "UTF-8"), collapse = "\n")
# The PDF prints the list bullets as en-dashes and one arrow; the authors' source may have had
# "-" and "->" (not stated). Switch prompt_chars: "as_printed" (default) or "ascii".
if (identical(S$prompt_chars, "ascii")) {
  system_prompt <- gsub("–", "-", system_prompt, fixed = TRUE)
  system_prompt <- gsub("→", "->", system_prompt, fixed = TRUE)
}

# Switch 6b: the user message. Default: the description, a line with the hint, the instruction.
user_message <- function(description, signal) {
  paste0(description, "\n\nSignalDetected: ", if (isTRUE(signal)) "true" else "false", "\n\nReturn JSON only.")
}

backend <- Sys.getenv("CLASSIFIER_BACKEND", "none")
if (backend == "none") {
  model_fn <- function(system, user, model, temperature) stop("no model backend set (CLASSIFIER_BACKEND); this plan calls no model")
} else if (backend == "file") {
  source(Sys.getenv("CLASSIFIER_FILE"), local = TRUE)
  stopifnot(exists("model_fn"))
} else if (backend == "stub_every_third") {
  .stub_n <- 0L
  model_fn <- function(system, user, model, temperature) {
    .stub_n <<- .stub_n + 1L
    k <- as.integer(.stub_n %% 3L == 0L)
    sprintf('{"integrator":%d,"user":%d,"role_type":"%s","department":"Technology","confidence":0.5}',
            k, 1L - k, if (k == 1L) "integrator" else "user")
  }
} else stop("unknown CLASSIFIER_BACKEND: ", backend)

# Parse the reply: the first {...} block as JSON; parse_ok = FALSE when it does not parse.
parse_reply <- function(txt) {
  empty <- list(integrator = NA_integer_, user = NA_integer_, role_type = NA_character_,
                department = NA_character_, confidence = NA_real_, parse_ok = FALSE)
  m <- regmatches(txt, regexpr("\\{[\\s\\S]*\\}", txt, perl = TRUE))
  if (length(m) == 0L) return(empty)
  j <- tryCatch(fromJSON(m), error = function(e) NULL)
  if (is.null(j)) return(empty)
  g <- function(x, f) if (is.null(x) || length(x) != 1L) f(NA) else f(x)
  list(integrator = g(j$integrator, as.integer), user = g(j$user, as.integer),
       role_type = g(j$role_type, as.character), department = g(j$department, as.character),
       confidence = g(j$confidence, as.numeric), parse_ok = TRUE)
}

# Switch 6a: which output makes a posting an integrator.
integrator_flag <- function(r) {
  if (S$integrator_rule == "integrator_eq_1") as.integer(!is.na(r$integrator) & r$integrator == 1L)
  else as.integer(!is.na(r$role_type) & r$role_type %in% c("integrator", "both"))
}

classify <- function(posts, model_fn) {
  out <- vector("list", nrow(posts))
  for (i in seq_len(nrow(posts))) {
    reply <- model_fn(system_prompt, user_message(posts$description[i], posts$signal_detected[i]), MODEL, TEMPERATURE)
    r <- parse_reply(reply)
    out[[i]] <- c(list(posting_id = posts$posting_id[i]), r)
  }
  if (length(out) == 0L) return(data.table(posting_id = character(), integrator = integer(), user = integer(),
    role_type = character(), department = character(), confidence = numeric(), parse_ok = logical(), integrator_flag = integer()))
  res <- rbindlist(out)
  res[, integrator_flag := integrator_flag(res)]
  res
}

posts <- fread(file.path(out_dir(), "postings_flagged.csv"), colClasses = list(character = c("posting_id", "firm_id")))
res <- classify(posts, model_fn)
fwrite(res, file.path(out_dir(), "classified.csv"))
cat("05_classify: done\n")
