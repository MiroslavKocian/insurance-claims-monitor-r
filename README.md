# Insurance Claims Portfolio Monitor

A base R project that turns 1,200 synthetic insurance claims into a monthly report. For each claim, it calculates `incurred_eur = paid_eur + case_reserve_eur`. It then totals `incurred_eur` by `claim_month` and `line_of_business` and compares the totals for consecutive months.

## Key finding

**Portfolio `incurred_eur` rose by €117,022.64 (+23.1%) between `2025-01` and `2025-02`**, from €505,727.20 to €622,749.84. The total `claim_count` was 100 in each month, but Property's count rose from 26 to 44 while Motor's fell from 43 to 23. Across all business lines, `count_effect_eur` contributed **€110,760.99 (94.6%)** of the increase, and `average_cost_effect_eur` contributed **€6,261.65**.

In the table below, `previous_month` is `2025-01` and `current_month` is `2025-02`. Amounts are in euros.

| `line_of_business` | `previous_claims` | `current_claims` | `count_effect_eur` | `average_cost_effect_eur` | `total_change_eur` |
| --- | ---: | ---: | ---: | ---: | ---: |
| Liability | 31 | 33 | +10,312.40 | +8,937.04 | +19,249.44 |
| Motor | 43 | 23 | −55,861.93 | −22,220.78 | −78,082.71 |
| Property | 26 | 44 | +156,310.52 | +19,545.39 | +175,855.91 |

![Stacked bar chart of monthly incurred claims cost by business line](output/monthly_incurred_cost.png)

Each bar represents a `claim_month`. Its height is the month's total `incurred_eur` in thousands of euros, and each color represents a `line_of_business`.

## What a month-to-month cost change measures

1. **Calculate the cost of each claim.** `incurred_eur = paid_eur + case_reserve_eur`. For `claim_id = 3`, that's **€1,554.70 + €518.24 = €2,072.94**.
2. **Add up the claims dated in each month.** `claim_date` sets `claim_month`. Claim 3 is dated `2025-01-01`, so its full €2,072.94 contributes to `claim_month = 2025-01` under `line_of_business = Motor`. At the portfolio level, the monthly total adds the `incurred_eur` for Liability + Motor + Property. These are costs for claims dated in the month, including both `paid_eur` and `case_reserve_eur`.
3. **Subtract the previous month's total from the current month's total.** For the portfolio, February minus January is **€622,749.84 - €505,727.20 = +€117,022.64**. The positive result means February's claims had a higher total incurred cost. A negative result means the current month's claims had a lower total. The script compares the size of each difference to pick the largest movement, then keeps its sign in the breakdown.

The calculation also works for a single `line_of_business`. For Property, `total_change_eur` is **€401,637.77 - €225,781.86 = +€175,855.91**. This tells us how much Property contributed to the portfolio change. The two effects explain that contribution: Property's `claim_count` went from 26 to 44, and its `avg_incurred_eur` went from €8,683.92 to €9,128.13.

## How the project runs

1. **Generate the input.** `generate_claims.R` assigns a unique `claim_id`, a `claim_date`, and a `line_of_business` to each claim. It simulates `incurred_eur` using a starting cost for that business line, calculates `paid_eur` by multiplying `incurred_eur` by a simulated `paid_fraction`, then calculates `case_reserve_eur = incurred_eur - paid_eur`. The script writes the five input columns to `claims_demo.csv` using a fixed random seed.
2. **Load and check the CSV.** `claims_monitor.R` reads `claims_demo.csv` and checks for missing columns or values in `claim_id`, `claim_date`, `line_of_business`, `paid_eur`, and `case_reserve_eur`. It also checks for duplicate `claim_id` values.
3. **Calculate cost per claim.** The monitor calculates `incurred_eur = paid_eur + case_reserve_eur`. It previews claims where `case_reserve_eur > 0` and prints total `incurred_eur` by `line_of_business`.
4. **Build the monthly summary and chart.** The monitor checks that `claim_date` can be parsed and converts it to `claim_month`. Within each `claim_month` and `line_of_business`, it sums `claim_count`, `paid_eur`, `case_reserve_eur`, and `incurred_eur`, then calculates `avg_incurred_eur`. It writes `monthly_claims_summary.csv` and plots `incurred_eur` by `claim_month` and `line_of_business` in `monthly_incurred_cost.png`.
5. **Explain the largest change.** The monitor sums `incurred_eur` across business lines for each `claim_month` and selects the two consecutive months with the largest absolute difference. It records those months as `previous_month` and `current_month`. For each `line_of_business` it exports `previous_claims`, `current_claims`, `count_effect_eur`, `average_cost_effect_eur`, and `total_change_eur` to `monthly_cost_drivers.csv`.

The dataset is synthetic. The generator produces a portfolio `claim_count` of 100 per `claim_month`, with a variable count by `line_of_business`.

