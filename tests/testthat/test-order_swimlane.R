df_lanes <- function() {
  data.frame(
    lane = c("s1", "s2", "s3", "s4"),
    weeks = c(30, 10, 40, 20),
    arm = c("A", "A", "B", "B")
  )
}

test_that("order_swimlane relevels the passed id column, whatever its name", {
  out <- order_swimlane(df_lanes(), lane, weeks)
  expect_s3_class(out$lane, "factor")
  expect_equal(levels(out$lane), c("s2", "s4", "s1", "s3"))
  expect_false("subject" %in% setdiff(names(out), names(df_lanes())))
})

test_that("order_swimlane sorts within groups, groups descending", {
  out <- order_swimlane(df_lanes(), lane, weeks, arm)
  # arm B block first (bottom of plot), ascending duration within arm
  expect_equal(levels(out$lane), c("s4", "s3", "s2", "s1"))
})

test_that(".desc reverses the order within groups", {
  expect_equal(
    levels(order_swimlane(df_lanes(), lane, weeks, .desc = TRUE)$lane),
    c("s3", "s1", "s4", "s2")
  )
  expect_equal(
    levels(order_swimlane(df_lanes(), lane, weeks, arm, .desc = TRUE)$lane),
    c("s3", "s4", "s1", "s2")
  )
})

test_that("several rows per subject are ordered on one value per subject", {
  # a totals 30 over three rows, b totals 20 in one
  df_long <- data.frame(lane = c("a", "a", "a", "b"), weeks = c(10, 10, 10, 20))
  out <- order_swimlane(df_long, lane, weeks)
  expect_equal(levels(out$lane), c("b", "a"))
  expect_equal(nrow(out), 4)

  df_intervals <- data.frame(lane = c("a", "a", "b"), end = c(4, 9, 12))
  expect_equal(
    levels(order_swimlane(df_intervals, lane, end, .fun = max)$lane),
    c("a", "b")
  )
})

test_that("order_swimlane accepts dates and orders on the latest", {
  df_dates <- data.frame(
    lane = c("s1", "s2", "s2"),
    last_seen = as.Date(c("2026-03-01", "2026-01-15", "2026-02-01"))
  )
  out <- order_swimlane(df_dates, lane, last_seen)
  expect_equal(levels(out$lane), c("s2", "s1"))
})

test_that("order_swimlane accepts an expression", {
  df <- data.frame(lane = c("a", "b"), start = c(0, 5), end = c(10, 8))
  expect_equal(levels(order_swimlane(df, lane, end - start)$lane), c("b", "a"))
})

test_that("order_swimlane ignores grouping for the order and keeps it", {
  grouped <- dplyr::group_by(df_lanes(), arm)
  out <- order_swimlane(grouped, lane, weeks)
  expect_equal(levels(out$lane), c("s2", "s4", "s1", "s3"))
  expect_equal(dplyr::group_vars(out), "arm")
  by_lane <- order_swimlane(dplyr::group_by(df_lanes(), lane), lane, weeks)
  expect_equal(dplyr::group_vars(by_lane), "lane")
})

test_that("order_swimlane validates its inputs", {
  expect_snapshot(error = TRUE, order_swimlane(df_lanes(), nope, weeks))
  expect_snapshot(error = TRUE, order_swimlane(df_lanes(), lane, arm))
})
