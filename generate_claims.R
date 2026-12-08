set.seed(42)
# Start the random generator at a fixed point so reruns reproduce the sample.

first_day_of_each_month <- seq(as.Date("2025-01-01"), by = "month", length.out = 12)
# Create the first day of each calendar month in 2025.

month_start_for_each_claim <- rep(first_day_of_each_month, each = 100)
# Repeat each month 100 times to create 100 claims per month.

number_of_claims_to_generate <- length(month_start_for_each_claim)
# Count the claims to generate. The result is 1200.

generated_claim_dates <- month_start_for_each_claim + sample(0:27, number_of_claims_to_generate, replace = TRUE)
# Add a random number of days to each month start. Days 1 to 28 fit every month.

generated_business_lines <- sample(c("Motor", "Property", "Liability"), number_of_claims_to_generate, replace = TRUE)
# Pick one business line per claim. replace = TRUE allows repeated picks.

starting_cost_eur_by_business_line <- c(Motor = 1600, Property = 5400, Liability = 3300)
# Give each business line a different starting cost in euros.

simulated_total_incurred_cost_eur <- round(starting_cost_eur_by_business_line[generated_business_lines] * runif(number_of_claims_to_generate, 0.25, 3), 2)
# Look up each claim's starting cost and multiply it by a random factor.

simulated_paid_fraction <- sample(c(0, 0.25, 0.50, 0.75, 1), number_of_claims_to_generate, replace = TRUE)
# Choose what share of each simulated claim cost has already been paid.

simulated_amount_paid_eur <- round(simulated_total_incurred_cost_eur * simulated_paid_fraction, 2)
# Convert the paid share to a euro amount and round to cents.

synthetic_claims_input <- data.frame(
  # Build the input table for the claims monitor.

  claim_id = seq_len(number_of_claims_to_generate),
  # Assign unique IDs from 1 through 1200.

  claim_date = generated_claim_dates,
  # Store the date of each claim for monthly reporting.

  line_of_business = generated_business_lines,
  # Store the business line selected for each claim.

  amount_paid_eur = simulated_amount_paid_eur,
  # Store the amount already paid.

  estimated_remaining_payment_eur = round(simulated_total_incurred_cost_eur - simulated_amount_paid_eur, 2)
  # Store the remaining amount as the case reserve.
)
# Close the data.frame() call.

write.csv(synthetic_claims_input, "claims_demo.csv", row.names = FALSE)
# Export the data without adding R's row numbers as a CSV column.

print(nrow(synthetic_claims_input))
# Confirm that the generated table has 1200 rows.
