# 04_keywords.R: flag postings whose description holds a GenAI keyword.
# Paper: postings from August 2021 to March 2025 (line 653); the 30 keywords of footnote 21
# (lines 731 to 734 and 759); matching is case-insensitive and LLM, GPT and RAG match only as
# whole words (lines 759 to 760); the other terms follow switch 6c. The hint SignalDetected of
# the classifier's user message (lines 5221 to 5222) is set by the same list (switch 6b).
# Reads DATA_DIR/postings.csv; writes OUT_DIR/postings_flagged.csv and OUT_DIR/04_counts.csv.
# Run with --selftest to run the unit test on typed strings only.
suppressMessages(library(data.table))
code_dir <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))))
source(file.path(code_dir, "switches.R"))

# Footnote 21, typed in the order printed. "Azure OpenAI" is split over a page break in the text
# (line 734 ends with "Azure", line 759 starts with "OpenAI") and is one keyword.
KEYWORDS <- c("Copilot", "Claude", "Gemini", "large language model", "LLM", "generative AI",
              "ChatGPT", "Chat GPT", "Gen AI", "GPT", "GPT integration", "LangChain", "RAG",
              "retrieval-augmented generation", "retrieval augmented generation", "vector embeddings",
              "vector database", "transformer-based model", "prompt engineering", "prompt design",
              "LlamaIndex", "Pinecone", "Weaviate", "Milvus", "OpenAI API", "Anthropic Claude API",
              "Azure OpenAI", "Google Vertex AI Generative", "HuggingFace Transformers", "RetrievalQA")
WHOLE_WORD <- c("LLM", "GPT", "RAG")   # line 760
stopifnot(length(KEYWORDS) == 30L, all(WHOLE_WORD %in% KEYWORDS), !anyDuplicated(tolower(KEYWORDS)))

# Returns, for each text, the keywords found (character vector of matches joined by "|", "" if none).
match_keywords <- function(text, s = S) {
  low <- tolower(ifelse(is.na(text), "", text))
  hits <- matrix(FALSE, length(low), length(KEYWORDS))
  for (k in seq_along(KEYWORDS)) {
    kw <- tolower(KEYWORDS[k])
    if (KEYWORDS[k] %in% WHOLE_WORD || s$kw_other_match == "whole_word") {
      pat <- paste0("\\b", gsub("([.+*?^$()\\[\\]{}|\\\\])", "\\\\\\1", kw, perl = TRUE), "\\b")
      hits[, k] <- grepl(pat, low, perl = TRUE)
    } else {
      hits[, k] <- grepl(kw, low, fixed = TRUE)
    }
    if (KEYWORDS[k] == "Gen AI" && isTRUE(s$kw_gen_ai_also_genai)) hits[, k] <- hits[, k] | grepl("genai", low, fixed = TRUE)
  }
  out <- apply(hits, 1L, function(h) paste(KEYWORDS[h], collapse = "|"))
  names(out) <- names(text)
  out
}

selftest <- function() {
  t <- c(fragrance = "Fragrance sales associate", chatgpt = "Uses ChatGPT daily",
         llm = "Build llm-based tools", gpts = "Custom GPTs for staff", genai = "GenAI strategy lead")
  s0 <- S; s0$kw_other_match <- "substring"; s0$kw_gen_ai_also_genai <- FALSE   # the defaults of switch 6c
  m <- match_keywords(t, s0)
  stopifnot(m["fragrance"] == "",                     # RAG only as a whole word
            m["chatgpt"] == "ChatGPT",                # matches through ChatGPT, not through GPT
            m["llm"] == "LLM",                        # the hyphen is a word boundary
            m["gpts"] == "")                          # GPT only as a whole word
  stopifnot(m["genai"] == "")                         # default of switch 6c: "Gen AI" does not match "GenAI"
  s2 <- s0; s2$kw_gen_ai_also_genai <- TRUE
  stopifnot(match_keywords(t["genai"], s2) == "Gen AI")  # alternative of switch 6c
  cat("04_keywords selftest: all 5 strings pass (and the GenAI alternative)\n")
}

if ("--selftest" %in% commandArgs(TRUE)) { selftest(); quit(save = "no") }
selftest()

post <- read_in(file.path(data_dir(), "postings.csv"), colClasses = "character", na.strings = c("", "NA"))
post[, posting_m := month_index(posting_month)]
post <- post[!is.na(posting_m) & posting_m >= month_index(S$posting_from) & posting_m <= month_index(S$posting_to)]
n_window <- nrow(post)
post <- post[!is.na(description) & nzchar(trimws(description))]
n_desc <- nrow(post)
post[, keywords := match_keywords(description)]
flag <- post[keywords != ""]
flag[, signal_detected := TRUE]   # switch 6b: the hint is set by the same 30 keywords
fwrite(flag[, .(posting_id, firm_id, posting_m, signal_detected, keywords, description)],
       file.path(out_dir(), "postings_flagged.csv"))
fwrite(data.table(step = c("postings_in_window", "with_description", "with_keyword"),
                  n = c(n_window, n_desc, nrow(flag))), file.path(out_dir(), "04_counts.csv"))
cat("04_keywords: done\n")
