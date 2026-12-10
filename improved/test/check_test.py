# check_test.py: checks of the execution test on the MADE-UP files. Prints PASS or FAIL per
# check and no coefficient: the outputs of a made-up run are no result.
# Usage: python3 -I check_test.py <OUT_DIR>
import csv, sys

out = sys.argv[1]
def rd(name):
    with open(f"{out}/{name}", newline="") as fh:
        return list(csv.DictReader(fh))
res = []
def check(name, ok):
    res.append(ok); print(("PASS " if ok else "FAIL ") + name)

a = rd("fig4a_coefficients.csv")
quarters = [f"{y}Q{q}" for y in range(2018, 2026) for q in range(1, 5)][:29]
check("fig4a has 28 lines (29 quarters 2018Q1 to 2025Q1 less 2022Q3)", len(a) == 28 and
      sorted(r["quarter"] for r in a) == sorted(q for q in quarters if q != "2022Q3"))
check("fig4a: every field filled", all(r[k] not in ("", "NA", "NaN") for r in a for k in r))
b = rd("fig4b_coefficients.csv")
check("fig4b has 28 lines per group, every field filled", len(b) == 56 and
      all(r[k] not in ("", "NA", "NaN") for r in b for k in r))
ids = {r["check"]: r for r in rd("07_identity_checks.csv")}
for k, r in ids.items():
    if r["pass"] in ("TRUE", "FALSE"):
        check(k.split(",")[0] + " agree to 1e-8 (log units)", r["pass"] == "TRUE")
d = rd("drops.csv")
order = ["staffing", "no_junior_or_senior", "no_firm_record", "largest", "postings_per_hire"]
check("drop table has five lines in the switch order", [r["rule"] for r in d] == order)
check("drop table: left = before - dropped on each line, chained",
      all(int(r["left"]) == int(r["before"]) - int(r["dropped"]) for r in d) and
      all(d[i]["left"] == d[i + 1]["before"] for i in range(4)))
c1 = {r["step"]: int(r["n"]) for r in rd("01_counts.csv")}
check("footnote 20 rules fired on the made-up file (truncation and containment)", c1["truncated"] > 0 and c1["contained"] > 0)
check("non-US and download-rule lines were dropped", c1["after_us"] < c1["read"] and c1["after_download"] < c1["after_valid"])

# Hand count: an independent loop over 01's cleaned positions, not the code of 02.
pos = rd("positions_clean.csv")
panel = {(r["firm_id"], r["quarter"]): r for r in rd("panel_quarter.csv")}
months = [2022 * 12 + 6, 2022 * 12 + 7, 2022 * 12 + 8]   # July to September 2022 = 2022Q3
ok = True
sample = [r["firm_id"] for r in rd("sample_firms.csv")]
both_pos = [f for f in sample if float(panel[(f, "2022Q3")]["emp_junior"]) > 0 and float(panel[(f, "2022Q3")]["emp_senior"]) > 0]
hand = ["F010"] + [f for f in both_pos if f != "F010"][:2]   # three sample firms with both groups in 2022Q3
check("three hand-count firms found in the sample", len(hand) == 3 and "F010" in both_pos)
for f in hand:
    tot = {"junior": 0, "senior": 0, "all": 0}
    for m in months:
        seen = {"junior": set(), "senior": set(), "all": set()}
        for p in pos:
            if p["firm_id"] != f:
                continue
            s = int(p["start_m"]); e = int(p["end_m"]) if p["end_m"] not in ("", "NA") else 10**9
            if s <= m <= e:
                seen[p["group"]].add(p["worker_id"]); seen["all"].add(p["worker_id"])
        for g in tot:
            tot[g] += len(seen[g])
    r = panel[(f, "2022Q3")]
    for g, col in (("junior", "emp_junior"), ("senior", "emp_senior"), ("all", "emp_all")):
        ok &= abs(tot[g] / 3 - float(r[col])) < 1e-9
check("hand count of 2022Q3 employment on three firms equals the panel (junior, senior, all)", ok)
# The worker with a junior and a senior position at F010 in the same months counts in both groups.
want = {(str(2023 * 12 + 5), "junior"), (str(2024 * 12 + 5), "senior")}
byw = {}
for p in pos:
    if p["firm_id"] == "F010" and p["start_m"] == str(2020 * 12):
        byw.setdefault(p["worker_id"], set()).add((p["end_m"], p["group"]))
check("the junior-and-senior worker keeps both positions", any(want <= v for v in byw.values()))
print("ALL PASS" if all(res) else "SOME FAIL")
