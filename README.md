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

## How the analysis works

1. **Validate the input.** The monitor checks for missing required columns, missing values, duplicate claim IDs, and dates it cannot parse.
2. **Calculate the monthly metrics.** Incurred cost equals paid amount plus case reserve. The monitor groups claims by calendar month and business line, counts them, and sums the amounts. Average incurred cost is the group total divided by its claim count.
3. **Explain the largest change.** The monitor compares consecutive monthly portfolio totals and selects the largest increase or decrease by absolute value. For each business line, it splits the change into two effects:

| Effect | Calculation |
| --- | --- |
| Claim count | Change in claim count × previous month's average incurred cost |
| Average cost per claim | Current month's claim count × change in average incurred cost |

For example, going from 10 claims at €100 each to 12 at €110 raises total cost by €320. The two additional claims explain €200 at the old rate, and the €10 increase across 12 claims explains the remaining €120.

The dataset is synthetic. The results describe this simulation, whose generator fixes the total claim count at 100 per month.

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
