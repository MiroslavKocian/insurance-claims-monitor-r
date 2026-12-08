# Monitor insurance claims ----
# Read claims_demo.csv and write the monthly reports to output/.
# Run this script from the project directory.


# Set up report paths and console output ----

input_file <- "claims_demo.csv"
output_directory <- "output"
monthly_summary_file <- file.path(output_directory, "monthly_claims_summary.csv")
monthly_chart_file <- file.path(output_directory, "monthly_incurred_cost.png")
monthly_cost_drivers_file <- file.path(output_directory, "monthly_cost_drivers.csv")

print_report_section <- function(title, report_rows) {
  cat("\n", title, "\n", strrep("-", nchar(title)), "\n", sep = "")
  print(report_rows, row.names = FALSE)
  cat("\n")
}
# Use the same heading and spacing for each console report.


# Load and validate claims_demo.csv ----

claim_records <- read.csv(
  input_file,
  na.strings = c("", "NA"),
  strip.white = TRUE
)

required_input_columns <- c(
  "claim_id",
  "claim_date",
  "line_of_business",
  "amount_paid_eur",
  "estimated_remaining_payment_eur"
)

missing_input_columns <- setdiff(required_input_columns, names(claim_records))
# Compare the required field names with the CSV header.

if (length(missing_input_columns) > 0L) {
  stop("Missing CSV columns: ", paste(missing_input_columns, collapse = ", "),
       call. = FALSE)
}

if (nrow(claim_records) == 0L) {
  stop("The CSV must contain at least one claim.", call. = FALSE)
}

claims_have_blank_ids <- any(!nzchar(trimws(as.character(claim_records$claim_id))))
claims_have_blank_business_lines <- any(!nzchar(trimws(claim_records$line_of_business)))
if (anyNA(claim_records[required_input_columns]) ||
    claims_have_blank_ids || claims_have_blank_business_lines) {
  stop("Missing or blank values in required claim columns.", call. = FALSE)
}

first_duplicate_claim_id_row <- anyDuplicated(claim_records$claim_id)
# anyDuplicated() returns 0 when every claim ID is unique.

if (first_duplicate_claim_id_row > 0L) {
  stop("Duplicate claim_id in data row ", first_duplicate_claim_id_row, ".",
       call. = FALSE)
}

amount_columns <- c("amount_paid_eur", "estimated_remaining_payment_eur")
for (amount_column in amount_columns) {
  amount_values <- claim_records[[amount_column]]
  if (!is.numeric(amount_values) || any(!is.finite(amount_values))) {
    stop("Expected finite numeric amounts in ", amount_column, ".", call. = FALSE)
  }
}

claim_date_text <- as.character(claim_records$claim_date)
parsed_claim_dates <- as.Date(claim_date_text, format = "%Y-%m-%d")
# Convert the CSV text to dates before deciding which month gets each claim.

if (anyNA(parsed_claim_dates) ||
    any(format(parsed_claim_dates, "%Y-%m-%d") != claim_date_text)) {
  stop("Invalid claim_date. Expected a calendar date in YYYY-MM-DD format.",
       call. = FALSE)
}


# Calculate and preview claim costs ----

claim_records$total_incurred_cost_per_claim_eur <-
  claim_records$amount_paid_eur + claim_records$estimated_remaining_payment_eur
# Add the paid amount and the estimated remaining payment for each claim.

print_report_section(
  "Claim preview (up to 6 rows)",
  head(claim_records)
)

has_estimated_payment_remaining <- claim_records$estimated_remaining_payment_eur > 0
claims_with_estimated_payments_remaining <-
  claim_records[has_estimated_payment_remaining, , drop = FALSE]
# Keep the complete rows for claims that still have an estimated payment remaining.

print_report_section(
  "Claims with estimated payments remaining (up to 6 rows)",
  head(claims_with_estimated_payments_remaining)
)


# Summarize incurred cost by business line ----

incurred_cost_totals_by_business_line <- aggregate(
  cbind(
    total_incurred_cost_by_business_line_eur = total_incurred_cost_per_claim_eur
  ) ~ line_of_business,
  data = claim_records,
  FUN = sum
)
# Add up each business line's incurred costs across all months.

print_report_section(
  "Total incurred cost by business line (EUR)",
  incurred_cost_totals_by_business_line
)


