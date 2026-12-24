# Small deterministic disposition table used across geom tests
swim_test_data <- function() {
  data.frame(
    id = c("s1", "s2", "s3", "s4"),
    weeks = c(30, 10, 40, 20),
    arm = c("A", "A", "B", "B"),
    status = c("Progression", NA, "Completed", "Adverse event"),
    response = c(12, NA, 25, NA),
    baseline = c("Prior therapy", NA, "Prior therapy", NA)
  )
}

swim_test_plot <- function() {
  ggplot2::ggplot(order_swimlane(swim_test_data(), id, weeks, arm))
}

# Events kept in a table of their own, as trial data usually arrives
swim_test_events <- function() {
  data.frame(
    id = c("s1", "s3", "s3", "s4"),
    week = c(12, 8, 25, 15),
    event = c("Response", "Response", "Progression", "Response")
  )
}

built_layer <- function(plot, i) {
  ggplot2::ggplot_build(plot)$data[[i]]
}

# One entry per legend, in display order, naming the aesthetics it shows
built_legends <- function(plot) {
  params <- ggplot2::ggplot_build(plot)$plot$guides$params
  unname(lapply(params, function(x) {
    sort(setdiff(names(x$key), c(".value", ".label")))
  }))
}

# Drawing and unit conversion need a graphics device; without one R opens
# Rplots.pdf in the test directory.
with_null_device <- function(code) {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  force(code)
}

# testthat deletes snapshot files that no expectation touched, which is every
# SVG when vdiffr is missing and the test is skipped. Announcing the file
# first keeps it. The skip ends the test, so use this once per test_that():
# a second call would never announce its file.
expect_swim_doppelganger <- function(title, fig) {
  testthat::announce_snapshot_file(name = paste0(title, ".svg"))
  testthat::skip_if_not_installed("vdiffr")
  vdiffr::expect_doppelganger(title, fig)
}
