# 89_fig6_bakuzis_v146.R  Fig. 6 of manuscript v146: the modified Bakuzis matrix of script 70 redrawn. Trajectories, density series and the Monte Carlo band are
# built by the unchanged lines of script 70 (koa 1.15.1 release, list of record, 200 annual steps). Changes are in drawing only: origin is a facet in place
# of a line type, BYI level is an ordered colour ramp, years past the benchmark record (33 natural, 10 planted) are shaded as extrapolation, and type is
# sized for a 180 mm page width. Headless, colour, 180 x 195 mm, 600 dpi. No identifier printed.
suppressMessages({library(data.table); library(ggplot2); library(patchwork)}); setwd("~/jobs/koa_1150_20261121"); dir.create("ms_v146", showWarnings = FALSE)
L70 <- readLines("scripts/70_fig5_bakuzis.R"); eval(parse(text = L70[grep("^L51 <- ", L70):(grep("^pal <- ", L70) - 1)]))
lv <- c("5th", "10th", "50th", "90th", "95th"); pal <- setNames(c("#440154", "#3B528B", "#21908C", "#5DC863", "#E3B505"), lv)
dpal <- c("1" = "#FDB863", "2" = "#E08214", "3" = "#B35806", "4" = "#7F3B08")
th <- theme_bw(base_size = 9) + theme(panel.grid.minor = element_blank(), panel.grid.major = element_line(linewidth = 0.25, colour = "grey90"), axis.title = element_text(face = "bold"), axis.text = element_text(colour = "black"),
  strip.text = element_text(face = "bold", size = 9), strip.background = element_rect(fill = "#EEF3E8", colour = "grey30", linewidth = 0.3), plot.tag = element_text(face = "bold", size = 11),
  legend.title = element_text(face = "bold"), legend.key.width = unit(9, "mm"), legend.key.height = unit(3.5, "mm"), plot.margin = margin(4, 5, 2, 3))
cl <- scale_colour_manual(values = pal, name = "BYI percentile of the origin's plots")
EX <- data.table(origin = factor(c("Natural", "Planted"), c("Natural", "Planted")), x0 = c(33, 10))
ex <- function(xmax) list(geom_rect(data = EX, aes(xmin = x0, xmax = xmax, ymin = -Inf, ymax = Inf), inherit.aes = FALSE, fill = "grey95"), geom_vline(data = EX, aes(xintercept = x0), colour = "grey45", linewidth = 0.3, linetype = "22"))
ln <- geom_line(linewidth = 0.55); fw <- facet_wrap(~origin, nrow = 1)
pa <- ggplot(S, aes(year, HT, colour = level)) + ex(200) + ln + fw + cl + scale_x_continuous(expand = c(0, 0), breaks = c(0, 50, 100, 150)) + labs(x = "Years from start", y = "Height (m)", tag = "(a)") + th
Bm <- copy(B); pb <- ggplot(S, aes(year, BA, colour = level)) + ex(200) + geom_ribbon(data = Bm, aes(year, ymin = p05, ymax = p95), inherit.aes = FALSE, fill = pal[["50th"]], alpha = 0.22) + ln + fw + cl +
  scale_x_continuous(expand = c(0, 0), breaks = c(0, 50, 100, 150)) + labs(x = "Years from start", y = expression(bold(Basal~area~(m^2~ha^{-1}))), tag = "(b)") + th
exl <- function(xmax) list(geom_rect(data = EX, aes(xmin = x0, xmax = xmax, ymin = 0, ymax = Inf), inherit.aes = FALSE, fill = "grey95"), geom_vline(data = EX, aes(xintercept = x0), colour = "grey45", linewidth = 0.3, linetype = "22"))
pc <- ggplot(S, aes(year, TPH, colour = level)) + exl(200) + ln + fw + cl + scale_y_log10() + scale_x_continuous(expand = c(0, 0), breaks = c(0, 50, 100, 150)) + labs(x = "Years from start", y = expression(bold(Stems~(ha^{-1}))), tag = "(c)") + th
ref <- data.table(x = c(10, 100)); ref[, y := 2000 * (x / 10)^-1.605]
pd <- ggplot(S, aes(QMD, TPH, colour = level)) + geom_line(data = ref, aes(x, y), inherit.aes = FALSE, colour = "grey25", linewidth = 0.45, linetype = "dotted") + ln + fw + cl + scale_x_log10() + scale_y_log10() +
  labs(x = "QMD (cm)", y = expression(bold(Stems~(ha^{-1}))), tag = "(d)") + th
pe <- ggplot(S, aes(HT, VOL, colour = level)) + ln + fw + cl + labs(x = "Height (m)", y = expression(bold(Volume~(m^3~ha^{-1}))), tag = "(e)") + th
pf <- ggplot(D, aes(year, QMD, colour = dens)) + ex(100) + ln + fw + scale_x_continuous(expand = c(0, 0), breaks = c(0, 25, 50, 75)) +
  scale_colour_manual(values = dpal, labels = c("500 / 300", "1,000 / 600", "2,000 / 1,200", "4,000 / 2,400"), name = expression(bold(Starting~stems~ha^{-1}*","~natural~"/"~planted))) +
  labs(x = "Years from start", y = "QMD (cm)", tag = "(f)") + th + theme(legend.position = "bottom", legend.title.position = "top", legend.key.width = unit(7, "mm"), legend.margin = margin(0, 0, 0, 0)) + guides(colour = guide_legend(nrow = 2, override.aes = list(linewidth = 1.1)))
g5 <- function(p) p + guides(colour = "none")
top <- (pa | g5(pb)) / (g5(pc) | g5(pd)) + plot_layout(guides = "collect") & theme(legend.position = "bottom", legend.title.position = "top") & guides(colour = guide_legend(nrow = 1, override.aes = list(linewidth = 1.1)))
bot <- (g5(pe) + theme(plot.margin = margin(4, 5, 62, 3)) | pf)
fig <- wrap_elements(full = top) / wrap_elements(full = bot) + plot_layout(heights = c(2.1, 1.5))
ggsave("ms_v146/Fig6_bakuzis.png", fig, width = 180, height = 200, units = "mm", dpi = 600); ggsave("ms_v146/Fig6_bakuzis.tif", fig, width = 180, height = 200, units = "mm", dpi = 600, compression = "lzw")
ggsave("ms_v146/Fig6_bakuzis_thumb.png", fig, width = 180, height = 200, units = "mm", dpi = 170)
fwrite(S, "ms_v146/fig6_trajectories.csv"); fwrite(D, "ms_v146/fig6_density_series.csv")
cat("levels", levels(S$level), "; density labels natural", sort(unique(D[planted == 0, n0])), "planted", sort(unique(D[planted == 1, n0])), "\n")
print(S[year %in% c(40, 100, 200) & lev == "p50", .(origin, year, HT = round(HT, 1), BA = round(BA, 1), TPH = round(TPH), QMD = round(QMD, 1))]); cat("89 done\n")
