set.seed(42)
# Start the random generator at a fixed point so reruns reproduce the sample.

months <- seq(as.Date("2025-01-01"), by = "month", length.out = 12)
# Create the first day of each month in 2025.

month_starts <- rep(months, each = 100)
# Repeat each month 100 times to create 100 claims per month.

n <- length(month_starts)
# Count the claims to generate. The result is 1200.

claim_date <- month_starts + sample(0:27, n, replace = TRUE)
# Add a random number of days to each month start. Days 1 to 28 fit every month.

line_of_business <- sample(c("Motor", "Property", "Liability"), n, replace = TRUE)
# Pick one business line per claim. replace = TRUE allows repeated picks.

typical_cost <- c(Motor = 1600, Property = 5400, Liability = 3300)
# Give each business line a different starting cost in euros.

incurred_eur <- round(typical_cost[line_of_business] * runif(n, 0.25, 3), 2)
# Look up each claim's starting cost and multiply it by a random factor.

paid_fraction <- sample(c(0, 0.25, 0.50, 0.75, 1), n, replace = TRUE)
# Give each claim a paid share between 0% and 100%.

paid_eur <- round(incurred_eur * paid_fraction, 2)
# Convert the paid share to a euro amount and round to cents.

demo_claims <- data.frame(
  # Build the input table for the claims monitor.

  claim_id = seq_len(n),
  # Assign unique IDs from 1 through 1200.

  claim_date = claim_date,
  # Store the date of each claim for monthly reporting.

  line_of_business = line_of_business,
  # Store the business line selected for each claim.

  paid_eur = paid_eur,
  # Store the amount already paid.

  case_reserve_eur = round(incurred_eur - paid_eur, 2)
  # Store the remaining amount as the case reserve.
)
# Close the data.frame() call.

write.csv(demo_claims, "claims_demo.csv", row.names = FALSE)
# Export the data without adding R's row numbers as a CSV column.

print(nrow(demo_claims))
# Confirm that the generated table has 1200 rows.