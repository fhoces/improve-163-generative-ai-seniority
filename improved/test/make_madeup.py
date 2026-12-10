# make_madeup.py: writes MADE-UP positions, postings and firms files for an execution test only.
# Nothing in these files comes from the vendor or the paper's data. Their outputs are no result.
# Usage: python3 make_madeup.py <output folder>
import csv, os, random, sys

out = sys.argv[1]
os.makedirs(out, exist_ok=True)
rng = random.Random(163)
HEADER = "# MADE UP, FOR EXECUTION ONLY"
firms = [f"F{i:03d}" for i in range(1, 81)]
young = set(firms[72:80])            # no position before mid-2018: no 2018Q1 employment
weight = {f: rng.choice([1, 1, 2, 3, 5]) for f in firms}

def ym(y, m):
    return f"{y:04d}-{m:02d}"

def add_month(y, m, k):
    t = y * 12 + m - 1 + k
    return t // 12, t % 12 + 1

rows = []
wid = 0
def new_worker():
    global wid
    wid += 1
    return f"W{wid:05d}"

total_w = sum(weight.values())
for f in firms:
    n = round(2700 * weight[f] / total_w)
    for _ in range(n):
        w = new_worker()
        y0 = rng.randint(2019, 2023) if f in young else rng.randint(2012, 2024)
        m0 = rng.randint(1, 12)
        if f in young and y0 == 2019 and m0 < 3:
            m0 = 3
        lev = rng.choice([1, 1, 2, 2, 3, 3, 4, 5, 6, 7])
        dur = rng.randint(6, 60)
        ey, em = add_month(y0, m0, dur)
        end = "" if (ey * 12 + em > 2025 * 12 + 3 or rng.random() < 0.15) else ym(ey, em)
        country = "US" if rng.random() > 0.03 else "CA"
        dl = "2025-05" if y0 < 2015 else "2026-04"
        rows.append([w, f, ym(y0, m0), end, lev, country, dl])
        # Some lines also appear in the other download (footnote 15 keeps one of them).
        if rng.random() < 0.03:
            rows.append([w, f, ym(y0, m0), end, lev, country, "2026-04" if dl == "2025-05" else "2025-05"])
        # Promotion: a later, more senior position (truncation case).
        if lev <= 2 and rng.random() < 0.12:
            py, pm = add_month(y0, m0, rng.randint(3, max(4, dur - 1)))
            if py * 12 + pm <= 2025 * 12 + 3:
                rows.append([w, f, ym(py, pm), "", rng.choice([3, 4]), "US", "2025-05" if py < 2015 else "2026-04"])
        # A position nested in this one, same level (containment case).
        if dur > 24 and rng.random() < 0.05:
            cy, cm = add_month(y0, m0, 4)
            dy, dm = add_month(y0, m0, 12)
            rows.append([w, f, ym(cy, cm), ym(dy, dm), lev, "US", "2025-05" if cy < 2015 else "2026-04"])

# One worker with a junior and a senior position at the same firm in the same months.
w = new_worker()
rows.append([w, "F010", "2020-01", "2023-06", 2, "US", "2026-04"])
rows.append([w, "F010", "2020-01", "2024-06", 3, "US", "2026-04"])
# A few lines with no end date already, ongoing, to 2025.
for f in firms[:20]:
    rows.append([new_worker(), f, "2016-05", "", 2, "US", "2026-04"])
    rows.append([new_worker(), f, "2016-05", "", 4, "US", "2026-04"])
# Young firms: make sure both groups exist from 2019 on.
for f in sorted(young):
    for lev in (1, 2, 3, 4):
        rows.append([new_worker(), f, "2019-03", "", lev, "US", "2026-04"])

with open(os.path.join(out, "positions.csv"), "w", newline="") as fh:
    fh.write(HEADER + "\n")
    wr = csv.writer(fh)
    wr.writerow(["worker_id", "firm_id", "start_month", "end_month", "seniority", "country", "download"])
    wr.writerows(rows)

# Postings. Keyword firms spread over sizes and include young firms.
kw_texts = ["Build retrieval pipelines with LangChain and a vector database.",
            "Integrate a large language model into support tools.",
            "Experience with generative AI and prompt engineering.",
            "Use ChatGPT and Copilot to draft reports.",
            "Develop llm-based assistants on Azure OpenAI.",
            "RAG systems engineer, Pinecone or Weaviate."]
plain = ["Warehouse associate, day shift.", "Accountant for month-end close, Excel required.",
         "Nurse, full time, benefits.", "Sales representative, regional travel.",
         "Software engineer, Java and SQL.", "Custom GPTs are not part of this role; data entry clerk."]
kw_firms = firms[0:80:3]             # 27 firms of all sizes, young ones included (F073, F076, F079)
posts = []
pid = 0
def post(f, month, text):
    global pid
    pid += 1
    posts.append([f"P{pid:05d}", f, month, text])
for f in firms:
    for _ in range(3):
        y = rng.randint(2021, 2025); m = rng.randint(1, 12)
        post(f, ym(y, m), rng.choice(plain + [""]))
for f in kw_firms:
    for _ in range(6):
        y = rng.randint(2022, 2024); m = rng.randint(1, 12)
        post(f, ym(y, m), rng.choice(kw_texts))
post("F005", "2023-04", "Fragrance sales associate, mall counter.")
post("F005", "2021-03", "Use ChatGPT for drafting (before the posting window).")
for _ in range(10):                  # one firm with many postings per new hire
    post("F040", "2022-02", "Recruiter for client companies.")
with open(os.path.join(out, "postings.csv"), "w", newline="") as fh:
    fh.write(HEADER + "\n")
    wr = csv.writer(fh)
    wr.writerow(["posting_id", "firm_id", "posting_month", "description"])
    wr.writerows(posts)

with open(os.path.join(out, "firms.csv"), "w", newline="") as fh:
    fh.write(HEADER + "\n")
    wr = csv.writer(fh)
    wr.writerow(["firm_id", "naics"])
    for f in firms:
        if f == "F077":
            continue                 # no firm record
        wr.writerow([f, "561320" if f == "F020" else rng.choice(["541511", "522110", "311812", "621111"])])
print("positions", len(rows), "postings", len(posts), "firms", 79)