# Write monthly_claims_summary.csv ----

claim_records$claim_month <- format(parsed_claim_dates, "%Y-%m")
claim_records$one_count_per_claim <- 1L
# The claim date determines the month, and each row contributes one claim.

monthly_claims_summary <- aggregate(
  cbind(
    monthly_business_line_claim_count = one_count_per_claim,
    monthly_amount_paid_eur = amount_paid_eur,
    monthly_estimated_remaining_payment_eur = estimated_remaining_payment_eur,
    monthly_total_incurred_cost_eur = total_incurred_cost_per_claim_eur
  ) ~ claim_month + line_of_business,
  data = claim_records,
  FUN = sum
)
# Produce one row for each month and business line represented in the input.

monthly_claims_summary$monthly_average_incurred_cost_per_claim_eur <- round(
  monthly_claims_summary$monthly_total_incurred_cost_eur /
    monthly_claims_summary$monthly_business_line_claim_count,
  digits = 2L
)

monthly_row_order <- order(
  monthly_claims_summary$claim_month,
  monthly_claims_summary$line_of_business
)
monthly_claims_summary <- monthly_claims_summary[monthly_row_order, , drop = FALSE]
rownames(monthly_claims_summary) <- NULL

print_report_section(
  "Monthly claims summary (up to 6 rows)",
  head(monthly_claims_summary)
)

dir.create(output_directory, showWarnings = FALSE)
write.csv(monthly_claims_summary, monthly_summary_file, row.names = FALSE)


# Write monthly_incurred_cost.png ----

monthly_incurred_cost_eur_by_business_line <- xtabs(
  monthly_total_incurred_cost_eur ~ line_of_business + claim_month,
  data = monthly_claims_summary
)
# Arrange business lines as rows and months as columns for the chart and comparison.

write_monthly_incurred_cost_chart <- function(monthly_costs_eur, chart_file) {
  costs_in_thousands_eur <- monthly_costs_eur / 1000
  business_line_labels <- rownames(costs_in_thousands_eur)

  demo_colors_by_business_line <- c(
    Liability = "#763B65",
    Motor = "#007D83",
    Property = "#D49B32"
  )
  business_line_colors <- unname(demo_colors_by_business_line[business_line_labels])
  if (anyNA(business_line_colors)) {
    business_line_colors <- hcl.colors(length(business_line_labels), "Dark 3")
  }
  # Keep the demo colors when all plotted business lines have assigned colors.

  chart_limits <- range(0, apply(costs_in_thousands_eur, 2L, cumsum))
  chart_limits[2L] <- chart_limits[2L] + max(diff(chart_limits) * 0.2, 1)
  # Include the stacked bar heights and leave room for the legend.

  png(chart_file, width = 1440, height = 840, res = 144)
  on.exit(invisible(dev.off()))
  # Close the PNG device when the function finishes, even if plotting fails.

  par(mar = c(5, 5, 4, 1.5), las = 1)
  month_bar_positions <- barplot(
    costs_in_thousands_eur,
    col = business_line_colors,
    main = "Monthly incurred claims cost by business line",
    xlab = "Claim month",
    ylab = "Incurred cost (EUR thousands)",
    ylim = chart_limits,
    axisnames = FALSE,
    border = NA
  )

  axis(
    1L,
    at = month_bar_positions,
    labels = colnames(costs_in_thousands_eur),
    cex.axis = 0.8,
    gap.axis = 0.25
  )
  legend(
    "top",
    legend = business_line_labels,
    fill = business_line_colors,
    horiz = TRUE,
    bty = "n",
    cex = 0.9
  )
}

write_monthly_incurred_cost_chart(
  monthly_incurred_cost_eur_by_business_line,
  monthly_chart_file
)


# Write monthly_cost_drivers.csv ----

monthly_claim_counts_by_business_line <- xtabs(
  monthly_business_line_claim_count ~ line_of_business + claim_month,
  data = monthly_claims_summary
)

