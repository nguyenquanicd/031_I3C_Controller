"""Compute corpus occurrence rates per feature from the evidence CSVs (031_I3C_Controller).

Rules (vlsit_research_method.md, R-010, R-011, R-006):
- Status values: present, absent, not-reported, ambiguous, n/a-role.
- Product families D01..D12 (10 families): n = present.
  N = present + absent, plus not-reported rows of a COMPLETE source. A complete
  source documents the whole I3C block at register level (full chapter or product
  guide); its silence on a feature is treated as "not offered" and this is stated
  in the report. Sensor datasheets (D03, D12) describe only the bus interface and
  are not complete: their silence is left out of N. D10 (Agilex 5 HPS) keeps its
  register map in an external HTML package, so it is not complete either.
  The strict variant (N = present + absent only) is also written for the report.
- Papers: n = present, N = papers analysed whose design has the role (n/a-role left out).
- RTL repositories: the code is the full evidence, so N = repositories whose block
  has the role (all statuses except n/a-role). R05 reuses the R04 target engine
  (five of seven target files identical) and adds only a debug bridge outside the
  taxonomy, so R05 is left out of n and N and the NXP target counts once (R-006).
Usage: python vlsit_feature_rates.py  (run from this folder)
"""
import collections
import csv
import pathlib

HERE = pathlib.Path(__file__).resolve().parent
FEATS = [f"F{i:02d}" for i in range(1, 33)]
DUP_REPOS = {"R05"}
COMPLETE = {"D01", "D04", "D05", "D07", "D08", "D09", "D11"}


def load(name):
    with open(HERE / name, encoding="utf-8-sig", newline="") as fh:
        return [{k.strip(): (v or "").strip() for k, v in r.items()} for r in csv.DictReader(fh)]


def frac(n, d):
    return f"{n}/{d} ({round(100 * n / d)}%)" if d else "n/a"


def main():
    ds = load("evidence_ds_a.csv") + load("evidence_ds_b.csv")
    papers = load("evidence_papers.csv")
    repos = load("evidence_repos.csv")

    out = []
    for f in FEATS:
        row = {"feature_id": f}
        rows = [r for r in ds if r["feature_id"] == f]
        p = sum(r["status"] == "present" for r in rows)
        a = sum(r["status"] == "absent" for r in rows)
        nr_c = sum(r["status"] == "not-reported" and r["source_id"] in COMPLETE for r in rows)
        row["prod_n"], row["prod_N"] = p, p + a + nr_c
        row["prod_N_strict"] = p + a
        row["prod_excluded"] = len(rows) - row["prod_N"]
        row["prod_present_ids"] = " ".join(sorted(r["source_id"] for r in rows if r["status"] == "present"))
        pr = [r for r in papers if r["feature_id"] == f]
        row["paper_n"] = sum(r["status"] == "present" for r in pr)
        row["paper_N"] = sum(r["status"] != "n/a-role" for r in pr)
        rr = [r for r in repos if r["feature_id"] == f
              and r["status"] != "n/a-role" and r["source_id"] not in DUP_REPOS]
        row["repo_n"], row["repo_N"] = sum(r["status"] == "present" for r in rr), len(rr)
        row["repo_present_ids"] = " ".join(sorted(r["source_id"] for r in rr if r["status"] == "present"))
        row["rank_pct"] = round(100 * p / row["prod_N"]) if row["prod_N"] else -1
        out.append(row)

    out.sort(key=lambda r: (-r["rank_pct"], -r["prod_N"], r["feature_id"]))
    with open(HERE / "feature_rates.csv", "w", encoding="utf-8", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=list(out[0].keys()))
        w.writeheader()
        w.writerows(out)
    for r in out:
        print(r["feature_id"], "prod", frac(r["prod_n"], r["prod_N"]), "strict", frac(r["prod_n"], r["prod_N_strict"]),
              "| repo", frac(r["repo_n"], r["repo_N"]), "| paper", frac(r["paper_n"], r["paper_N"]),
              "|", r["prod_present_ids"], "|", r["repo_present_ids"])


if __name__ == "__main__":
    main()
