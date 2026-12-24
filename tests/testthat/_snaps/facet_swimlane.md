# subjects with no group are dropped with a warning

    Code
      d <- built_layer(p, 2)
    Condition
      Warning:
      Dropped rows for 1 subject with no group in `facet_swimlane()`: "s9".

# the grouping has to be a column

    Code
      facet_swimlane(toupper(arm))
    Condition
      Error in `facet_swimlane()`:
      ! `group_var` must be a column name.
      i To group on a computed value, add it to the data as a column.

