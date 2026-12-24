polygon_area <- function(m) {
  nxt <- c(2:nrow(m), 1)
  abs(sum(m[, 1] * m[nxt, 2] - m[nxt, 1] * m[, 2])) / 2
}

test_that("the weighted symbols all have the area of a unit circle", {
  weighted <- c(
    "circle", "square", "triangle", "diamond", "triangle_down", "cross",
    "plus", "star"
  )
  areas <- vapply(swim_glyphs[weighted], polygon_area, numeric(1))
  expect_equal(unname(areas), rep(pi, length(weighted)), tolerance = 0.01)
})

test_that("symbols are centred on the lane", {
  centred <- setdiff(names(swim_glyphs), "arrow")
  mid_y <- vapply(
    swim_glyphs[centred], function(m) mean(range(m[, 2])), numeric(1)
  )
  expect_equal(unname(mid_y), rep(0, length(centred)), tolerance = 1e-8)
})

test_that("swim_as_glyph translates plotting characters and keeps names", {
  expect_equal(swim_as_glyph(c(16, 17, 0)), c("circle", "triangle", "square_open"))
  expect_equal(swim_as_glyph(c(a = "21", b = "star")), c(a = "circle", b = "star"))
  expect_snapshot(error = TRUE, swim_as_glyph(c("circle", "blob", "squiggle")))
})

test_that("a symbol grob draws a halo, the symbol and an open centre", {
  draw <- function(shape, halo) {
    grob <- swim_glyph_grob(
      grid::unit(0.5, "npc"), grid::unit(0.5, "npc"),
      shape = shape, size = 2.8, colour = "black", halo = halo
    )
    with_null_device(grid::makeContent(grob)$children[[1]])
  }
  expect_length(draw("circle", "white")$id.lengths, 2)
  expect_length(draw("circle", NA)$id.lengths, 1)
  expect_length(draw("circle_open", "white")$id.lengths, 3)
})

test_that("symbols shrink to fit a narrow lane", {
  width <- function(band) {
    grob <- swim_glyph_grob(
      grid::unit(0.5, "npc"), grid::unit(0.5, "npc"),
      shape = "square", size = 2.8, colour = "black", halo = NA,
      band = grid::unit(band, "pt")
    )
    with_null_device({
      x <- grid::makeContent(grob)$children[[1]]$x
      diff(range(as.numeric(grid::convertX(x, "pt"))))
    })
  }
  expect_lt(width(4), width(40))
})

test_that("a layer with no rows draws no legend keys", {
  key <- draw_key_swim_glyph(data.frame(shape = "circle"), params = NULL, size = 5)
  expect_s3_class(key, "zeroGrob")
})

test_that("a legend key reserves room for a wide symbol", {
  key <- function(shape, size) {
    draw_key_swim_glyph(
      data.frame(shape = shape, size = size, colour = "black", alpha = NA),
      params = list(anchor = "center"), size = 5
    )
  }
  expect_gt(attr(key("arrow", 5), "width"), attr(key("circle", 5), "width"))
  expect_gt(attr(key("arrow", 5), "width"), attr(key("arrow", 2.8), "width"))
  expect_s3_class(key(NA, 2.8), "zeroGrob")
})
