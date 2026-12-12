# 93_fig4_vol_agb_v151.R  Fig. 4 of manuscript v151: PRIMARY benchmark (Eqs. 2, 5, 7 refitted without each plot's installation fold, folds of script 28a) extended to stand volume and aboveground biomass.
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
LB <- list(ht = function(p) bquote(bold(.(p) ~ "height (m)")), surv = function(p) paste(p, "survival"), sdi = function(p) bquote(bold(.(p) ~ "SDI (trees ha"^-1 * ")")), vol = function(p) bquote(bold(.(p) ~ "volume (m"^3 ~ "ha"^-1 * ")")), agb = function(p) bquote(bold(.(p) ~ "biomass (Mg ha"^-1 * ")")))
panel <- function(v) { mx <- if (v == "surv") 1.05 else max(c(last[[paste0("p_", v)]], last[[paste0("o_", v)]])) * 1.05; bd <- BD[var == v]; pts <- last[, .(x = get(paste0("p_", v)), y = get(paste0("o_", v)), h, origin)]; s <- ST[var == v]
  lab <- function(o) { r <- s[origin == o]; txt <- if (v == "surv") sprintf("%s: bias %+.0f%%, RMSE %.0f%%", o, r$bias_pct, r$rmse_pct) else sprintf("%s %.2f (%.2f to %.2f)", o, r$slope, r$lo, r$hi); gsub("-", "−", txt, fixed = TRUE) }
  ggplot() + annotate("ribbon", x = c(0, mx), ymin = c(0, 0.75 * mx), ymax = c(0, 1.25 * mx), fill = "#56B4E9", alpha = 0.18) + geom_ribbon(data = bd, aes(x, ymin = lo, ymax = hi, fill = origin), alpha = 0.22) +
    geom_abline(slope = 1, intercept = 0, linewidth = 0.4, colour = "#1B2A49") + geom_line(data = bd, aes(x, fit, colour = origin), linewidth = 0.6, linetype = "22") +
    geom_point(data = pts, aes(x, y, fill = origin, size = h), shape = 21, stroke = 0.25, colour = "white") +
    scale_fill_manual(values = OR, name = "Origin", labels = sprintf("%s (n = %d)", names(OR), as.integer(table(last$origin)))) + scale_colour_manual(values = OR, guide = "none") + scale_size_continuous(range = c(1.3, 3.4), name = "Horizon (yr)", limits = range(last$h)) +
    coord_cartesian(xlim = c(0, mx), ylim = c(0, mx), expand = FALSE) + labs(x = LB[[v]]("Projected"), y = LB[[v]]("Observed"), title = paste0("<span style='color:#000000'>Slope (95% CI)</span><br><span style='color:#0072B2'>", lab("Natural"), "</span><br><span style='color:#D55E00'>", lab("Planted"), "</span>")) +
    theme_classic(base_size = 11) + theme(aspect.ratio = 1, plot.title = ggtext::element_markdown(size = 8.5, face = "bold", lineheight = 1.15, hjust = 0), axis.text = element_text(colour = "black", size = 9), axis.title = element_text(face = "bold", size = 9), legend.position = "bottom", legend.title = element_text(face = "bold", size = 9), legend.text = element_text(size = 9)) }
fig <- (panel("sdi") + panel("ht")) / (panel("vol") + panel("agb")) + plot_layout(guides = "collect") + plot_annotation(tag_levels = "a", tag_prefix = "(", tag_suffix = ")") & theme(legend.position = "bottom", legend.box = "vertical", legend.key.size = unit(0.35, "cm"), legend.spacing.y = unit(0.05, "cm"), plot.tag = element_text(face = "bold", size = 11))
od <- Sys.getenv("KOA_OUT", "ms_v151"); dir.create(od, showWarnings = FALSE); ggsave(file.path(od, "Fig4_benchmark_vol_agb.png"), fig, width = 150, height = 175, units = "mm", dpi = 300); ggsave(file.path(od, "Fig4_benchmark_vol_agb.pdf"), fig, width = 150, height = 175, units = "mm", device = cairo_pdf)
fwrite(ST, file.path(od, "Fig4_vol_agb_summary.csv")); print(ST[, lapply(.SD, function(z) if (is.numeric(z)) round(z, 3) else z)]); cat("Fig4 vol agb done rho", RHO, "\n")
