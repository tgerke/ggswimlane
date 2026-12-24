test_that("theme_swimlane returns a complete theme with swimlane defaults", {
  thm <- theme_swimlane()
  expect_s3_class(thm, "theme")
  expect_equal(thm$legend.position, "right")
  expect_s3_class(thm$axis.title.y, "element_blank")
  expect_s3_class(thm$panel.grid.major.y, "element_blank")
})

test_that("legend chooses the legend layout", {
  expect_equal(theme_swimlane(legend = "top")$legend.position, "top")
  expect_equal(theme_swimlane(legend = "top")$legend.location, "plot")
  expect_equal(theme_swimlane(legend = "bottom")$legend.position, "bottom")
  expect_equal(theme_swimlane(legend = "none")$legend.position, "none")
  expect_snapshot(error = TRUE, theme_swimlane(legend = "left"))
})

test_that("extra_margin_r makes room to the right of the panel", {
  # points taken up by everything to the right of the panel
  right_of_panel <- function(plot, extra, ...) {
    with_null_device({
      g <- ggplot2::ggplotGrob(
        plot + theme_swimlane(extra_margin_r = extra, ...)
      )
      cols <- seq(g$layout$r[g$layout$name == "panel"] + 1, length(g$widths))
      sum(grid::convertWidth(g$widths[cols], "pt", valueOnly = TRUE))
    })
  }
  no_legend <- swim_test_plot() + geom_swimlane(id, weeks)
  with_legend <- swim_test_plot() + geom_swimlane(id, weeks, arm)

  # beside a right-hand legend the room goes between panel and legend, once
  expect_equal(
    right_of_panel(with_legend, 40) - right_of_panel(with_legend, 0), 40
  )
  expect_equal(
    as.numeric(theme_swimlane(extra_margin_r = 40)$legend.box.spacing) -
      as.numeric(theme_swimlane(extra_margin_r = 0)$legend.box.spacing),
    40
  )
  # a plot that draws no legend still gets the room
  expect_equal(
    right_of_panel(no_legend, 40) - right_of_panel(no_legend, 0), 40
  )
  expect_equal(
    right_of_panel(no_legend, 40, legend = "top") -
      right_of_panel(no_legend, 0, legend = "top"),
    40
  )
})

test_that("gutter sets the space between subject labels and lanes", {
  expect_equal(
    as.numeric(theme_swimlane(gutter = 26)$axis.text.y.left$margin[2]), 26
  )
})

test_that("theme arguments pass through ...", {
  thm <- theme_swimlane(legend.position = "bottom")
  expect_equal(thm$legend.position, "bottom")
})

test_that("base_family reaches the base text element", {
  thm <- theme_swimlane(base_family = "Palatino")
  expect_equal(thm$text$family, "Palatino")
})

test_that("the theme supplies the lane colors", {
  p <- swim_test_plot() + geom_swimlane(id, weeks, arm) + theme_swimlane()
  expect_setequal(built_layer(p, 1)$fill, swim_colors[1:2])
})
