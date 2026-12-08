# Insurance Claims Portfolio Monitor

This base R project reports monthly insurance claim costs and explains what drove the biggest month-to-month change. The demo has **1,200 synthetic claims** across Liability, Motor, and Property. It compares costs using the month of the claim date, with both payments and estimated remaining payments assigned to that month.

## Project files

| File | Purpose |
| --- | --- |
| [`generate_claims.R`](generate_claims.R) | Creates the reproducible demo input. Run it when you want to rebuild that input. |
| [`claims_demo.csv`](claims_demo.csv) | The included input. You can run the monitor directly against this file. |
| [`claims_monitor.R`](claims_monitor.R) | Validates the input, prints labeled previews, and writes the three reports below. |
| [`monthly_claims_summary.csv`](output/monthly_claims_summary.csv) | Claim counts and costs by month and business line. |
| [`monthly_incurred_cost.png`](output/monthly_incurred_cost.png) | Stacked bars showing each business line's contribution to monthly incurred cost. |
| [`monthly_cost_drivers.csv`](output/monthly_cost_drivers.csv) | Breakdown of the largest change between consecutive months. |

## 1. Generate the input CSV

`generate_claims.R` creates **100 claims per month** for January through December 2025 using the fixed seed `set.seed(42)`. For each claim, it chooses a date and business line, simulates a total incurred cost, then splits that total into two amounts:

- `simulated_amount_paid_eur = round(simulated_total_incurred_cost_eur * simulated_paid_fraction, 2)`
- `estimated_remaining_payment_eur = round(simulated_total_incurred_cost_eur - simulated_amount_paid_eur, 2)`

It writes **exactly these five columns** to `claims_demo.csv`, one row per claim:

| Column | What the CSV stores |
| --- | --- |
| `claim_id` | The claim's unique ID. |
| `claim_date` | The date of the claim in `YYYY-MM-DD` format. |
| `line_of_business` | Liability, Motor, or Property in the demo. |
| `amount_paid_eur` | The amount already paid, taken from `simulated_amount_paid_eur`. |
| `estimated_remaining_payment_eur` | The amount still expected to be paid, in euros. This is the case reserve. |

The generator uses `simulated_total_incurred_cost_eur` and `simulated_paid_fraction` to produce the amounts. The CSV stores the two monetary components.

## 2. Read, validate, and preview the claims

`claims_monitor.R` checks for the five required columns, at least one claim, missing values, duplicate `claim_id` values, invalid dates, and nonnumeric or infinite amounts. It adds a sixth column to its working table:

```r
claim_records$total_incurred_cost_per_claim_eur <-
  claim_records$amount_paid_eur + claim_records$estimated_remaining_payment_eur
# Add the paid amount and the estimated remaining payment for each claim.
```

For `claim_id = 3`, the CSV contains `amount_paid_eur = 1554.70` and `estimated_remaining_payment_eur = 518.24`. The monitor adds them to get **€1,554.70 + €518.24 = €2,072.94**.

The console shows separately labeled sections for the claim preview, claims with a positive `estimated_remaining_payment_eur`, and total incurred cost by business line. It then displays the monthly summary, the cost-driver breakdown, and the paths of the files it wrote.

## 3. Build the monthly summary and chart

The monitor extracts `claim_month` from `claim_date`. Claim 3 is dated `2025-01-01`, so its full `total_incurred_cost_per_claim_eur` contributes to Motor in January 2025. The script sets `one_count_per_claim = 1` and sums that field within each month and business line.

The [monthly summary CSV](output/monthly_claims_summary.csv) has **36 rows** for the demo, one for each month and business line.

| Column | How to read it |
| --- | --- |
| `claim_month` | The year and month of the claim date, in `YYYY-MM` format. |
| `line_of_business` | The business line covered by this row. |
| `monthly_business_line_claim_count` | Number of claims for this `claim_month` and `line_of_business`. Liability had 31 in January 2025. |
| `monthly_amount_paid_eur` | Sum of `amount_paid_eur` for those claims. |
| `monthly_estimated_remaining_payment_eur` | Sum of `estimated_remaining_payment_eur` for those claims. |
| `monthly_total_incurred_cost_eur` | `monthly_amount_paid_eur + monthly_estimated_remaining_payment_eur`. |
| `monthly_average_incurred_cost_per_claim_eur` | `monthly_total_incurred_cost_eur / monthly_business_line_claim_count`, rounded to cents. |

In the chart, the full height of each bar is the portfolio's incurred cost for that month, in thousands of euros. Each color shows one business line's share of that total.

![Monthly incurred costs as stacked bars for Liability, Motor, and Property](output/monthly_incurred_cost.png)

## 4. Explain the biggest monthly change

The monitor adds up `monthly_total_incurred_cost_eur` across business lines for each month. For each pair of consecutive calendar months present in the input, it calculates **later month’s total − earlier month’s total**. It selects the largest change in either direction and breaks it down by business line. With no consecutive pair, it writes the [cost-driver CSV](output/monthly_cost_drivers.csv) with column headers only.

| Column | What it means |
| --- | --- |
| `line_of_business` | The business line whose change is being explained. |
| `earlier_claim_month` | The starting month in the comparison. |
| `later_claim_month` | The following month in the comparison. |
| `earlier_month_claim_count` | The claim count for this business line in the earlier month. |
| `later_month_claim_count` | The claim count for this business line in the later month. |
| `cost_change_from_claim_count_eur` | Multiply `later_month_claim_count - earlier_month_claim_count` by the earlier month's average cost per claim. |
| `cost_change_from_average_claim_cost_eur` | Subtract the earlier month's average cost per claim from the later month's average, then multiply by `later_month_claim_count`. |
| `total_incurred_cost_change_eur` | Later month's incurred cost minus earlier month's incurred cost for this business line. The two effects add up to this amount, subject to rounding. |

The monitor calculates averages from the unrounded totals and claim counts. It uses zero as the average for a business line with no claims in a comparison month.

For the demo, the biggest change was **January to February 2025**. Portfolio incurred cost rose **€622,749.84 − €505,727.20 = €117,022.64 (+23.1%)**. Both months had 100 claims overall. Property claims rose from 26 to 44, while Motor claims fell from 43 to 23. Across all business lines, the different claim counts accounted for **€110,760.99** of the increase, and differences in average cost per claim accounted for **€6,261.65**.

## Run locally

Requires **R**. No additional R packages are needed.

In RGui or RStudio, run the command below and select `claims_monitor.R`. To rebuild the demo CSV first, run the same command with `generate_claims.R`, then run the monitor.

```r
source(file.choose(), chdir = TRUE)
# Run the selected script from its own folder.
```

From a terminal, open the repository folder and run:

```text
Rscript claims_monitor.R
```

The monitor reads `claims_demo.csv` and writes the three reports in `output/`. To regenerate the input first, run `Rscript generate_claims.R` from the same folder.
