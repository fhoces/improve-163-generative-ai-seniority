# Improvement report: Generative AI as Seniority-Biased Technological Change

| | |
|---|---|
| Study | Generative AI as Seniority-Biased Technological Change: Evidence from U.S. Resume and Job Posting Data |
| Authors | Seyed M. Hosseini and Guy Lichtinger, working paper |
| Version used | Version of December 1, 2026 (first version August 31, 2025) |
| Census score before | 3 of 7: method described in detail; no code or data published |
| Census score after | 4 of 7: code exists, the data are commercial, so it cannot be run to the paper's result; mark "our code" |
| Date | 9 December 2026 |
| Done by | Claude Opus 5.5, as the agent that wrote the code and as a second agent that advised it and checked the work, under the census project's improvement protocol |
| Cost | 8.88 dollars at list prices (writing the code and its test 4.65; search for materials, advice and checks 4.23). Writing the improvement plan cost 5.57 more (two plans: the first on the May version, then one on the December version) |

## 1. Summary
The paper documents its method in detail, but the authors published no code and no data. This repository adds R code,
written from the December 2026 version, for the whole chain to the paper's main output: from resume positions and job
postings to a firm panel of junior and senior employment, the classification of postings that seek workers to build
generative AI into the firm ("integrators"), and the triple-difference of equation 7 (Figure 4, panel (a)). The data
are sold by a vendor, so the code has run only on made-up files, and the score rises from 3 to 4 of 7, not higher.

## 2. What the authors published
The paper, in several versions, and no code or data. Searched on 9 December 2026: both authors' websites and code
accounts, OSF, Harvard Dataverse, ICPSR and openICPSR, and the paper's preprint page. The search found a newer version
(December 1, 2026), restructured from the May version, and the improvement was planned again on it. Details in
`original/README.md`.

## 3. What was improved
- **Positions to panel** (`improved/code/01_positions.R`, `02_panel.R`, `03_sample.R`): the paper's rules for the two
  downloads, junior and senior levels, open end dates, the two rules of footnote 20 for overlapping positions, monthly
  and quarterly headcounts, the activity rule and the five sample drops of footnote 19, with a drop table.
- **Adopters** (`04_keywords.R`, `05_classify.R`, `06_adopters.R`): the 30 keywords of footnote 21, the printed
  classifier prompt kept word for word, the model placed behind one function argument so a holder can plug in the
  model the paper names, and the adopter flag with the month of the first integrator posting.
- **Estimates** (`07_estimate.R`): firm size groups, equation 7 in its stacked form and in its log-ratio form,
  equation 8 for each group, errors clustered by firm, with the coefficients of Figure 4 written out.
- **Every unstated choice as a switch** (`code/switches.R`, documented in `improved/CHOICES.md` with its paper line).

## 4. How it was checked
- A test on made-up files (`improved/test/`), run by the agent that wrote the code and again by the second agent from a
  fresh copy of this repository: all checks pass. Equation 7's two forms agree to 1e-8, and junior minus senior from
  equation 8 equals equation 7 to 1e-8 in every quarter, as the paper says they must. The drop table has the five
  drops in order. Both rules of footnote 20 fire. A separate hand count of employment for three firms equals the panel.
- The same test with one alternative value for every switch at once: both identities hold.
- The keyword list holds exactly 30 entries and passes a five-string self-test. The prompt file equals the printed
  prompt after white space.
- No check against the paper's numbers was possible: the code has never run on the real data. `improved/README.md`
  lists the printed counts and estimates a holder of the data can compare with.

## 5. What it does not do
- It does not reproduce the paper's results. It has never run on the authors' data, and it calls no model by itself.
- The made-up test outputs are not results and are not kept in this repository.
- It does not build the synthetic difference-in-differences of Figure 5 (the runner-up output).

## 6. Choices the paper does not state
Each is a switch with a default and alternatives (`improved/CHOICES.md`). The main ones: which field of the classifier's
answer marks an integrator (default the "integrator" field, as the text counts 109,593 integrators by it); how a
position nested inside another of the same or lower seniority is found (default: nested whatever the start order, since
the sentence before already handles positions that start later); whether a month counts when a position covers part of
it; the order of the five sample drops; and the size groups (2018 quartiles over firms with employment, firms with none
a fifth group, footnote 26).

## 7. How to get the data
None of the data is in this repository, and none was obtained in the improvement. The resume positions, job postings and
firm records are sold by Revelio Labs and offered to universities through WRDS by subscription. The classifier model the
paper names (Llama 3.1 8B Instruct) is openly licensed by Meta. Details in the top README.

## 8. How to run it
R 4.4 with data.table, fixest and jsonlite; Python 3 for the made-up test. The commands are in the top README.

## 9. Files
- `original/`: a README on what the authors published (no code or data) and where we looked.
- `improved/`: the code, the switches, the test, the code's README (scripts, inputs, the printed targets) and notes.