## Repository files

| File | Purpose |
| --- | --- |
| [`generate_claims.R`](generate_claims.R) | Builds the synthetic dataset and exports `claims_demo.csv`. |
| [`claims_monitor.R`](claims_monitor.R) | Validates the input, calculates the metrics, and writes the three report files. |
| [`claims.csv`](claims.csv) | The three-row example with `claim_id`, `line_of_business`, `paid_eur`, and `case_reserve_eur`. |
| [`claims_demo.csv`](claims_demo.csv) | The 1,200-row input for the monitor. It includes `claim_date` for monthly reporting. |
| [`output/monthly_claims_summary.csv`](output/monthly_claims_summary.csv) | 36 report rows, one per `claim_month` and `line_of_business`. |
| [`output/monthly_cost_drivers.csv`](output/monthly_cost_drivers.csv) | Three rows explaining `total_change_eur`, one per `line_of_business`. |
| [`output/monthly_incurred_cost.png`](output/monthly_incurred_cost.png) | Stacked chart of `incurred_eur` by `claim_month` and `line_of_business`. |

## Input columns

Each row in `claims_demo.csv` represents one claim.

| Column | Meaning |
| --- | --- |
| `claim_id` | Unique identifier for the claim. |
| `claim_date` | Claim date in `YYYY-MM-DD` format. It determines `claim_month`. |
| `line_of_business` | The claim's business line, either Motor, Property, or Liability. |
| `paid_eur` | Amount already paid on the claim, in euros. |
| `case_reserve_eur` | Estimated amount still to be paid on the claim, in euros. |

## Columns created by the analysis

### Claim-level working table

The monitor adds these fields to `claims`, its working table in R.

| Column | Meaning |
| --- | --- |
| `incurred_eur` | One claim's total incurred cost. `incurred_eur = paid_eur + case_reserve_eur`. |
| `claim_month` | The year and month of `claim_date`. For example, `2025-01-17` becomes `2025-01`. |
| `claim_count` | Set to 1 for each claim row. Summing this field counts claims in a group. |

### Monthly claims summary CSV

Each row describes one `claim_month` and `line_of_business`.

| Column | Meaning |
| --- | --- |
| `claim_month` | The month when the claims were dated, in `YYYY-MM` format. |
| `line_of_business` | The business line covered by this row. |
| `claim_count` | Number of claims in this month and business line. |
| `paid_eur` | Sum of claim-level `paid_eur` for the group. |
| `case_reserve_eur` | Sum of claim-level `case_reserve_eur` for the group. |
| `incurred_eur` | Sum of claim-level `incurred_eur`. It equals the group's `paid_eur + case_reserve_eur`. |
| `avg_incurred_eur` | Average incurred cost per claim, calculated as `incurred_eur / claim_count` and rounded to two decimals. |

### Monthly cost-driver CSV

Each row explains the change for one `line_of_business` between `previous_month` and `current_month`. A positive effect increases `incurred_eur`. A negative effect reduces it.

| Column | Meaning |
| --- | --- |
| `line_of_business` | The business line whose cost change is being explained. |
| `previous_month` | The earlier `claim_month` in the comparison. |
| `current_month` | The later `claim_month` in the comparison. |
| `previous_claims` | The `claim_count` for this business line in `previous_month`. |
| `current_claims` | The `claim_count` for this business line in `current_month`. |
| `count_effect_eur` | Change in `claim_count` at the old rate. Multiply `current_claims − previous_claims` by the previous month's average incurred cost. |
| `average_cost_effect_eur` | Change in average incurred cost at the new count. Multiply `current_claims` by the difference between the current and previous monthly averages. |
| `total_change_eur` | `incurred_eur` for `current_month` minus `incurred_eur` for `previous_month`. The two effects add up to this amount, with possible rounding differences at the cent level. |

The breakdown calculates the two monthly averages from `incurred_eur / claim_count` before rounding. For example, if `previous_claims` is 10 at €100 per claim and `current_claims` is 12 at €110 per claim, `count_effect_eur` is €200, `average_cost_effect_eur` is €120, and `total_change_eur` is €320.

## Run locally

Requires **R**. Both scripts use base R.

The repository already includes `claims_demo.csv`. In the **RGui console**, run the command below and select `claims_monitor.R`. To rebuild the input first, run the same command with `generate_claims.R`, then run the monitor.

```r
source(file.choose(), chdir = TRUE)
# Run the selected script from its own folder so relative paths resolve.
```

If `Rscript` is on your PATH, run both scripts from the repository folder:

```text
Rscript generate_claims.R
Rscript claims_monitor.R
```

The monitor writes three report files to `output/`. The included `claims_demo.csv` produces **36 rows** in `monthly_claims_summary.csv`, with a total `claim_count` of **1,200**.
