claims <- read.csv("claims_demo.csv", na.strings = c("", "NA"))
# Load the larger synthetic claims dataset.

required_columns <- c("claim_id", "claim_date", "line_of_business", "paid_eur", "case_reserve_eur")
# List the columns the script needs from the CSV.

missing_columns <- setdiff(required_columns, names(claims))
# names(claims) gets the actual column names.
# setdiff() returns the required names that are missing from the CSV.

if (length(missing_columns) > 0) {
  # Enter this block if at least one required column is missing.

  stop("Missing CSV columns: ", paste(missing_columns, collapse = ", "))
  # Join the missing names with commas and stop with an error.
}
# End the missing-column check.

if (anyNA(claims[required_columns])) {
  # Select the required columns and check whether any cell contains NA.

  stop("Missing values in required claim columns.")
  # Stop before calculating totals from incomplete data.
}
# End the missing-value check.

duplicate_row <- anyDuplicated(claims$claim_id)
# Return 0 if all claim IDs are unique, or the row number of the first repeat.

if (duplicate_row > 0) {
  # Run the next line only if a duplicate was found.

  stop(paste("Duplicate claim_id in row", duplicate_row))
  # Build an error message and stop the script before it calculates totals.
}
# End the conditional block.

claims$incurred_eur <- claims$paid_eur + claims$case_reserve_eur
# $ selects a column. R adds paid and reserved amounts row by row
# and stores the result in a new column called incurred_eur.

print(head(claims))
# Show the first six claims.

has_reserve <- claims$case_reserve_eur > 0
# Store TRUE, TRUE, FALSE in a separate variable, in claim order.

claims_with_reserves <- claims[has_reserve, ]
# In [rows, columns], has_reserve keeps the TRUE rows.
# The blank after the comma keeps all columns.

print(head(claims_with_reserves))
# Show up to six claims with an outstanding reserve.

incurred_by_business <- aggregate(
  # Create a summary table and store it as incurred_by_business.

  incurred_eur ~ line_of_business,
  # Read ~ as "by": summarize incurred_eur by line_of_business.

  data = claims,
  # Use the full claims table, including claim 103 with zero reserve.

  FUN = sum
  # Add up incurred_eur within each group.
)
# Close the aggregate() call.

print(incurred_by_business)
# Display one row per line of business.

claim_dates <- as.Date(claims$claim_date, format = "%Y-%m-%d")
# Convert text such as "2025-01-17" into an R date.

if (anyNA(claim_dates)) {
  # Check whether any claim date could not be parsed.

  stop("Could not parse a claim_date. Expected YYYY-MM-DD.")
  # Stop before producing the monthly report with missing dates.
}
# End the date check.

claims$claim_month <- format(claim_dates, "%Y-%m")
# Turn each claim date into a year-month label such as "2025-01".

claims$claim_count <- 1L
# Give every row a count of one. Summing these ones counts the claims.

monthly_summary <- aggregate(
  # Create one summary row per month and business line.

  cbind(claim_count, paid_eur, case_reserve_eur, incurred_eur) ~ claim_month + line_of_business,
  # cbind() puts the four measures side by side. The right side defines the two grouping columns.

  data = claims,
  # Take the measures and grouping columns from the full claims table.

  FUN = sum
  # Sum each of the four measures within each group.
)
# Close aggregate() and store the result in monthly_summary.

monthly_summary$avg_incurred_eur <- round(monthly_summary$incurred_eur / monthly_summary$claim_count, 2)
# Divide each group's total incurred cost by its claim count and round to cents.

monthly_summary <- monthly_summary[order(monthly_summary$claim_month, monthly_summary$line_of_business), ]
# Sort the rows by month, then by business line. Keep all columns.

print(head(monthly_summary))
# Show the first six monthly summary rows.

dir.create("output", showWarnings = FALSE)
# Create an output folder. Reusing an existing folder is expected.

write.csv(monthly_summary, "output/monthly_claims_summary.csv", row.names = FALSE)
# Export the full monthly table without adding R's row numbers.

