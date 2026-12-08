# Insurance Claims Portfolio Monitor

A base R project that generates and validates 1,200 synthetic insurance claims
across Motor, Property, and Liability. It reports monthly claim counts, payments,
case reserves, total incurred cost, and average incurred cost per claim.

## Key finding

The largest month-to-month change was from January to February 2025. Incurred
cost increased by €117,022.64 (+23.1%) even though the portfolio had 100 claims
in each month. The business-line mix accounted for about 95% of the net increase
under the analysis method. Property claims rose from 26 to 44, while Motor claims
fell from 43 to 23.

The breakdown applies the previous month's average cost to the change in claim
count, then applies the change in average cost to the current month's claim count.
All results are based on synthetic data.

## Run the project

In the RGui console, run the command below twice. Select `generate_claims.R`
the first time to create the input CSV. Select `claims_monitor.R` the second
time to validate the input and generate the reports.

```r
source(file.choose(), chdir = TRUE)
# Run the selected script from its own folder.
```

## Sample data

- [Three-claim example](claims.csv) for a quick look at the input format.
- [Full synthetic dataset](claims_demo.csv) with 1,200 claims across 12 months.

## Outputs

- [Monthly claims summary](output/monthly_claims_summary.csv)
- [Cost-driver breakdown](output/monthly_cost_drivers.csv)

![Monthly incurred cost by business line](output/monthly_incurred_cost.png)