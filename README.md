# Insurance Claims Portfolio Monitor

A base R project that turns 1,200 synthetic insurance claims into a monthly portfolio report. It tracks what has been paid, what remains in case reserves, and which business lines drive changes in incurred cost.

## Key finding

**Incurred cost rose by €117,022.64 (+23.1%) between January and February 2025**, from €505,727.20 to €622,749.84. Each month had 100 claims, but the mix shifted toward Property. Changes in claim counts across business lines accounted for **€110,760.99 (94.6%)** of the net increase. Changes in average cost per claim accounted for the other **€6,261.65**.

| Business line | January claims | February claims | Count effect | Average-cost effect | Total change |
| --- | ---: | ---: | ---: | ---: | ---: |
| Liability | 31 | 33 | +€10,312.40 | +€8,937.04 | +€19,249.44 |
| Motor | 43 | 23 | −€55,861.93 | −€22,220.78 | −€78,082.71 |
| Property | 26 | 44 | +€156,310.52 | +€19,545.39 | +€175,855.91 |

![Stacked bar chart of monthly incurred claims cost by business line](output/monthly_incurred_cost.png)

Each bar represents the total incurred cost for claims dated that month, in thousands of euros. The colored segments show how much each business line contributes.

## How the project runs

1. **Generate the input.** `generate_claims.R` creates 100 claims per month for 2025. It assigns a date and business line to each claim, splits its cost between payments and case reserves, and writes `claims_demo.csv`. A fixed random seed makes the sample reproducible.
2. **Load and check the CSV.** `claims_monitor.R` checks that the required columns are present, that required values are populated, and that each claim ID appears once.
3. **Calculate cost per claim.** The monitor adds payments and case reserves to get `incurred_eur`. It previews claims with a positive reserve and prints the total incurred cost by business line.
4. **Build the monthly report and chart.** The monitor reads each claim date, stops if a date cannot be parsed, and groups the claims by month and business line. It counts claims, sums costs, and calculates the average incurred cost per claim. It writes `monthly_claims_summary.csv` and draws `monthly_incurred_cost.png` from those totals.
5. **Explain the largest change.** The monitor compares consecutive monthly portfolio totals and selects the pair with the largest absolute change in incurred cost. It splits each business line's contribution into two effects and saves them in `monthly_cost_drivers.csv`.

| Effect | Calculation |
| --- | --- |
| Claim count | Change in claim count × previous month's average incurred cost |
| Average cost per claim | Current month's claim count × change in average incurred cost |

For example, going from 10 claims at €100 each to 12 at €110 raises total cost by €320. The two additional claims explain €200 at the old rate, and the €10 increase across 12 claims explains the remaining €120.

The dataset is synthetic. The generator fixes the portfolio's total claim count at 100 per month, while counts by business line can vary.

## Repository files

| File | Purpose |
| --- | --- |
| [`generate_claims.R`](generate_claims.R) | Generates 100 synthetic claims per month for 2025 using a fixed random seed. Business lines have different starting costs, and each claim gets a simulated paid share. |
| [`claims_monitor.R`](claims_monitor.R) | Loads and checks the demo CSV, previews claims with outstanding reserves, and produces the monthly report, chart, and cost-driver breakdown. |
| [`claims.csv`](claims.csv) | The original three-claim example. It shows the basic data structure before a claim date was added for monthly reporting. |
| [`claims_demo.csv`](claims_demo.csv) | The full input used by the monitor. It contains 1,200 claims across Motor, Property, and Liability. |
| [`output/monthly_claims_summary.csv`](output/monthly_claims_summary.csv) | 36 rows covering 12 months and three business lines. Each row gives the claim count, paid amount, reserve, total incurred cost, and average incurred cost per claim. |
| [`output/monthly_cost_drivers.csv`](output/monthly_cost_drivers.csv) | One row per business line for the pair of months with the largest absolute change in portfolio cost, with both claim counts and the two cost effects. |
| [`output/monthly_incurred_cost.png`](output/monthly_incurred_cost.png) | The stacked chart shown above. |

## Input data

Each row in `claims_demo.csv` represents one claim. All amounts are in euros.

| Column | Meaning |
| --- | --- |
| `claim_id` | Unique identifier for the claim. |
| `claim_date` | Claim date in `YYYY-MM-DD` format. This determines the reporting month. |
| `line_of_business` | Motor, Property, or Liability. |
| `paid_eur` | Amount already paid on the claim. |
| `case_reserve_eur` | Estimated amount still to be paid on the claim. |

For example, claim 3 has **€1,554.70 paid** and **€518.24 reserved**, for a total incurred cost of **€2,072.94**.

## Columns created by the analysis

### Claim-level working table

The monitor adds these fields to the claim table in memory. In the monthly report, it groups by `claim_month` and sums `claim_count` and `incurred_eur` within each group.

| Column | Meaning |
| --- | --- |
| `incurred_eur` | Total incurred cost for one claim. Add `paid_eur` and `case_reserve_eur`. |
| `claim_month` | The year and month of the claim date, formatted as `YYYY-MM`. For example, `2025-01-17` becomes `2025-01`. |
| `claim_count` | Set to 1 on each claim row so summing it gives the number of claims in a group. |

### Monthly claims summary CSV

Each row describes one month and one business line.

| Column | Meaning |
| --- | --- |
| `claim_month` | The month when the claims were dated, in `YYYY-MM` format. |
| `line_of_business` | The business line covered by this row. |
| `claim_count` | Number of claims in this month and business line. |
| `paid_eur` | Sum of amounts already paid on those claims. |
| `case_reserve_eur` | Sum of estimated amounts still to be paid on those claims. |
| `incurred_eur` | Total incurred cost for the group. It equals the paid total plus the case reserve total. |
| `avg_incurred_eur` | Average incurred cost per claim. Divide `incurred_eur` by `claim_count` and round to two decimals. |

### Monthly cost-driver CSV

Each row explains the change for one business line between the two selected months. Positive amounts increase incurred cost and negative amounts reduce it.

| Column | Meaning |
| --- | --- |
| `line_of_business` | The business line whose cost change is being explained. |
| `previous_month` | The earlier month in the comparison. |
| `current_month` | The following month in the comparison. |
| `previous_claims` | Number of claims in the earlier month for this business line. |
| `current_claims` | Number of claims in the following month for this business line. |
| `count_effect_eur` | Change attributable to a different claim count, valued at the previous month's average cost per claim. |
| `average_cost_effect_eur` | Change attributable to a different average cost per claim, applied to the current month's claim count. |
| `total_change_eur` | Current month's incurred cost minus the previous month's incurred cost. The two effects add up to this amount, with possible rounding differences at the cent level. |

## Run locally

Requires **R**. Both scripts use base R.

The repository already includes `claims_demo.csv`. In the **RGui console**, run the command below and select `claims_monitor.R`. To rebuild the synthetic input first, run the same command with `generate_claims.R`, then run the monitor.

```r
source(file.choose(), chdir = TRUE)
# Run the selected script from its own folder so relative paths resolve.
```

If `Rscript` is on your PATH, you can also run both scripts from the repository folder:

```text
Rscript generate_claims.R
Rscript claims_monitor.R
```

The monitor writes the three report files to `output/`. The included CSV should produce **36 monthly summary rows** covering all **1,200 claims**.
