# Insurance Claims Portfolio Monitor

This base R project reports the cost of insurance claims by month and business line. It uses 1,200 synthetic claims to show how to read a claims file, validate it, calculate costs, and explain the biggest month-to-month change.

The two scripts have separate jobs. [`generate_claims.R`](generate_claims.R) creates [`claims_demo.csv`](claims_demo.csv). [`claims_monitor.R`](claims_monitor.R) reads that CSV and writes the reports in `output/`. The repository already includes the CSV, so you can run the monitor directly.

## 1. Generate the input CSV

`generate_claims.R` creates 100 claims per month from January through December 2025. It assigns each claim a `claim_id`, a `claim_date`, and a `line_of_business` (Liability, Motor, or Property). The fixed random seed (`set.seed(42)`) makes the generated sample reproducible.

For each claim, the generator simulates a total cost (`incurred_eur`) using a starting cost for its business line and a random multiplier. It then splits that total into two amounts:

- `paid_eur = round(incurred_eur * paid_fraction, 2)`. The generator chooses a `paid_fraction` of 0%, 25%, 50%, 75%, or 100% and rounds the payment to cents.
- `case_reserve_eur = round(incurred_eur - paid_eur, 2)`. Whatever remains becomes the amount still expected to be paid.

The generator writes **exactly these five columns** to `claims_demo.csv`, one row per claim:

| Column | What the CSV stores |
| --- | --- |
| `claim_id` | The claim's unique ID. |
| `claim_date` | The date of the claim, in `YYYY-MM-DD` format. |
| `line_of_business` | Liability, Motor, or Property. |
| `paid_eur` | The amount already paid, in euros. |
| `case_reserve_eur` | The amount still expected to be paid, in euros. |

`incurred_eur` and `paid_fraction` are temporary values in the generator. Of the monetary amounts, the CSV stores only `paid_eur` and `case_reserve_eur`.

## 2. Read the CSV and calculate costs per claim

`claims_monitor.R` reads `claims_demo.csv` and checks for missing columns, missing values, and duplicate `claim_id` values. It gets `paid_eur` and `case_reserve_eur` from the CSV and adds a sixth column to its working table:

```r
claims$incurred_eur <- claims$paid_eur + claims$case_reserve_eur
# Add the paid amount and case reserve for each claim.
```

For `claim_id = 3`, the CSV contains `paid_eur = 1554.70` and `case_reserve_eur = 518.24`. The monitor calculates **€1,554.70 + €518.24 = €2,072.94**. This is the same total the generator started with. The generator used it to create the two inputs, and the monitor calculates it from those saved inputs.

The monitor prints a preview of the full working table, a preview of claims where `case_reserve_eur > 0`, and the total `incurred_eur` for each `line_of_business`.

## 3. Build the monthly report and chart

The monitor parses `claim_date`, stops if it cannot parse a date, and uses the year and month as `claim_month`. For example, `claim_id = 3` has `claim_date = 2025-01-01`, so its full `incurred_eur` goes into `claim_month = 2025-01` under `line_of_business = Motor`. The grouping uses the claim's date for both the payment and the reserve.

The [monthly summary CSV](output/monthly_claims_summary.csv) has **36 rows**, one per month and business line. The script sets `claim_count = 1` on each claim before grouping, then sums it to count the claims in each group.

| Column | How to read it |
| --- | --- |
| `claim_month` | The claim's year and month, in `YYYY-MM` format. |
| `line_of_business` | The business line covered by this row. |
| `claim_count` | Number of claims in this month and business line. |
| `paid_eur` | Sum of `paid_eur` for those claims. |
| `case_reserve_eur` | Sum of `case_reserve_eur` for those claims. |
| `incurred_eur` | Total `paid_eur + case_reserve_eur` for those claims. |
| `avg_incurred_eur` | Group `incurred_eur / claim_count`, rounded to two decimals. |

The [stacked bar chart](output/monthly_incurred_cost.png) uses these totals. Each bar is one `claim_month`. Its height is total `incurred_eur` in thousands of euros, and each color represents a `line_of_business`.

![Monthly incurred cost by business line](output/monthly_incurred_cost.png)

## 4. Explain the biggest monthly change

For each `claim_month`, the monitor adds up `incurred_eur` across Liability, Motor, and Property. It compares each pair of neighboring months by subtracting the earlier total from the later total. It selects the pair with the largest difference in either direction.

In this dataset, the largest change was **January to February 2025**. The portfolio total went from **€505,727.20** to **€622,749.84**. The difference was **€622,749.84 - €505,727.20 = +€117,022.64 (+23.1%)**.

The [cost-driver CSV](output/monthly_cost_drivers.csv) explains that difference one business line at a time:

| Column | What it means |
| --- | --- |
| `line_of_business` | The business line whose change is being explained. |
| `previous_month` | Earlier `claim_month` in the selected comparison. |
| `current_month` | Later `claim_month` in the selected comparison. |
| `previous_claims` | `claim_count` for this business line in `previous_month`. |
| `current_claims` | `claim_count` for this business line in `current_month`. |
| `count_effect_eur` | `(current_claims - previous_claims) * previous average incurred cost`. This values the change in claim count at the earlier month's average. |
| `average_cost_effect_eur` | `current_claims * (current average incurred cost - previous average incurred cost)`. This values the change in average cost at the later month's claim count. |
| `total_change_eur` | Later month's `incurred_eur` minus earlier month's `incurred_eur` for this business line. It equals the two effects added together, subject to rounding. |

The monitor calculates the two averages from `incurred_eur / claim_count` before rounding. In the demo, both months had 100 claims overall, but Property rose from 26 to 44 claims and Motor fell from 43 to 23. Across all business lines, `count_effect_eur` explains **€110,760.99** of the increase, and `average_cost_effect_eur` explains **€6,261.65**.

## Run locally

Requires **R**. No additional R packages are needed.

In RGui, run the command below and select `claims_monitor.R`. It reads the included `claims_demo.csv` and writes the three files in `output/`. To rebuild the demo CSV first, run the same command with `generate_claims.R`, then run the monitor.

```r
source(file.choose(), chdir = TRUE)
# Run the selected script from its folder.
```

From a terminal, open the repository folder and run:

```text
Rscript claims_monitor.R
```

To regenerate the input first, run `Rscript generate_claims.R` from the same folder.
