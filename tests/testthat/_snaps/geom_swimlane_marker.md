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

