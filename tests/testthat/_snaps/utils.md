# check_swimlane_cols errors informatively on missing columns

    Code
      check_swimlane_cols(df, c("a", "b", "c"), "geom_swimlane")
    Condition
      Error:
      ! Columns b and c not found in the data supplied to `geom_swimlane()`.

# swim_layer_data validates now for a data frame, later otherwise

    Code
      swim_layer_data(list(rlang::quo(b)), "geom_swimlane", data = df)
    Condition
      Error:
      ! Column b not found in the data supplied to `geom_swimlane()`.

