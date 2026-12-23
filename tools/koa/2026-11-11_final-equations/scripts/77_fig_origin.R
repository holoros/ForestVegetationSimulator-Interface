suppressMessages({library(data.table); library(ggplot2); library(patchwork)})
d <- fread("out/origin/origin_agb_76.csv")[year >= 1 & year <= 60]
d[, `:=`(origin = factor(origin, c("Natural", "Planted"), c("Natural origin", "Planted")), byif = factor(byi))]
cols <- c("170" = "#c5a55a", "317" = "#3f8f5a", "400" = "#1a3d28", "116" = "#c5a55a", "159" = "#3f8f5a", "308" = "#1a3d28")
ex <- data.table(origin = factor(c("Natural origin", "Planted"), levels = levels(d$origin)), x0 = c(33, 10))
th <- theme_minimal(base_size = 13) + theme(panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = "grey88", linewidth = .3), strip.text = element_text(face = "bold", size = 13, hjust = 0), plot.title = element_text(face = "bold", size = 16, colour = "#1a3d28"), plot.subtitle = element_text(size = 11, colour = "grey30"), legend.position = "bottom", axis.title = element_text(size = 12), plot.caption = element_text(size = 9, colour = "grey35", hjust = 0), plot.caption.position = "plot")
mk <- function(v, ylab, ylim, tag) { lo <- paste0(v, "_lo"); hi <- paste0(v, "_hi")
  ggplot(d, aes(year, .data[[v]], colour = byif, fill = byif)) +
    geom_rect(data = ex, aes(xmin = x0, xmax = 60, ymin = -Inf, ymax = Inf), inherit.aes = FALSE, fill = "grey50", alpha = .12) +
    annotate("rect", xmin = -Inf, xmax = Inf, ymin = 0.7, ymax = 8.2, fill = NA, colour = "#b5651d", linetype = "22", linewidth = .5) +
    geom_ribbon(aes(ymin = .data[[lo]], ymax = .data[[hi]]), alpha = .15, colour = NA) + geom_line(linewidth = 1) +
    facet_wrap(~origin) + scale_colour_manual(values = cols, name = expression("Biomass Yield Index (Mg ha"^-1 * ")"), breaks = c("170","317","400","116","159","308"), labels = c("170","317","400","116","159","308"), guide = "none") + scale_fill_manual(values = cols, guide = "none") +
    coord_cartesian(ylim = ylim, xlim = c(1, 60)) + labs(x = if (tag == "b") "Years from starting state" else NULL, y = ylab, tag = NULL) + th }
pm <- mk("mai", expression("MAI (Mg ha"^-1 * " yr"^-1 * ")"), c(0, 20), "a"); pp <- mk("pai", expression("PAI (Mg ha"^-1 * " yr"^-1 * ")"), c(-2, 22), "b")
# manual legend as a small plot
lg <- data.table(o = rep(c("Natural origin", "Planted"), each = 3), byi = c(170, 317, 400, 116, 159, 308), x = rep(1:3, 2), y = rep(c(2, 1), each = 3))
pl <- ggplot(lg, aes(x, y, colour = factor(byi))) + geom_segment(aes(x = x, xend = x + .6, yend = y), linewidth = 1.6) + geom_text(aes(x = x + .7, label = byi), hjust = 0, size = 4.2, colour = "grey15") + geom_text(data = data.table(x = 0.9, y = c(2, 1), l = c("Natural origin, BYI", "Planted, BYI")), aes(x, y, label = l), inherit.aes = FALSE, hjust = 1, size = 4.2, fontface = "bold", colour = "#1a3d28") + scale_colour_manual(values = cols, guide = "none") + coord_cartesian(xlim = c(-1.6, 4.2), ylim = c(0.4, 2.6)) + theme_void()
fig <- (pm / pp / pl) + plot_layout(heights = c(1, 1, .22)) + plot_annotation(title = "Projected koa biomass increment by origin and site",
  subtitle = "Low, median, and high Biomass Yield Index (BYI) of each origin's plots. Lines are point projections; ribbons are 90% Monte Carlo intervals.",
  caption = paste("MAI is aboveground biomass gained since the starting state divided by years; PAI is the annual change. Biomass is the Chave et al. (2014)",
  "equation at the quadratic mean tree, wood density 0.55 g/cm3. Planted starts at 494 stems/ha; natural origin starts from a measured plot list",
  "(2,108 stems/ha) with ingrowth. Each line has 150 Monte Carlo draws. Grey shading is extrapolation beyond the longest benchmarked horizon",
  "(10 years planted, 33 years natural origin). The dashed box is published koa wood increment (0.7 to 8.2 Mg/ha/yr; wood only, so not like for like).",
  "Projections are model output, not yield guarantees. Draft, not for carbon accounting.", sep = "\n"),
  theme = theme(plot.title = element_text(face = "bold", size = 16, colour = "#1a3d28", hjust = 0), plot.subtitle = element_text(size = 10.5, colour = "grey30", hjust = 0), plot.caption = element_text(size = 8.5, colour = "grey35", hjust = 0), plot.caption.position = "plot", plot.title.position = "plot"))
ggsave("out/origin/origin_mai_pai_77.png", fig, width = 9, height = 8.4, dpi = 300, bg = "white"); ggsave("out/origin/origin_mai_pai_77.pdf", fig, width = 9, height = 8.4, bg = "white"); cat("77 done\n")
