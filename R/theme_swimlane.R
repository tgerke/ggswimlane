#' A ggplot theme for swimlane plots
#'
#' A quiet theme built for horizontal lanes: hairline vertical gridlines, no
#' lane gridlines, muted subject labels, left-aligned group headers, and a
#' legend placed where it cannot run off the figure. The theme also carries
#' the package's color palette as the plot's default, which is how lanes get
#' their colors without a fill scale being added.
#'
#' @details
#' Legends have no title unless you give them one: the swimlane layers leave
#' the titles empty, since cohort fills and event symbols usually explain
#' themselves. Add a title with [ggplot2::labs()], e.g.
#' `labs(fill = "Cohort", shape = "Events")`.
#'
#' @param base_size Base font size in pts, passed to
#'   [ggplot2::theme_minimal()].
#' @param base_family Base font family, passed to [ggplot2::theme_minimal()].
#'   The default `""` uses the graphics device's default font, which works on
#'   every system; pass an installed font's name to use a house font.
#' @param extra_margin_r Extra room to the right of the panel in pts, for
#'   annotations that extend past the last lane (e.g.
#'   [geom_swimlane_label()]). With the legend on the right, the room goes
#'   between the panel and the legend, or at the right edge of the plot when
#'   no legend is drawn.
#' @param ... Further arguments passed to [ggplot2::theme()], overriding the
#'   defaults set here.
#' @param legend Where to put the legend. `"right"`, the default, stacks the
#'   keys in a sidebar that holds at any figure width. `"top"` and `"bottom"`
#'   lay them out in rows aligned with the title, which suits wide figures.
#'   Use `"none"` to drop the legend.
#' @param gutter Space between the subject labels and the lanes, in pts,
#'   where [geom_swimlane_rug()] draws its flags. The default fits one column
#'   of flags; add about 10 for each further column.
#'
#' @return A ggplot2 theme object.
#' @export
#'
#' @examples
#' library(ggplot2)
#'
#' p <- patient_disposition |>
#'   order_swimlane(subject, weeks_on_study, cohort) |>
#'   ggplot() +
#'   geom_swimlane(subject, weeks_on_study, cohort) +
#'   scale_x_swimlane(every = 12) +
#'   labs(x = "Weeks on study")
#'
#' p + theme_swimlane()
#' p + theme_swimlane(legend = "top")
theme_swimlane <- function(base_size = 11, base_family = "",
                           extra_margin_r = 10, ...,
                           legend = c("right", "top", "bottom", "none"),
                           gutter = 16) {
  legend <- rlang::arg_match(legend)
  ink <- swim_ink
  muted <- "#666666"

  base <- ggplot2::theme_minimal(
    base_size = base_size, base_family = base_family
  ) +
    ggplot2::theme(
      text = ggplot2::element_text(colour = ink),
      plot.title.position = "plot",
      plot.caption.position = "plot",
      plot.title = ggplot2::element_text(
        face = "bold", size = ggplot2::rel(1.45),
        margin = ggplot2::margin(b = 4)
      ),
      plot.subtitle = ggplot2::element_text(
        colour = muted, size = ggplot2::rel(1), lineheight = 1.2,
        margin = ggplot2::margin(b = 12)
      ),
      plot.caption = ggplot2::element_text(
        colour = muted, size = ggplot2::rel(0.78), hjust = 0,
        margin = ggplot2::margin(t = 10)
      ),
      panel.grid.major.y = ggplot2::element_blank(),
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major.x = ggplot2::element_line(
        colour = "#e7e7e7", linewidth = 0.3
      ),
      panel.spacing.y = ggplot2::unit(10, "pt"),
      axis.ticks = ggplot2::element_blank(),
      axis.line.y = ggplot2::element_line(colour = "#c2c2c2", linewidth = 0.3),
      axis.title.y = ggplot2::element_blank(),
      axis.text.y = ggplot2::element_text(
        colour = muted, size = ggplot2::rel(0.8)
      ),
      # theme_minimal() sets this margin on the `.left` child, so overriding
      # `axis.text.y` alone would not move the labels
      axis.text.y.left = ggplot2::element_text(
        margin = ggplot2::margin(r = gutter)
      ),
      axis.text.x = ggplot2::element_text(
        colour = muted, size = ggplot2::rel(0.82),
        margin = ggplot2::margin(t = 5)
      ),
      axis.title.x = ggplot2::element_text(
        colour = muted, size = ggplot2::rel(0.86), hjust = 0,
        margin = ggplot2::margin(t = 7)
      ),
      strip.background = ggplot2::element_blank(),
      strip.clip = "off",
      strip.text = ggplot2::element_text(
        face = "bold", hjust = 0, size = ggplot2::rel(0.9), colour = ink,
        margin = ggplot2::margin(t = 2, b = 5)
      ),
      legend.background = ggplot2::element_blank(),
      legend.margin = ggplot2::margin(0, 0, 0, 0),
      legend.title = ggplot2::element_text(
        size = ggplot2::rel(0.74), face = "bold", colour = muted,
        margin = ggplot2::margin(b = 4)
      ),
      legend.text = ggplot2::element_text(
        size = ggplot2::rel(0.84), colour = ink,
        margin = ggplot2::margin(l = 4)
      ),
      legend.key.height = ggplot2::unit(13, "pt"),
      legend.key.width = ggplot2::unit(15, "pt"),
      legend.key.spacing.y = ggplot2::unit(1, "pt"),
      plot.margin = ggplot2::margin(14, 14 + extra_margin_r, 12, 14, "pt"),
      palette.fill.discrete = swim_pal(),
      palette.colour.discrete = swim_pal()
    )

  placement <- switch(legend,
    right = ggplot2::theme(
      legend.position = "right",
      legend.justification = "top",
      legend.spacing.y = ggplot2::unit(12, "pt"),
      # Beside a legend the extra room belongs between the panel and the
      # legend, but ggplot2 only adds this spacing when a legend is drawn.
      # The plot margin therefore carries the room as well, for plots with no
      # legend, and the negative box margin lets a legend sit over that part
      # of the margin so the room is not counted twice.
      legend.box.spacing = ggplot2::unit(8 + extra_margin_r, "pt"),
      legend.box.margin = ggplot2::margin(r = -extra_margin_r, unit = "pt")
    ),
    none = ggplot2::theme(legend.position = "none"),
    ggplot2::theme(
      legend.position = legend,
      legend.justification = "left",
      legend.location = "plot",
      legend.direction = "horizontal",
      legend.box = "vertical",
      legend.box.just = "left",
      legend.spacing.y = ggplot2::unit(2, "pt"),
      legend.box.spacing = ggplot2::unit(8, "pt"),
      legend.key.spacing.x = ggplot2::unit(10, "pt"),
      legend.title.position = "left",
      # top margin lines the title up with the first row of keys
      legend.title = ggplot2::element_text(
        vjust = 1, margin = ggplot2::margin(t = 2.5, r = 8)
      )
    )
  )

  base + placement + ggplot2::theme(...)
}
