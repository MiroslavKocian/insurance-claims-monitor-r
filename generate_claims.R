# Generate claims_demo.csv ----
# Create a reproducible synthetic input for claims_monitor.R.
# Run this script from the project directory.


# Set up the simulation ----

set.seed(42)
# Keep the same random draws when regenerating the demo.

first_day_of_each_month <- seq(
  from = as.Date("2025-01-01"),
  by = "month",
  length.out = 12L
)
# Cover all 12 months of 2025.

claims_per_month <- 100L
month_start_for_each_claim <- rep(first_day_of_each_month, each = claims_per_month)
number_of_claims_to_generate <- length(month_start_for_each_claim)
# Give each generated claim a month and count the resulting records.


# Simulate claim dates and amounts ----

generated_claim_dates <- month_start_for_each_claim +
  sample(0:27, number_of_claims_to_generate, replace = TRUE)
# A day offset from 0 to 27 stays within the assigned calendar month.

generated_business_lines <- sample(
  c("Motor", "Property", "Liability"),
  number_of_claims_to_generate,
  replace = TRUE
)
# Choose a business line independently for each claim.

starting_cost_eur_by_business_line <- c(
  Motor = 1600,
  Property = 5400,
  Liability = 3300
)

simulated_total_incurred_cost_eur <- round(
  starting_cost_eur_by_business_line[generated_business_lines] *
    runif(number_of_claims_to_generate, min = 0.25, max = 3),
  digits = 2L
)
# Scale each business line's starting cost by a random multiplier.

simulated_paid_fraction <- sample(
  c(0, 0.25, 0.50, 0.75, 1),
  number_of_claims_to_generate,
  replace = TRUE
)

simulated_amount_paid_eur <- round(
  simulated_total_incurred_cost_eur * simulated_paid_fraction,
  digits = 2L
)
# Convert the selected paid fraction to a euro amount.


# Write claims_demo.csv ----

synthetic_claims_input <- data.frame(
  claim_id = seq_len(number_of_claims_to_generate),
  claim_date = generated_claim_dates,
  line_of_business = generated_business_lines,
  amount_paid_eur = simulated_amount_paid_eur,
  estimated_remaining_payment_eur = round(
    simulated_total_incurred_cost_eur - simulated_amount_paid_eur,
    digits = 2L
  )
)
# Save the two components of claim cost as separate columns.

write.csv(synthetic_claims_input, "claims_demo.csv", row.names = FALSE)

cat(
  "\nGenerated claims CSV\n",
  "--------------------\n",
  "File: claims_demo.csv\n",
  "Claims written: ", nrow(synthetic_claims_input), "\n\n",
  sep = ""
)

# End of generate_claims.R
