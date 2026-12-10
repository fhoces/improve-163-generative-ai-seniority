# Code for the main output of Hosseini and Lichtinger, "Generative AI as Seniority-Biased Technological Change" (December 1, 2026 version)

This folder holds code written from the paper by the AI and the economy census project. The authors published no code and no data. The code has never been run on the authors' data: the resume positions and job postings come from a commercial vendor (accessed by the authors through WRDS), and the project holds no access. It has been run only on made-up files (test/), to show that it executes and that two identities of the paper hold.

Main output: the triple-difference coefficient of equation 7 in 2025Q1, the last point of Figure 4 panel (a), printed as -11.5 log points, 95 percent interval [-12.3, -10.7] (Table A.1, main specification).

## Scripts (code/), run in this order
Each script reads DATA_DIR (the three input files) or OUT_DIR (earlier outputs) and writes to OUT_DIR. code/switches.R holds every switch; SWITCHES_FILE can point to an R file that changes some for one run.

- 01_positions.R: keeps US positions, applies the download rule, sets juniors (levels 1 and 2) and seniors (3 and above), treats a missing end date as ongoing, and applies the two rules of footnote 20 (truncation by a later, more senior position; the drop of nested positions).
- 02_panel.R: monthly headcounts by firm and group, January 2018 to March 2025 (a worker with a junior and a senior position counts in both groups), quarterly means of the three months with zeros kept, and new hires as spell starts (gaps of up to three months). Expands months by blocks of firms.
- 03_sample.R: the activity rule, then the five drops of footnote 19 in the order of switch 6g, with a drop table.
- 04_keywords.R: flags postings from August 2021 to March 2025 that hold one of the 30 keywords of footnote 21 (LLM, GPT and RAG as whole words). A self-test on five typed strings runs first.
- 05_classify.R: sends the printed system prompt (system_prompt.txt, copied from PDF pp. A.63 to A.64) and a user message to a model placed behind one function argument, parses the JSON and sets the integrator flag. As shipped it calls no model: set CLASSIFIER_BACKEND = file and CLASSIFIER_FILE to an R file that defines model_fn(system, user, model, temperature) for Llama 3.1 8B Instruct at temperature 0.
- 06_adopters.R: adopter = at least one integrator posting from August 2021 to March 2025; month of the first one.
- 07_estimate.R: size category (2018Q1 quartiles, firms with no 2018Q1 employment a fifth category), equation 7 in its stacked form and its log-ratio form, equation 8 for each group on the same firm-quarters, clustered by firm (fixest). Writes fig4a and fig4b coefficients (log points) and plots, and an identity check file.

Layout of the input files: code/00_layout.md. Every unstated step, its default, its paper line and its alternatives: CHOICES.md. The chain in nine lines: notes.md.

## Two downloads
The authors mix two downloads of the positions: positions that started before 2015 from a May 2025 download, from 2015 on from an April 2026 download (footnote 15). The input file carries a "download" column for this. A holder of one download sets download_rule = "none" and should expect a different sample; on the May 2025 download alone the paper reports -11.2 for the standard DiD in 2025Q1.

## Printed targets to compare with (paper line numbers of the December 1, 2026 text)
1. Sample: 231,250 firms before the drops (688); drops 4,222, 621, 2,257, 2 and 787 (722 to 725), 223,361 firms left (699).
2. Largest firms: 789 ranked over all firms, 787 in the active set (2912 to 2915); with them as adopters, 224,150 firms and 9,029 adopters (2936).
3. Volumes: 101.4 million positions held by 52.8 million workers, 196.1 million postings (699 to 701); 156.0 million postings with a description (721).
4. Keyword postings: 546,735, 0.35 percent (737). Integrators: 109,593, 0.07 percent (741). Not integrators: 437K (5281).
5. Adopters: 8,240, 3.7 percent of the sample, 16 percent of 2022Q3 employment (747 to 749). First integrator postings: about 25 a month before 2023, 363 in August 2023, 432 in March 2025 (751 to 754).
6. Size: 9,584 firms with no 2018Q1 employment, 373 of them adopters (904 to 905).
7. Table A.3: 6,477,469 firm-quarters (223,361 firms times 29 quarters); mean employment 160.0, 139.9 at non-adopters, 685.8 at adopters; junior share 0.570, 0.576, 0.421 (4868 to 5007).
8. Figure 4 panel (b) in 2025Q1: seniors +10.1, juniors -1.4 (936 to 938); each group about 40 log points below 2022Q3 in 2018Q1 (932 to 933); panel (a) within about 2 log points of zero before 2022Q3 (912 to 913).
9. Main output: -11.5 [-12.3, -10.7] (Table A.1, 2072).
10. May 2025 download alone: -11.2 (4141, 4149).

Match rule proposed for the main output: the 2025Q1 coefficient rounds to -11.5, panel (b) rounds to -1.4 and +10.1, on 223,361 firms with 8,240 adopters. The 4 percent band [-11.96, -11.04] also admits six other rows of Table A.1, so it is reported beside the rule, not as the rule.

## Software
R 4.4.0, data.table 1.16.4, fixest 0.14.0, jsonlite 1.8.8; Python 3 only for the test file generator and checker. The paper names no software.
