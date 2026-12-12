# 95_fig4_grid_v152.R (script 94 with the SDI unit written as stems ha-1, 12 Dec 2026) (4x4 grid; data steps as script 93)  Fig. 4 of manuscript v151: PRIMARY benchmark (Eqs. 2, 5, 7 refitted without each plot's installation fold, folds of script 28a) extended to stand volume and aboveground biomass.
# Volume = VBAR_FF x basal area x basal-area-weighted height, VBAR_FF = 0.40 (the implied VBAR of the projections; script 12, simx). Biomass = Chave et al. (2014) pantropical Model 4 at the quadratic mean tree,
# AGB (kg) = 0.0673 (rho D^2 H)^0.976, D cm, H m, rho 0.55 g cm-3 (koa; sensitivity 0.49 to 0.61); Mg ha-1 = N x AGB / 1000 with H the basal-area-weighted height. Observed height is measured where recorded, else E2.
# Observed vs projected at each plot's longest horizon, 1:1 line, 25% region, fitted line with 95% plot-cluster bootstrap band (2,000 resamples). Plot identifiers are used in memory only and never written.
suppressMessages({library(data.table); library(ggplot2); library(patchwork)}); source("scripts/28_common.R"); RNGkind("L'Ecuyer-CMRG"); set.seed(20261202)
RHO <- as.numeric(Sys.getenv("KOA_RHO", "0.55")); VBAR_FF <- 0.40; CH_A <- 0.0673; CH_B <- 0.976
FKr <- readRDS(Sys.getenv("KOA_CHECK28A", "out/check28a.rds"))$FK; fo <- setNames(P$fold, P$pid)
chave <- function(n, q, h) n * CH_A * (RHO * q^2 * h)^CH_B / 1000
rows <- rbindlist(lapply(PI, function(x) { q <- FKr[[as.character(fo[[x$p]])]]; sm <- s1p(q$bs, log(x$byi), x$pl); H <- max(x$obs$h)
  z <- simx(x$L$DBH, x$L$HT, x$L$EXPF_c, x$byi, x$pl, H, sm, q$bg, q$bm); m0 <- x$L$Measure[1]
  rbindlist(lapply(seq_len(nrow(x$obs)), function(i) { h <- x$obs$h[i]; o <- x$obs[i]
    ob <- merge(tr[pid == x$p & Measure == m0 + h & uid %in% x$L$uid & Status == "live", .(uid, DBH_c, HT)], x$L[, .(uid, EXPF_c)], by = "uid")
    meas <- !is.na(ob$HT) & ob$HT >= 1.37; ht <- ifelse(meas, ob$HT, koa_height(ob$DBH_c, cf)); ba_i <- 0.00007854 * ob$DBH_c^2 * ob$EXPF_c; o_ht <- sum(ht * ba_i) / sum(ba_i); N_o <- sum(ob$EXPF_c)
    data.table(pid = x$p, planted = x$pl, h = h, N0 = x$N0, o_surv = o$o_surv, p_surv = z[h + 1, "TPH"] / x$N0, o_qmd = o$o_qmd, p_qmd = z[h + 1, "QMD"], o_ba = o$o_ba, p_ba = z[h + 1, "BA"], o_ht = o_ht, p_ht = z[h + 1, "HT"],
      o_vol = VBAR_FF * o$o_ba * o_ht, p_vol = z[h + 1, "VOL"], o_agb = chave(N_o, o$o_qmd, o_ht), p_agb = chave(z[h + 1, "TPH"], z[h + 1, "QMD"], z[h + 1, "HT"]),
      o_agb_tree = sum(ob$EXPF_c * CH_A * (RHO * ob$DBH_c^2 * ht)^CH_B) / 1000, share_meas = sum(meas * ba_i) / sum(ba_i)) })) }))
