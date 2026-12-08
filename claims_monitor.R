claim_records <- read.csv("claims_demo.csv", na.strings = c("", "NA"))
# Load the larger synthetic claims dataset.

required_input_columns <- c("claim_id", "claim_date", "line_of_business", "amount_paid_eur", "estimated_remaining_payment_eur")
# List the columns the script needs from the CSV.

missing_input_columns <- setdiff(required_input_columns, names(claim_records))
# names(claims) gets the actual column names.
# setdiff() returns the required names that are missing from the CSV.

if (length(missing_input_columns) > 0) {
  # Enter this block if at least one required column is missing.

  stop("Missing CSV columns: ", paste(missing_input_columns, collapse = ", "))
  # Join the missing names with commas and stop with an error.
}
# End the missing-column check.

if (anyNA(claim_records[required_input_columns])) {
  # Select the required columns and check whether any cell contains NA.

  stop("Missing values in required claim columns.")
  # Stop before calculating totals from incomplete data.
}
# End the missing-value check.

first_duplicate_claim_id_row <- anyDuplicated(claim_records$claim_id)
# Return 0 if all claim IDs are unique, or the row number of the first repeat.

if (first_duplicate_claim_id_row > 0) {
  # Run the next line only if a duplicate was found.

  stop(paste("Duplicate claim_id in row", first_duplicate_claim_id_row))
  # Build an error message and stop the script before it calculates totals.
}
# End the conditional block.

claim_records$total_incurred_cost_per_claim_eur <- claim_records$amount_paid_eur + claim_records$estimated_remaining_payment_eur
# $ selects a column. R adds paid and reserved amounts row by row
# and stores the result in a new column called total_incurred_cost_per_claim_eur.

print(head(claim_records))
# Show the first six claims.

has_estimated_payment_remaining <- claim_records$estimated_remaining_payment_eur > 0
# Mark each claim that still has an estimated payment remaining.

claims_with_estimated_payments_remaining <- claim_records[has_estimated_payment_remaining, ]
# In [rows, columns], has_estimated_payment_remaining keeps the TRUE rows.
# The blank after the comma keeps all columns.

print(head(claims_with_estimated_payments_remaining))
# Show up to six claims with an outstanding reserve.

incurred_cost_totals_by_business_line <- aggregate(
  # Create a summary table and store it as incurred_cost_totals_by_business_line.

  cbind(total_incurred_cost_by_business_line_eur = total_incurred_cost_per_claim_eur) ~ line_of_business,
  # Add individual claim costs within each business line.

  data = claim_records,
  # Use all claim records, including claims with no estimated payments remaining.

  FUN = sum
  # Add up total_incurred_cost_per_claim_eur within each group.
)
# Close the aggregate() call.

print(incurred_cost_totals_by_business_line)
# Display one row per line of business.

parsed_claim_dates <- as.Date(claim_records$claim_date, format = "%Y-%m-%d")
# Convert text such as "2025-01-17" into an R date.

if (anyNA(parsed_claim_dates)) {
  # Check whether any claim date could not be parsed.

  stop("Could not parse a claim_date. Expected YYYY-MM-DD.")
  # Stop before producing the monthly report with missing dates.
}
# End the date check.

claim_records$claim_month <- format(parsed_claim_dates, "%Y-%m")
# Turn each claim date into a year-month label such as "2025-01".

claim_records$one_count_per_claim <- 1L
# Give every row a count of one. Summing these ones counts the claims.

monthly_claims_summary <- aggregate(
  # Create one summary row per month and business line.

  cbind(
    monthly_business_line_claim_count = one_count_per_claim,
    # Add one for each claim in the group.

    monthly_amount_paid_eur = amount_paid_eur,
    # Add all amounts already paid in the group.

    monthly_estimated_remaining_payment_eur = estimated_remaining_payment_eur,
    # Add all estimated payments remaining in the group.

    monthly_total_incurred_cost_eur = total_incurred_cost_per_claim_eur
    # Add all incurred claim costs in the group.
  ) ~ claim_month + line_of_business,
  # Group each measure by claim month and business line.

  data = claim_records,
  # Take the measures and grouping columns from the full claims table.

  FUN = sum
  # Sum each of the four measures within each group.
)
# Close aggregate() and store the result in monthly_claims_summary.

monthly_claims_summary$monthly_average_incurred_cost_per_claim_eur <- round(
  monthly_claims_summary$monthly_total_incurred_cost_eur /
    monthly_claims_summary$monthly_business_line_claim_count,
  2
)
# Divide each group's total incurred cost by its claim count and round to cents.

monthly_claims_summary <- monthly_claims_summary[order(monthly_claims_summary$claim_month, monthly_claims_summary$line_of_business), ]
# Sort the rows by month, then by business line. Keep all columns.

print(head(monthly_claims_summary))
# Show the first six monthly summary rows.

dir.create("output", showWarnings = FALSE)
# Create an output folder. Reusing an existing folder is expected.

write.csv(monthly_claims_summary, "output/monthly_claims_summary.csv", row.names = FALSE)
# Export the full monthly table without adding R's row numbers.

monthly_incurred_cost_eur_by_business_line <- xtabs(
  monthly_total_incurred_cost_eur ~ line_of_business + claim_month,
  data = monthly_claims_summary
)
# Build a grid with business lines as rows and months as columns.
# Each cell holds the total incurred cost for that business line and month.