monthly_costs <- xtabs(incurred_eur ~ line_of_business + claim_month, data = monthly_summary)
# Build a grid with business lines as rows and months as columns.
# Each cell holds the total incurred cost for that business line and month.

monthly_costs_k <- monthly_costs / 1000
# Convert euros to thousands of euros to make the chart easier to read.

chart_colors <- c(Liability = "#763B65", Motor = "#007D83", Property = "#D49B32")
# Assign a color to each business line.

png("output/monthly_incurred_cost.png", width = 1200, height = 720, res = 120)
# Send the next chart to a PNG file.

barplot(
  # Draw one stacked bar per month.

  monthly_costs_k,
  # Use the business-line costs as the segments in each bar.

  col = chart_colors[rownames(monthly_costs_k)],
  # Look up the color for each row by business-line name.

  main = "Monthly incurred claims cost by business line",
  # Set the chart title.

  ylab = "Incurred cost (EUR thousands)",
  # Label the vertical axis with the unit used in the chart.

  ylim = c(0, max(colSums(monthly_costs_k)) * 1.2),
  # Leave space above the tallest monthly bar for the legend.

  las = 2,
  # Turn the month labels vertically so they fit.

  border = NA
  # Remove outlines between the colored segments.
)
# Finish drawing the bars.

legend("top", legend = names(chart_colors), fill = chart_colors, horiz = TRUE, bty = "n")
# Add a horizontal legend that maps colors to business lines.

invisible(dev.off())
# Close the chart file so the PNG is ready to open.

portfolio_change <- diff(colSums(monthly_costs))
# colSums() totals all business lines for each month.
# diff() subtracts each month's total from the following month's total.

largest_change_index <- which.max(abs(portfolio_change))
# abs() measures the size of each change. which.max() returns its position.

previous_month <- colnames(monthly_costs)[largest_change_index]
# The first change compares month 1 with month 2, so it starts at month 1.

current_month <- colnames(monthly_costs)[largest_change_index + 1]
# The month at the other end of the comparison is one position later.

monthly_counts <- xtabs(claim_count ~ line_of_business + claim_month, data = monthly_summary)
# Make the same business-line-by-month grid, this time with claim counts.

previous_count <- monthly_counts[, previous_month]
# Before the comma is blank, so take all business lines for the previous month.

current_count <- monthly_counts[, current_month]
# Take the claim counts for those same business lines in the current month.

previous_cost <- monthly_costs[, previous_month]
# Get each business line's total incurred cost for the previous month.

current_cost <- monthly_costs[, current_month]
# Get each business line's total incurred cost for the current month.

previous_average <- previous_cost / pmax(previous_count, 1)
# Calculate cost per claim. A business line with zero claims gets a rate of zero.

current_average <- current_cost / pmax(current_count, 1)
# Calculate the same rate for the current month.

count_effect <- (current_count - previous_count) * previous_average
# Measure the impact of the count change at the previous average cost.

average_cost_effect <- current_count * (current_average - previous_average)
# Measure the impact of the average cost change at the current claim count.

cost_drivers <- data.frame(
  # Create one row per business line for the selected month pair.

  line_of_business = rownames(monthly_costs),
  # Use the business-line names from the cost grid.

  previous_month = previous_month, current_month = current_month,
  # Record the same comparison period on each row.

  previous_claims = as.integer(previous_count), current_claims = as.integer(current_count),
  # Include both claim counts so the reader can check the volume change.

  count_effect_eur = round(count_effect, 2),
  # Report how much of the cost change came from claim count.

  average_cost_effect_eur = round(average_cost_effect, 2),
  # Report how much came from average cost per claim.

  total_change_eur = round(current_cost - previous_cost, 2)
  # Report the actual change in incurred cost for each business line.
)
# Close the table definition.

print(cost_drivers)
# Show the three business lines and their contributions in the console.

write.csv(cost_drivers, "output/monthly_cost_drivers.csv", row.names = FALSE)
# Save the breakdown beside the monthly summary and chart.

