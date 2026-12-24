# geom_swimlane errors informatively on missing columns

    Code
      ggplot2::ggplot_build(p)
    Condition
      Error in `geom_swimlane()`:
      ! Problem while computing layer data.
      i Error occurred in the 1st layer.
      Caused by error:
      ! Column not_a_column not found in the data supplied to `geom_swimlane()`.

# geom_swimlane needs a duration or an interval, not both

    Code
      geom_swimlane(id, weeks, start = a, end = b)
    Condition
      Error in `geom_swimlane()`:
      ! Supply either `duration_var`, or both `start` and `end`.

---

    Code
      geom_swimlane(id, start = a)
    Condition
      Error in `geom_swimlane()`:
      ! Supply either `duration_var`, or both `start` and `end`.

---

    Code
      geom_swimlane(id)
    Condition
      Error in `geom_swimlane()`:
      ! Supply either `duration_var`, or both `start` and `end`.

# grouped data and an all-missing duration are handled quietly

    Code
      d <- built_layer(p, 1)
    Condition
      Warning:
      Removed 4 rows containing non-finite outside the scale range (`stat_swimlane()`).

# coord_flip is refused with a clear message

    Code
      with_null_device(ggplot2::ggplotGrob(p))
    Condition
      Error in `geom_swimlane()`:
      ! Problem while converting geom to grob.
      i Error occurred in the 1st layer.
      Caused by error in `draw_panel()`:
      ! Swimlane layers need a Cartesian coordinate system with time on the x-axis.
      i Remove `coord_flip()`.