monthly_incurred_cost_thousands_eur_by_business_line <- monthly_incurred_cost_eur_by_business_line / 1000
# Convert euros to thousands of euros to make the chart easier to read.

chart_colors_by_business_line <- c(Liability = "#763B65", Motor = "#007D83", Property = "#D49B32")
# Assign a color to each business line.

png("output/monthly_incurred_cost.png", width = 1200, height = 720, res = 120)
# Send the next chart to a PNG file.

barplot(
  # Draw one stacked bar per month.

  monthly_incurred_cost_thousands_eur_by_business_line,
  # Use the business-line costs as the segments in each bar.

  col = chart_colors_by_business_line[rownames(monthly_incurred_cost_thousands_eur_by_business_line)],
  # Look up the color for each row by business-line name.

  main = "Monthly incurred claim_records cost by business line",
  # Set the chart title.

  ylab = "Incurred cost (EUR thousands)",
  # Label the vertical axis with the unit used in the chart.

  ylim = c(0, max(colSums(monthly_incurred_cost_thousands_eur_by_business_line)) * 1.2),
  # Leave space above the tallest monthly bar for the legend.

  las = 2,
  # Turn the month labels vertically so they fit.

  border = NA
  # Remove outlines between the colored segments.
)
# Finish drawing the bars.

legend("top", legend = names(chart_colors_by_business_line), fill = chart_colors_by_business_line, horiz = TRUE, bty = "n")
# Add a horizontal legend that maps colors to business lines.

invisible(dev.off())
# Close the chart file so the PNG is ready to open.

month_to_month_portfolio_cost_changes_eur <- diff(colSums(monthly_incurred_cost_eur_by_business_line))
# colSums() totals all business lines for each month.
# diff() subtracts each month's total from the following month's total.

largest_monthly_cost_change_position <- which.max(abs(month_to_month_portfolio_cost_changes_eur))
# abs() measures the size of each change. which.max() returns its position.

earlier_claim_month <- colnames(monthly_incurred_cost_eur_by_business_line)[largest_monthly_cost_change_position]
# Read the month at the start of the selected comparison.

later_claim_month <- colnames(monthly_incurred_cost_eur_by_business_line)[largest_monthly_cost_change_position + 1]
# The month at the other end of the comparison is one position later.

monthly_claim_counts_by_business_line <- xtabs(
  monthly_business_line_claim_count ~ line_of_business + claim_month,
  data = monthly_claims_summary
)
# Make the same business-line-by-month grid, this time with claim counts.

earlier_month_claim_count_by_business_line <- monthly_claim_counts_by_business_line[, earlier_claim_month]
# Before the comma is blank, so take all business lines for the previous month.

later_month_claim_count_by_business_line <- monthly_claim_counts_by_business_line[, later_claim_month]
# Take the claim counts for those same business lines in the current month.

earlier_month_total_incurred_cost_eur_by_business_line <- monthly_incurred_cost_eur_by_business_line[, earlier_claim_month]
# Get each business line's total incurred cost for the previous month.

later_month_total_incurred_cost_eur_by_business_line <- monthly_incurred_cost_eur_by_business_line[, later_claim_month]
# Get each business line's total incurred cost for the current month.

earlier_month_average_cost_per_claim_eur <- earlier_month_total_incurred_cost_eur_by_business_line / pmax(earlier_month_claim_count_by_business_line, 1)
# Calculate cost per claim. A business line with zero claims gets a rate of zero.

later_month_average_cost_per_claim_eur <- later_month_total_incurred_cost_eur_by_business_line / pmax(later_month_claim_count_by_business_line, 1)
# Calculate the same rate for the current month.

claim_count_cost_change_by_business_line_eur <- (later_month_claim_count_by_business_line - earlier_month_claim_count_by_business_line) * earlier_month_average_cost_per_claim_eur
# Measure the impact of the count change at the previous average cost.

average_claim_cost_effect_by_business_line_eur <- later_month_claim_count_by_business_line * (later_month_average_cost_per_claim_eur - earlier_month_average_cost_per_claim_eur)
# Measure the impact of the average cost change at the current claim count.

monthly_cost_change_by_business_line <- data.frame(
  # Create one row per business line for the selected month pair.

  line_of_business = rownames(monthly_incurred_cost_eur_by_business_line),
  # Use the business-line names from the cost grid.

  earlier_claim_month = earlier_claim_month,
  # State which month's costs are the starting point.

  later_claim_month = later_claim_month,
  # State which month's costs are compared with the starting month.

  earlier_month_claim_count = as.integer(earlier_month_claim_count_by_business_line),
  # Report the number of claims for this business line in the earlier month.

  later_month_claim_count = as.integer(later_month_claim_count_by_business_line),
  # Report the number of claims for this business line in the later month.

  cost_change_from_claim_count_eur = round(claim_count_cost_change_by_business_line_eur, 2),
  # Report how much of the cost change came from claim count.

  cost_change_from_average_claim_cost_eur = round(average_claim_cost_effect_by_business_line_eur, 2),
  # Report how much came from average cost per claim.

  total_incurred_cost_change_eur = round(later_month_total_incurred_cost_eur_by_business_line - earlier_month_total_incurred_cost_eur_by_business_line, 2)
  # Report the actual change in incurred cost for each business line.
)
# Close the table definition.

print(monthly_cost_change_by_business_line)
# Show the three business lines and their contributions in the console.

write.csv(monthly_cost_change_by_business_line, "output/monthly_cost_drivers.csv", row.names = FALSE)
# Save the breakdown beside the monthly summary and chart.