stopifnot(nrow(rows) == 182, abs(sqrt(mean((rows$o_ba - rows$p_ba)^2)) - 7.13) < 0.02)
sdi <- function(n, q) n * (q / 25)^1.605; rows[, `:=`(o_sdi = sdi(N0 * o_surv, o_qmd), p_sdi = sdi(N0 * p_surv, p_qmd))]
cat("heights measured (basal-area share), median:", round(median(rows$share_meas), 3), " mean:", round(mean(rows$share_meas), 3), "\n")
cat("stand-level Chave vs tree-level Chave on observed lists: median ratio", round(median(rows$o_agb / rows$o_agb_tree), 4), " range", paste(round(range(rows$o_agb / rows$o_agb_tree), 4), collapse = " to "), "\n")
last <- rows[, .SD[which.max(h)], by = pid]; stopifnot(nrow(last) == 53); last[, origin := factor(ifelse(planted == 1, "Planted", "Natural"), levels = c("Natural", "Planted"))]
OR <- c(Natural = "#0072B2", Planted = "#D55E00"); B <- 2000
boot_fit <- function(x, y) { n <- length(x); bt <- t(replicate(B, { i <- sample.int(n, n, TRUE); if (length(unique(x[i])) < 3) c(NA, NA) else coef(lm(y[i] ~ x[i])) })); bt[complete.cases(bt), , drop = FALSE] }
VARS <- c("surv", "sdi", "ba", "ht", "vol", "agb"); ST <- list(); BD <- list()
for (v in VARS) for (o in levels(last$origin)) { d <- last[origin == o]; x <- d[[paste0("p_", v)]]; y <- d[[paste0("o_", v)]]; bt <- boot_fit(x, y); cf2 <- coef(lm(y ~ x)); mx <- if (v == "surv") 1.05 else max(c(last[[paste0("p_", v)]], last[[paste0("o_", v)]])) * 1.05
  g <- seq(0, mx, length.out = 60); ci <- t(sapply(g, function(z) quantile(bt[, 1] + bt[, 2] * z, c(0.025, 0.975)))); sl <- quantile(bt[, 2], c(0.025, 0.975))
  ST[[length(ST) + 1]] <- data.table(var = v, origin = o, n = nrow(d), slope = cf2[2], lo = sl[1], hi = sl[2], rmse = sqrt(mean((y - x)^2)), bias_pct = 100 * mean(x - y) / mean(y), rmse_pct = 100 * sqrt(mean((y - x)^2)) / mean(y), obs_mean = mean(y), proj_mean = mean(x))
  BD[[length(BD) + 1]] <- data.table(var = v, origin = o, x = g, lo = ci[, 1], hi = ci[, 2], fit = cf2[1] + cf2[2] * g) }
ST <- rbindlist(ST); BD <- rbindlist(BD); BD[var == "surv", `:=`(lo = NA_real_, hi = NA_real_, fit = NA_real_)]
rows[, origin := factor(ifelse(planted == 1, "Planted", "Natural"), levels = c("Natural", "Planted"))]
TT <- list(sdi = bquote(bold("SDI (stems ha"^-1 * ")")), ht = bquote(bold("Height (m)")), vol = bquote(bold("Volume (m"^3 ~ "ha"^-1 * ")")), agb = bquote(bold("Biomass (Mg ha"^-1 * ")")))
th <- theme_classic(base_size = 9) + theme(aspect.ratio = 1, axis.text = element_text(colour = "black", size = 8.5), axis.title = element_text(face = "bold", size = 8.5), plot.title = element_text(face = "bold", size = 9, hjust = 0), legend.position = "bottom", legend.title = element_text(face = "bold", size = 9), legend.text = element_text(size = 9), plot.margin = margin(2, 4, 2, 2))
op <- function(v, o, bottom, first, tg) { d <- last[origin == o]; mx <- max(c(last[[paste0("p_", v)]], last[[paste0("o_", v)]])) * 1.05; bd <- BD[var == v & origin == o]; s <- ST[var == v & origin == o]; pts <- d[, .(x = get(paste0("p_", v)), y = get(paste0("o_", v)), h)]
  lab <- gsub("-", "−", sprintf("Slope %.2f\n(%.2f to %.2f)", s$slope, s$lo, s$hi), fixed = TRUE)
  ggplot() + annotate("ribbon", x = c(0, mx), ymin = c(0, 0.75 * mx), ymax = c(0, 1.25 * mx), fill = "#56B4E9", alpha = 0.18) + geom_ribbon(data = bd, aes(x, ymin = lo, ymax = hi), fill = OR[[o]], alpha = 0.25) +
    geom_abline(slope = 1, intercept = 0, linewidth = 0.35, colour = "#1B2A49") + geom_line(data = bd, aes(x, fit), colour = OR[[o]], linewidth = 0.5, linetype = "22") +
    geom_point(data = pts, aes(x, y, size = h), shape = 21, fill = OR[[o]], colour = "white", stroke = 0.25) + annotate("text", x = 0.03 * mx, y = 0.97 * mx, label = lab, hjust = 0, vjust = 1, size = 2.4, lineheight = 0.9, colour = OR[[o]], fontface = "bold") +
    scale_size_continuous(range = c(1, 2.8), limits = range(last$h), name = "Horizon (yr)") + scale_x_continuous(n.breaks = 3) + scale_y_continuous(n.breaks = 3) + coord_cartesian(xlim = c(0, mx), ylim = c(0, mx), expand = FALSE) +
    labs(x = if (bottom) "Projected" else NULL, y = "Observed", title = if (first == 1) TT[[v]] else NULL, tag = tg) + th + guides(size = guide_legend(override.aes = list(fill = "grey55", colour = "white"))) }
