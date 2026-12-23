# a named colour colors each event in the one legend

    Code
      geom_swimlane_marker(id, week, colour = c(Response = "blue"))
    Condition
      Error in `geom_swimlane_marker()`:
      ! A named `colour` colors the values of `marker_var`, so it needs `marker_var` and cannot be combined with `colour_var`.

# marker_var and marker_label are mutually exclusive

    Code
      geom_swimlane_marker(id, response, marker_var = arm, marker_label = "PR")
    Condition
      Error in `geom_swimlane_marker()`:
      ! Supply only one of `marker_var` or `marker_label`.

# an unknown symbol is rejected by name

    Code
      geom_swimlane_marker(id, response, shape = "blob")
    Condition
      Error in `geom_swimlane_marker()`:
      ! Unknown symbol in `shape`: "blob".
      i Use one of "circle", "square", "triangle", "diamond", "triangle_down", "cross", "plus", "star", "bar", "arrow", "dot", "circle_open", "square_open", "diamond_open", "triangle_open", and "triangle_down_open".

