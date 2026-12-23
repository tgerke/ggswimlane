# the palette can be chosen by name

    Code
      scale_fill_swimlane(palette = "viridis")
    Condition
      Error in `scale_fill_swimlane()`:
      ! `palette` must be one of "swimlane" or "okabe_ito", not "viridis".

# unnamed values are used in order and must be enough

    Code
      ggplot2::ggplot_build(p + scale_shape_swimlane(values = c("star", "bar")))
    Condition
      Error in `scale_shape_swimlane()`:
      ! `values` has 2 symbols but 4 are needed; name the values or supply enough symbols.

# more statuses than symbols warns and recycles

    Code
      d <- built_layer(p, 2)
    Condition
      Warning:
      12 levels need a symbol but only 10 are left; symbols will be recycled.

# a level missing from a manual shape scale is dropped, not an error

    Code
      grob <- with_null_device(ggplot2::ggplotGrob(p))
    Condition
      Warning:
      Removed 2 rows containing missing values or values outside the scale range.

# scale_x_swimlane starts lanes at the axis with regular breaks

    Code
      scale_x_swimlane(every = -1)
    Condition
      Error in `scale_x_swimlane()`:
      ! `every` must be a single positive number.

---

    Code
      scale_x_swimlane(every = "12")
    Condition
      Error in `scale_x_swimlane()`:
      ! `every` must be a single positive number.

