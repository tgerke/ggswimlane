#' Add text to the end of each lane
#'
#' A text alternative to [geom_swimlane_status()], annotating each lane a
#' fixed gap past its end. Subjects with `NA` in `label_var` are skipped.
#' Long labels on the longest lanes can run past the panel, so make room with
#' `theme_swimlane(extra_margin_r = )`.
#'
#' @param id_var Column with the subject identifier, mapped to the y-axis.
#' @param duration_var Numeric column with the position of the lane end: the
#'   lane's duration, or its `end` for lanes drawn from intervals.
#' @param label_var Column with the annotation text.
#' @param size Text size.
#' @param colour Text color.
#' @param gap Distance between the lane end and the text, in points.
#' @param ... Other arguments passed to the layer, such as `fontface`.
#' @inheritParams geom_swimlane
#'
#' @return A list containing a ggplot2 layer.
#' @export
#'
#' @examples
#' library(ggplot2)
#'
#' patient_disposition |>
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
  id_quo <- rlang::enquo(id_var)
  label_quo <- rlang::enquo(label_var)
  quos <- list(id_quo, rlang::enquo(duration_var), label_quo)

  list(
    swim_layer(
      constructor = rlang::current_call(),
      geom = GeomSwimlaneLabel, stat = "identity", position = "identity",
      mapping = ggplot2::aes(
        y = {{ id_var }}, x = {{ duration_var }}, label = {{ label_var }}
      ),
      data = swim_layer_data(
        quos, "geom_swimlane_label",
        transform = swim_compose(
          swim_discrete_id(id_quo), swim_drop_na(label_quo),
          swim_distinct(quos)
        ),
        data = data
      ),
      show.legend = FALSE, inherit.aes = FALSE,
      params = list(gap = gap, size = size, colour = colour, ...)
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
    if (nrow(data) == 0) {
      return(ggplot2::zeroGrob())
    }
    d <- coord$transform(data, panel_params)
    alpha <- d$alpha
    alpha[is.na(alpha)] <- 1
    grid::textGrob(
      d$label,
      x = grid::unit(d$x, "npc") + grid::unit(gap, "pt"),
      y = grid::unit(d$y, "npc"),
      hjust = 0, vjust = 0.5,
      gp = grid::gpar(
        col = ggplot2::alpha(d$colour, alpha),
        fontsize = d$size * ggplot2::.pt, fontface = d$fontface,
        fontfamily = d$family, lineheight = d$lineheight
      ),
      vp = grid::viewport(clip = "off")
    )
  },
  draw_key = ggplot2::draw_key_blank
)