EB <- list(); CL <- list()
ep <- function(v, o, bottom, first, tg) { d <- copy(rows[origin == o]); d[, e := 100 * (get(paste0("p_", v)) - get(paste0("o_", v))) / get(paste0("o_", v))]; ids <- unique(d$pid); sp <- split(d, d$pid); g <- seq(min(d$h), max(d$h), length.out = 40)
  bt <- t(replicate(B, { dd <- rbindlist(sp[sample(length(ids), length(ids), TRUE)]); if (length(unique(dd$h)) < 3) rep(NA_real_, 2) else coef(lm(e ~ h, dd)) })); bt <- bt[complete.cases(bt), , drop = FALSE]
  ci <- t(sapply(g, function(z) quantile(bt[, 1] + bt[, 2] * z, c(0.025, 0.975)))); cf2 <- coef(lm(e ~ h, d)); bd <- data.table(h = g, lo = ci[, 1], hi = ci[, 2], fit = cf2[1] + cf2[2] * g); YL <- c(-100, 150)
  EB[[length(EB) + 1]] <<- data.table(var = v, origin = o, n_plot_horizons = nrow(d), mean_error_pct = mean(d$e), slope_pct_per_yr = cf2[2], lo = quantile(bt[, 2], .025), hi = quantile(bt[, 2], .975), clipped = sum(d$e < YL[1] | d$e > YL[2]))
  ggplot() + annotate("rect", xmin = -Inf, xmax = Inf, ymin = -25, ymax = 25, fill = "#56B4E9", alpha = 0.18) + geom_hline(yintercept = 0, linewidth = 0.35, colour = "#1B2A49") + geom_ribbon(data = bd, aes(h, ymin = lo, ymax = hi), fill = OR[[o]], alpha = 0.25) + geom_line(data = bd, aes(h, fit), colour = OR[[o]], linewidth = 0.5, linetype = "22") +
    geom_point(data = d, aes(h, e), shape = 21, fill = OR[[o]], colour = "white", stroke = 0.2, size = 1.5, alpha = 0.8) + scale_x_sqrt(breaks = c(1, 5, 10, 30, 50)) + scale_y_continuous(n.breaks = 5) + coord_cartesian(ylim = YL) +
    labs(x = if (bottom) "Horizon (yr)" else NULL, y = "Projection error (%)", title = if (first == 1) bquote(bold("Error")) else NULL, tag = tg) + th }
VV <- c("sdi", "ht", "vol", "agb"); P <- list()
for (i in seq_along(VV)) { v <- VV[i]; bt_ <- i == length(VV); tg <- function(j) paste0("(", letters[(i - 1) * 4 + j], ")"); P <- c(P, list(op(v, "Natural", bt_, i, tg(1)), ep(v, "Natural", bt_, i, tg(2)), op(v, "Planted", bt_, i, tg(3)), ep(v, "Planted", bt_, i, tg(4)))) }
hdr <- function(txt, col) ggplot() + annotate("text", x = 0, y = 0, label = txt, fontface = "bold", colour = col, size = 3.6) + theme_void()
n_nat <- sum(last$origin == "Natural"); n_pl <- sum(last$origin == "Planted")
L <- c(list(hdr(sprintf("Natural (%d plots)", n_nat), OR[["Natural"]]), hdr(sprintf("Planted (%d plots)", n_pl), OR[["Planted"]])), P)
fig <- wrap_plots(L, design = "AABB\nCDEF\nGHIJ\nKLMN\nOPQR", heights = c(0.12, 1, 1, 1, 1), guides = "collect") & theme(legend.position = "bottom", plot.tag = element_text(face = "bold", size = 9), plot.tag.position = "topleft")
od <- Sys.getenv("KOA_OUT", "ms_v151"); dir.create(od, showWarnings = FALSE); ggsave(file.path(od, "Fig4_grid_v152.png"), fig, width = 175, height = 200, units = "mm", dpi = 300); ggsave(file.path(od, "Fig4_grid_v152.pdf"), fig, width = 175, height = 200, units = "mm", device = cairo_pdf)
fwrite(ST, file.path(od, "Fig4_vol_agb_summary.csv")); fwrite(rbindlist(EB), file.path(od, "Fig4_error_by_horizon_summary.csv")); print(rbindlist(EB)[, lapply(.SD, function(z) if (is.numeric(z)) round(z, 2) else z)]); cat("Fig4 grid done rho", RHO, "\n")
