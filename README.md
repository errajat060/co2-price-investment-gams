# Which power plants are built when CO2 gets a price? (GAMS)

<a href="https://errajat060.github.io/energy-modelling-projects/#watch-co2-price-investment-gams"><img src="https://errajat060.github.io/energy-modelling-projects/scenes/co2-price-investment-gams.svg" width="560" alt="Moving drawing. Without a CO₂ price the model builds lignite plants. The CO₂ price rises to 80 EUR/t. Lignite disappears, wind grows and emissions fall by 96 %. The data are an own example."></a>

**[Watch how it works in three steps](https://errajat060.github.io/energy-modelling-projects/#watch-co2-price-investment-gams)** · [Interactive hub with all projects and case studies](https://errajat060.github.io/energy-modelling-projects/hub/)

**Solver check:** on 31 December 2026 I solved the GAMS model again with CPLEX, HiGHS, CBC, SoPlex, CONOPT and IPOPT. The optimum was the same each time. [Check report](https://github.com/errajat060/energy-modelling-projects/blob/main/CHECKS.md)

[![Tests](https://github.com/errajat060/co2-price-investment-gams/actions/workflows/smoke-checks.yml/badge.svg)](https://github.com/errajat060/co2-price-investment-gams/actions/workflows/smoke-checks.yml)
[![Licence: MIT](https://img.shields.io/badge/licence-MIT-green)](LICENSE)
[![ORCID](https://img.shields.io/badge/ORCID-0009--0009--8115--8099-A6CE39?logo=orcid&logoColor=white)](https://orcid.org/0009-0009-8115-8099)
[![Portfolio](https://errajat060.github.io/energy-modelling-projects/badge.svg)](https://errajat060.github.io/energy-modelling-projects/)

[![GAMS](https://img.shields.io/badge/GAMS-1f4e79)](co2_price_investment.gms)
[![Python check](https://img.shields.io/badge/Python%20check-3776AB?logo=python&logoColor=white)](check/check_with_python.py)
[![SciPy](https://img.shields.io/badge/SciPy-8CAAE6?logo=scipy&logoColor=white)](check/check_with_python.py)

A small investment model in GAMS for people who are new to energy system modelling. Three regions start without any
power plants. The model finds the cheapest plants to build, for three CO2 prices.

**Rajat Kumar** · M.Sc. student in Power Engineering, BTU Cottbus-Senftenberg
[Website](https://errajat060.github.io/energy-modelling-projects/) · [Portfolio](https://github.com/errajat060/energy-modelling-projects) · [LinkedIn](https://www.linkedin.com/in/rajat-k-914028201/) · [ResearchGate](https://www.researchgate.net/profile/Rajat-Kumar-88) · [ORCID](https://orcid.org/0009-0009-8115-8099)

You need only GAMS. The free demo licence is enough, and all data is inside the one model file.

**Skills shown here:** power plant investment planning, CO2 price scenarios, linear programming in GAMS, a second solution in Python (SciPy) as a check.

## Result

| | CO2 price 0 | CO2 price 80 | CO2 price 160 EUR/t |
|---|---:|---:|---:|
| Nuclear [MW] | 380 | 1090 | 1110 |
| Lignite [MW] | 1335 | 0 | 0 |
| Gas, CCGT [MW] | 294 | 368 | 303 |
| Gas, OCGT [MW] | 311 | 257 | 218 |
| Wind [MW] | 1218 | 3447 | 3804 |
| Emissions [t CO2 per day] | 26 675 | 1 164 | 716 |
| Total cost [EUR per day] | 2 067 624 | 2 625 981 | 2 700 090 |

- The step from 0 to 80 EUR/t removes all lignite and 96 % of the emissions. The total cost rises by 27 %.
- The step from 80 to 160 EUR/t changes much less, because most of the CO2 is already gone.
- Some gas plants are always built. They run in hours with little wind.

## Run it

1. Open `co2_price_investment.gms` in GAMS Studio.
2. Press F9.
3. Read the four result tables at the end of the `.lst` file. The same numbers are in `results.gdx`.

Or in a terminal:

```bash
gams co2_price_investment.gms
```

## Every parameter explained

| Name | Meaning | Unit |
|---|---|---|
| `invest` | Cost of owning 1 MW of a plant for one year | EUR per MW and year |
| `fuel` | Fuel price per unit of heat | EUR per MWh thermal |
| `eff` | Efficiency: share of the heat that becomes electricity | - |
| `carbon` | CO2 released per unit of heat | t CO2 per MWh thermal |
| `demand` | Electricity needed in each hour and region | MW |
| `wind` | Share of the wind capacity that can run in each hour | - |
| `line` | Largest exchange between two regions | MW |
| `price` | CO2 price of each scenario | EUR per t CO2 |
| `vc` | Fuel cost of electricity, `fuel / eff` | EUR per MWh electric |
| `ef` | Emissions of electricity, `carbon / eff` | t CO2 per MWh electric |
| `days` | Share of a year that the model covers, 24 / 8760 | - |

Example for lignite: `vc` = 5 / 0.42 = 11.9 EUR/MWh and `ef` = 0.40 / 0.42 = 0.95 t/MWh. With a CO2 price of 80 EUR/t,
one MWh from lignite costs 11.9 + 80 x 0.95 = 88.1 EUR, more than seven times as much as without a CO2 price.

## What the solver decides

| Variable | Meaning | Unit |
|---|---|---|
| `CAP` | Capacity to build | MW |
| `GEN` | Generation in each hour | MW |
| `FLOW` | Exchange between regions in each hour | MW |
| `COST` | Total cost of the day, which is minimised | EUR |

## The three rules

1. **Cost:** total cost = fuel + CO2 + investment.
2. **Balance:** in every hour and region, generation + imports - exports = demand.
3. **Limit:** a plant cannot generate more than its capacity. For wind, the capacity is multiplied by the wind share.

The electricity price in the results is the marginal value of rule 2: the cost of supplying one more MWh.

## Try it yourself

- Change `Medium 80` to another CO2 price.
- Make wind cheaper: lower its `invest` value.
- Set all values in `line` to 0 and see what happens without exchange.

## Checks

- The model stops with an error if a run is not optimal, if the cost parts do not add up, or if generation differs
  from demand.
- `check/check_with_python.py` solves the same problem with SciPy. The total costs agree.

## Limits

- **The data is made up.** All numbers are round example values and the regions are not real countries.
- One day stands for the whole year, so seasons and calm weeks are missing. Real systems need more backup.
- Storage, start-up costs and minimum load are not included.

## Background

The question comes from an exercise in the course Energy Systems Modelling at BTU Cottbus-Senftenberg. This version has
its own data, so the results are not those of the exercise. Course material is not included.

<!-- related -->
## Related projects

- [How often does a gas power plant run if it burns hydrogen?](https://github.com/errajat060/hydrogen-gas-turbine-dispatch)
- [How much cheap power can an electrolyzer use next to a slow gas reformer?](https://github.com/errajat060/electrolyzer-beside-gas-reformer)
- [What can a factory do with surplus wind power?](https://github.com/errajat060/offshore-wind-surplus-steam)
- [How large must a backup plant be for calm, dark weeks?](https://github.com/errajat060/backup-plant-wind-solar-battery)
- [What does it cost to avoid the worst case when demand is unknown?](https://github.com/errajat060/risk-averse-investment-planner-gams)
- [How much heat of a town can come from cheap power?](https://github.com/errajat060/town-heat-from-cheap-power)
- [What does a flexible electrolyzer save on the power market?](https://github.com/errajat060/electrolyzer-day-ahead-market-2025)
- [All my projects](https://github.com/errajat060/energy-modelling-projects)
<!-- /related -->

## Questions and thanks

- **A question or a mistake?** [Open an issue](https://github.com/errajat060/co2-price-investment-gams/issues/new) or [write to me from my website](https://errajat060.github.io/energy-modelling-projects/#write).
- **Was it useful?** A star helps other people find it. If you use a number, a figure or code, please cite it: GitHub shows "Cite this repository" on the right.

## Licence

MIT. You may use, change and share the code if you keep the licence text.
