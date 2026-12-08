# Insurance Claims Portfolio Monitor

This base R project reads a claims CSV and reports incurred cost by claim month and business line. For each claim, it calculates `incurred_eur = paid_eur + case_reserve_eur`. It also explains the largest change in portfolio incurred cost between consecutive calendar months.

## Input CSV

Supply a CSV with one row per claim and these five columns. The monetary values are in euros.

| Column | Meaning |
| --- | --- |
| `claim_id` | Unique identifier for the claim. |
| `claim_date` | Claim date in `YYYY-MM-DD` format. It determines the month used for reporting. |
| `line_of_business` | Business line associated with the claim. |
| `paid_eur` | Amount already paid on the claim. Use a numeric value. |
| `case_reserve_eur` | Estimated amount still to be paid on the claim. Use a numeric value. |

[`claims_monitor.R`](claims_monitor.R) checks for an empty file, missing columns or values, duplicate `claim_id` values, invalid monetary amounts, and dates it cannot parse.

## How the analysis works

1. **Calculate each claim's incurred cost.** The script adds `paid_eur + case_reserve_eur` to create `incurred_eur`. It previews claims with `case_reserve_eur > 0` and prints total `incurred_eur` by `line_of_business`.
2. **Build the monthly report.** The script derives `claim_month` from `claim_date` and counts the claims in each `claim_month` and `line_of_business`. It adds up `paid_eur`, `case_reserve_eur`, and `incurred_eur` for each group. It calculates `avg_incurred_eur = incurred_eur / claim_count`.
3. **Compare consecutive months.** The script adds up `incurred_eur` across business lines for each `claim_month`. It subtracts the earlier month's total from the later month's total. A positive result means claims dated in the later month had a higher total incurred cost. The script selects the month pair with the largest difference in either direction.
4. **Explain the difference by business line.** For the selected `previous_month` and `current_month`, the script reports `previous_claims` and `current_claims` for each `line_of_business`. It splits `total_change_eur` into the two effects below.

| Output field | Calculation |
| --- | --- |
| `count_effect_eur` | `(current_claims - previous_claims) × previous month's average incurred cost` |
| `average_cost_effect_eur` | `current_claims × (current month's average incurred cost - previous month's average incurred cost)` |
| `total_change_eur` | Current month's `incurred_eur` minus previous month's `incurred_eur`. The two effects add up to this amount, with possible differences from rounding to cents. |

The report groups all costs by `claim_date`. Each monthly total therefore includes both `paid_eur` and `case_reserve_eur` for claims dated in that month.

## Run locally

Requires **R**. No additional R packages are needed.

In RGui or RStudio, run this in the console. Select `claims_monitor.R` in the first file picker and your input CSV in the second.

```r
source(file.choose(), chdir = TRUE)
# Open the script and run it from its folder.
```

From a terminal, open the repository folder and pass the CSV path:

```text
Rscript claims_monitor.R "/path/to/your-input.csv"
```

## Reports created when you run the script

| File | Contents |
| --- | --- |
| `output/monthly_claims_summary.csv` | One row per `claim_month` and `line_of_business`, with `claim_count`, `paid_eur`, `case_reserve_eur`, `incurred_eur`, and `avg_incurred_eur`. |
| `output/monthly_incurred_cost.png` | Stacked bars of `incurred_eur` by `claim_month` and `line_of_business`, in thousands of euros. |
| `output/monthly_cost_drivers.csv` | Cost-driver rows by `line_of_business` for the selected pair of months. When the input contains no adjacent calendar months, the CSV contains its column headers. |
