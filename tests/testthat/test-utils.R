test_that("quo_col_name extracts symbol and string columns", {
  expect_equal(quo_col_name(rlang::quo(subject)), "subject")
  expect_equal(quo_col_name(rlang::quo("subject")), "subject")
  expect_length(quo_col_name(rlang::quo(factor(subject))), 0)
})

test_that("check_swimlane_cols errors informatively on missing columns", {
  df <- data.frame(a = 1)
  expect_invisible(check_swimlane_cols(df, "a", "geom_swimlane"))
  expect_snapshot(
    error = TRUE,
    check_swimlane_cols(df, c("a", "b", "c"), "geom_swimlane")
  )
})

test_that("swim_drop_na removes rows where the quosure is NA", {
  df <- data.frame(x = c(1, NA, 3), y = c("a", "b", NA))
  drop_x <- swim_drop_na(rlang::quo(x))
  expect_equal(drop_x(df)$x, c(1, 3))
  drop_y <- swim_drop_na(rlang::quo(y))
  expect_equal(drop_y(df)$y, c("a", "b"))
})

test_that("swim_layer_data validates now for a data frame, later otherwise", {
  df <- data.frame(a = 1:2)
  quos <- list(rlang::quo(a))
  expect_s3_class(swim_layer_data(quos, "geom_swimlane", data = df), "data.frame")
  deferred <- swim_layer_data(quos, "geom_swimlane")
  expect_type(deferred, "closure")
  expect_equal(deferred(df), df)
  from_fn <- swim_layer_data(quos, "geom_swimlane", data = function(d) d[1, , drop = FALSE])
  expect_equal(nrow(from_fn(df)), 1)
  expect_snapshot(
    error = TRUE,
    swim_layer_data(list(rlang::quo(b)), "geom_swimlane", data = df)
  )
})

test_that("swim_distinct keeps one row per distinct observation", {
  df <- data.frame(id = c("a", "a", "b"), t = c(1, 1, 1), other = 1:3)
  out <- swim_distinct(list(rlang::quo(id), rlang::quo(t)))(df)
  expect_equal(out$other, c(1, 3))
})

test_that("swim_lane_end keeps each subject's row with the largest position", {
  df <- data.frame(id = c("a", "a", "b", "a"), t = c(4, 9, 7, 2), other = 1:4)
  out <- swim_lane_end(rlang::quo(id), rlang::quo(t))(df)
  expect_equal(out$other, c(2, 3))
})

test_that("swim_as_column turns a string into a column reference", {
  expect_equal(quo_col_name(swim_as_column(rlang::quo("subject"))), "subject")
  expect_true(rlang::quo_is_symbol(swim_as_column(rlang::quo("subject"))))
  expect_true(rlang::quo_is_null(swim_as_column(rlang::quo(NULL))))
})

test_that("swim_dots standardises colour and lifts out show.legend", {
  dots <- swim_dots(color = "red", alpha = 0.5, show.legend = FALSE, colour = "blue")
  expect_equal(dots$colour, "red")
  expect_false(dots$show.legend)
  expect_equal(dots$params, list(alpha = 0.5))
  expect_equal(swim_dots(colour = "blue")$colour, "blue")
})

test_that("swim_legend_factor orders levels and moves chosen ones last", {
  expect_equal(levels(swim_legend_factor(c("b", "a", "c"))), c("a", "b", "c"))
  expect_equal(
    levels(swim_legend_factor(c("b", "a", "c"), last = "a")), c("b", "c", "a")
  )
  x <- factor(c("b", "a"), levels = c("b", "a"))
  expect_equal(levels(swim_legend_factor(x)), c("b", "a"))
  # a level to move last is only added when it occurs
  expect_equal(levels(swim_legend_factor(c("b", "a"), last = "z")), c("a", "b"))
})

test_that("swim_discrete_id makes numeric ids discrete and records the id", {
  out <- swim_discrete_id(rlang::quo(id))(data.frame(id = c(20, 3)))
  expect_s3_class(out$id, "factor")
  expect_equal(out$.swim_id, c("20", "3"))
})