calculate_monthly_cost_drivers <- function(monthly_costs_eur, monthly_claim_counts) {
  reported_claim_months <- colnames(monthly_costs_eur)
  calendar_month_numbers <-
    as.integer(substr(reported_claim_months, 1L, 4L)) * 12L +
    as.integer(substr(reported_claim_months, 6L, 7L))

  consecutive_month_positions <- which(diff(calendar_month_numbers) == 1L)
  # Only compare months that are one calendar month apart, including year boundaries.

  if (length(consecutive_month_positions) == 0L) {
    return(data.frame(
      line_of_business = character(),
      earlier_claim_month = character(),
      later_claim_month = character(),
      earlier_month_claim_count = integer(),
      later_month_claim_count = integer(),
      cost_change_from_claim_count_eur = numeric(),
      cost_change_from_average_claim_cost_eur = numeric(),
      total_incurred_cost_change_eur = numeric()
    ))
  }
  # The CSV still has its column headers when there is no consecutive month pair.

  portfolio_cost_changes_eur <- diff(colSums(monthly_costs_eur))
  largest_change_position <- which.max(
    abs(portfolio_cost_changes_eur[consecutive_month_positions])
  )
  earlier_month_position <- consecutive_month_positions[largest_change_position]
  earlier_claim_month <- reported_claim_months[earlier_month_position]
  later_claim_month <- reported_claim_months[earlier_month_position + 1L]
  # Find the largest change in either direction and identify the two months.

  earlier_month_claim_count <- as.integer(monthly_claim_counts[, earlier_claim_month])
  later_month_claim_count <- as.integer(monthly_claim_counts[, later_claim_month])
  earlier_month_incurred_cost_eur <- as.numeric(monthly_costs_eur[, earlier_claim_month])
  later_month_incurred_cost_eur <- as.numeric(monthly_costs_eur[, later_claim_month])

  earlier_average_cost_per_claim_eur <-
    earlier_month_incurred_cost_eur / pmax(earlier_month_claim_count, 1L)
  later_average_cost_per_claim_eur <-
    later_month_incurred_cost_eur / pmax(later_month_claim_count, 1L)
  # A business line with no claims contributes zero cost and has a zero average.

  cost_change_from_claim_count_eur <-
    (later_month_claim_count - earlier_month_claim_count) *
    earlier_average_cost_per_claim_eur
  # Multiply the change in claim count by the earlier month's average cost per claim.

  cost_change_from_average_claim_cost_eur <- later_month_claim_count *
    (later_average_cost_per_claim_eur - earlier_average_cost_per_claim_eur)
  # Multiply the change in average cost per claim by the later month's claim count.

  data.frame(
    line_of_business = rownames(monthly_costs_eur),
    earlier_claim_month = earlier_claim_month,
    later_claim_month = later_claim_month,
    earlier_month_claim_count = earlier_month_claim_count,
    later_month_claim_count = later_month_claim_count,
    cost_change_from_claim_count_eur = round(cost_change_from_claim_count_eur, 2L),
    cost_change_from_average_claim_cost_eur = round(
      cost_change_from_average_claim_cost_eur,
      2L
    ),
    total_incurred_cost_change_eur = round(
      later_month_incurred_cost_eur - earlier_month_incurred_cost_eur,
      2L
    )
  )
  # Keep full precision in the calculations and round only the report amounts.
}

monthly_cost_change_by_business_line <- calculate_monthly_cost_drivers(
  monthly_incurred_cost_eur_by_business_line,
  monthly_claim_counts_by_business_line
)

cost_driver_title <- if (nrow(monthly_cost_change_by_business_line) > 0L) {
  sprintf(
    "Largest month-to-month incurred cost change: %s to %s (EUR)",
    monthly_cost_change_by_business_line$earlier_claim_month[1L],
    monthly_cost_change_by_business_line$later_claim_month[1L]
  )
} else {
  "Monthly cost drivers (no consecutive months to compare)"
}
print_report_section(cost_driver_title, monthly_cost_change_by_business_line)

write.csv(
  monthly_cost_change_by_business_line,
  monthly_cost_drivers_file,
  row.names = FALSE
)


# Confirm the report files ----

cat(
  "\nReport files written\n",
  "--------------------\n",
  "Monthly claims summary: ", monthly_summary_file, "\n",
  "Monthly incurred cost chart: ", monthly_chart_file, "\n",
  "Monthly cost drivers: ", monthly_cost_drivers_file, "\n\n",
  sep = ""
)

# End of claims_monitor.R
