# Execution test on MADE-UP files

Everything in test/data/ is made up by make_madeup.py (seed 163). None of it comes from the vendor or from the paper's data. A run on these files shows only that the scripts execute from start to end and that two identities of the paper hold in the code. Its coefficients and counts are no result, are never reported, and give no level.

- make_madeup.py: writes positions.csv (about 3,100 lines, 80 firms, starts 2012 to 2024, both groups, open end dates, nested and promoted positions, one worker with a junior and a senior position in the same months, a few non-US lines and lines repeated in the other download), postings.csv (about 400 lines, keyword postings at 27 firms, one "Fragrance" posting, empty descriptions, one firm with many postings per new hire) and firms.csv (79 firms; one firm with NAICS 561320, one with no record). Each file starts with the line "# MADE UP, FOR EXECUTION ONLY". Run: python3 -I test/make_madeup.py test/data
- test_switches.R: lowers two thresholds for this run only, because the paper's values would empty an 80-firm file: the activity rule from 20 positions to 2, and the largest-firm drop from 789 firms to 2.
- run_test.sh: runs scripts 01 to 07 in order with DATA_DIR = test/data, OUT_DIR = out, and the classifier stub (CLASSIFIER_BACKEND = stub_every_third: no model is called; every third posting gets integrator 1).
- check_test.py: prints PASS or FAIL per check and no coefficient: 28 quarters in fig4a with every field filled, 28 per group in fig4b, equation 7 stacked equal to the log-ratio form to 1e-8, equation 8 junior minus senior equal to equation 7 to 1e-8, the drop table in the switch order, the footnote 20 rules fired, a hand count of 2022Q3 employment on three firms (a loop of its own over the cleaned positions) equal to the panel. Run: python3 -I test/check_test.py out

After the check, the files in out/ are deleted so no made-up output can be read as a result.
