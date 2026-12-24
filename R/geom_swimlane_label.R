#' Add text to the end of each lane
#'
#' A text alternative to [geom_swimlane_status()], annotating each lane a
#' fixed gap past its end. Subjects with `NA` in `label_var` are skipped, and
#' each subject gets one label, at the largest `duration_var` among their
#' rows. Long labels on the longest lanes can run past the panel, so make room
#' with `theme_swimlane(extra_margin_r = )`.
#'
#' @param id_var Column with the subject identifier, mapped to the y-axis.
#' @param duration_var Numeric or date column with the position of the lane
#'   end: the
#'   lane's duration, or its `end` for lanes drawn from intervals.
#' @param label_var Column with the annotation text.
#' @param size Text size.
#' @param colour Text color.
#' @param gap Distance between the lane end and the text, in points.
#' @param ... Other arguments passed to the layer, such as `fontface` or
#'   `alpha`.
#' @inheritParams geom_swimlane
#'
#' @return A list containing a ggplot2 layer.
#' @export
#'
#' @examples
#' library(ggplot2)
#'
#' # Subjects still on study have NA here, so give them a label of their own
#' patient_disposition |>
#'   dplyr::mutate(
#'     reason_off_study = dplyr::coalesce(reason_off_study, "On study")
#'   ) |>
#'   order_swimlane(subject, weeks_on_study, cohort) |>
#'   ggplot() +
#'   geom_swimlane(subject, weeks_on_study, cohort) +
#'   geom_swimlane_label(subject, weeks_on_study, reason_off_study) +
#'   scale_x_swimlane(every = 12) +
#'   labs(x = "Weeks on study") +
#'   theme_swimlane(extra_margin_r = 40)
geom_swimlane_label <- function(id_var, duration_var, label_var, size = 3,
                                colour = "#666666", gap = 5, ...,
                                data = NULL) {
  id_quo <- swim_as_column(rlang::enquo(id_var))
  duration_quo <- swim_as_column(rlang::enquo(duration_var))
  label_quo <- swim_as_column(rlang::enquo(label_var))
  quos <- list(id_quo, duration_quo, label_quo)
  dots <- swim_dots(..., colour = colour)

  list(
    swim_layer(
      constructor = rlang::current_call(),
      geom = GeomSwimlaneLabel, stat = "identity", position = "identity",
      mapping = ggplot2::aes(
        y = !!id_quo, x = !!duration_quo, label = !!label_quo
      ),
      data = swim_layer_data(
        quos, "geom_swimlane_label",
        transform = swim_compose(
          swim_discrete_id(id_quo), swim_drop_na(label_quo),
          swim_lane_end(id_quo, duration_quo)
        ),
        data = data
      ),
      show.legend = FALSE, inherit.aes = FALSE,
      params = c(
        list(gap = gap, size = size, colour = dots$colour), dots$params
      )
    )
  )
}

# geom_text() can only nudge in data units, and its hjust offset scales with
# each label's own width. This places every label the same distance, in
# points, from its lane end.
GeomSwimlaneLabel <- ggplot2::ggproto(
  "GeomSwimlaneLabel", ggplot2::Geom,
  required_aes = c("x", "y", "label"),
  default_aes = ggplot2::aes(
    colour = "#666666", size = 3, alpha = NA, fontface = 1,
    family = ggplot2::from_theme(family), lineheight = 1.1
  ),
  draw_panel = function(data, panel_params, coord, gap = 5) {
    swim_check_coord(coord)
    if (nrow(data) == 0) {
      return(ggplot2::zeroGrob())
    }
    # past the lane end is to the left when the axis is reversed
    reversed <- swim_x_reversed(data, coord, panel_params)
    d <- swim_in_panel(coord$transform(data, panel_params))
    if (nrow(d) == 0) {
      return(ggplot2::zeroGrob())
    }
    grid::textGrob(
      d$label,
      x = grid::unit(d$x, "npc") + grid::unit(if (reversed) -gap else gap, "pt"),
      y = grid::unit(d$y, "npc"),
      hjust = if (reversed) 1 else 0, vjust = 0.5,
      gp = grid::gpar(
        col = ggplot2::alpha(d$colour, d$alpha),
        fontsize = d$size * ggplot2::.pt, fontface = d$fontface,
        fontfamily = d$family, lineheight = d$lineheight
      ),
      vp = grid::viewport(clip = "off")
    )
  },
  draw_key = ggplot2::draw_key_blank
)
