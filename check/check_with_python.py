"""Solve the same model with SciPy and compare it with the GAMS result.

Run co2_price_investment.gms first, then: python check/check_with_python.py
It reads the data from the .gms file, so there is only one copy of the numbers.
"""
import re
import subprocess
from pathlib import Path

import numpy as np
from scipy.optimize import linprog

ROOT = Path(__file__).resolve().parents[1]
MODEL = (ROOT / "co2_price_investment.gms").read_text()


def table(name):
    """Read a GAMS table as {(row, column): value}."""
    body = re.search(rf"Table {name}\(.*?\n(.*?);", MODEL, re.S)[1].splitlines()
    columns = body[0].split()
    rows = [line.split() for line in body[1:] if line.strip()]
    return {(r[0], c): float(v) for r in rows for c, v in zip(columns, r[1:])}


plant, demand, wind, line = map(table, ("plant", "demand", "wind", "line"))
hours = [f"h{i}" for i in range(1, 25)]
regions = ["North", "Centre", "South"]
sites = [("Nuclear", "South"), ("Lignite", "Centre"), ("Wind", "North"), ("Wind", "Centre")]
sites += [(p, n) for p in ("CCGT", "OCGT") for n in regions]
links = [k for k, v in line.items() if v > 0]

# Position of every variable in one long list.
names = [("cap", *k) for k in sites]
names += [("gen", *k, t) for k in sites for t in hours]
names += [("flow", *k, t) for k in links for t in hours]
pos = {name: i for i, name in enumerate(names)}


def solve(co2_price):
    cost = np.zeros(len(names))
    upper = np.full(len(names), np.inf)
    for p, n in sites:
        cost[pos["cap", p, n]] = 24 / 8760 * plant[p, "invest"]
        for t in hours:
            cost[pos["gen", p, n, t]] = (plant[p, "fuel"] + co2_price * plant[p, "carbon"]) / plant[p, "eff"]
    for n, m in links:
        for t in hours:
            upper[pos["flow", n, m, t]] = line[n, m]

    balance, load, limit = [], [], []
    for t in hours:
        for n in regions:
            row = np.zeros(len(names))
            for site in sites:
                if site[1] == n:
                    row[pos["gen", *site, t]] = 1
            for a, b in links:
                row[pos["flow", a, b, t]] = (b == n) - (a == n)
            balance.append(row)
            load.append(demand[t, n])
        for p, n in sites:
            row = np.zeros(len(names))
            row[pos["gen", p, n, t]] = 1
            row[pos["cap", p, n]] = -(wind[t, n] if p == "Wind" else 1)
            limit.append(row)
    result = linprog(cost, limit, np.zeros(len(limit)), balance, load, list(zip(np.zeros(len(names)), upper)))
    assert result.success, result.message
    return result.fun


dump = subprocess.run(["gdxdump", "results.gdx", "Symb=r_sum", "Format=csv"], capture_output=True, text=True, check=True).stdout
gams = {tuple(x.strip('"') for x in row.split(",")[:2]): float(row.split(",")[2]) for row in dump.splitlines()[1:]}
for scenario, co2_price in (("Zero", 0), ("Medium", 80), ("High", 160)):
    python = solve(co2_price)
    print(f"{scenario:7} GAMS {gams[scenario, 'total']:12.2f} EUR   Python {python:12.2f} EUR")
    assert abs(python / gams[scenario, "total"] - 1) < 1e-6
print("GAMS and Python agree.")
