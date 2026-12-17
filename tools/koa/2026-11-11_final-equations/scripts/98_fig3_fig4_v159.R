# 96_fig3_v152.R  Script 85a with the SDI unit written as stems ha-1 (12 Dec 2026); writes Fig. 3 and the supplement response figure to ms_v159.
# 64b_fig3_figS4_v140.R  Script 62b with crown base E3e (script 63) in Fig. 3c and Fig. S4c. Fig. 3c now shows the recorded crown ratio
# (FIA CR) against koa BAL with E3e curves for 8 and 20 m trees at the median koa BA of the crown records, bands from the script 63 bootstrap;
# 62b_figS4_v138.R  Script 57a with Fig. S4c drawn from crown base E3d held out on the folds of record (as script 61). Output folder ms_v159.
# 57a_fig3_figS4_v137.R  Script 54 with presentation changes only (Aaron, November 18, 2026): every relative density axis stops at 1.0, the crown records with a competition index above 1 are counted and not drawn, long axis titles break onto two lines so panel tags clear them, the BYI axis of panel (a) is labelled every 200 Mg per ha so its labels do not touch, and relative density axes share one set of breaks. No fitting, no change to any curve inside the range drawn.
# 54_fig3_figS4_v136.R  Script 37b with the height curve panel drawn from the joint curve of J1 by origin and the height increment panel from J1 and the rule with the joint curve.
dir.create("~/jobs/koa_1150_20261121/ms_v159", showWarnings = FALSE)
# 37b_fig3_figS4_v135.R (37 with the v135 theme: 9 pt type floor, bold axis titles, one origin legend)
# 37_fig3_figS4.R  Fig. 3 in the order of the methods (stand-level equation first) and Fig. S4, for manuscript v134 (November 14, 2026).
# Fig. 3: (a) maximum SDI on BYI, (b) height on DBH, (c) crown ratio on competition, (d) diameter increment on competition, (e) height increment by
# height class (observed, fitted form, Fallback rule), (f) mortality on relative density. Fig. S4: (a) diameter increment on DBH, (b) mortality on DBH,
# (c) crown base held out, (d) height increment held out by interval length. Bands are 95% from plot-cluster bootstraps. No fitting.
suppressMessages({library(data.table); library(ggplot2); library(patchwork)}); source("~/jobs/koa_1150_20261121/scripts/32_common.R"); dir.create("ms_v159", showWarnings = FALSE)
L33 <- readLines("scripts/33b_height_increment_round2.R"); i0 <- grep("^suppressMessages", L33); i1 <- grep("^FH <- parallel", L33); eval(parse(text = L33[(i0 + 1):(i1 - 1)]))   # frame, yearly paths, forms
CB <- readRDS("out/crown_base_34.rds"); thJ <- unlist(readRDS("out/height_increment_44.rds")$FF$J1$th); BJ <- readRDS("out/boot_round4_45.rds")$J1; BJ <- BJ[BJ[, "conv"] == 0, ]; kh <- function(th, d, byi) 1.37 + (exp(th[[1]] + th[[2]] * log(byi)) - 1.37) * (1 - exp(-exp(th[[7]]) * d))^exp(th[[8]]); cat("height increment drawn: J1 (adopted); height curve: joint curve of J1 at the median BYI of each origin\n")
T2 <- c(a0 = 2.45138041965028, a_lbyi = 0.11092226834635, lk = -3.47989123158253, lc = 0.153288713838174, x = -0.801318412906634, k_pl = 1.36925609393266)
SD2 <- c(0.202057973106057, 0.0348764377389851, 0.266396739182776, 0.14031587390827, 0.183535175323423, 0.233134672665008)
Cr <- cor(BJ[, 1:6]); Sg <- diag(SD2) %*% Cr %*% diag(SD2); set.seed(20261214); BJ[, 1:6] <- MASS::mvrnorm(nrow(BJ), T2, Sg); thJ[1:6] <- T2
byiq[planted == 0, md := 317]; byiq[planted == 1, md := 159]
cat("Table 2 estimates used; parametric bands (correlation from earlier bootstrap)\n")
OR <- c(`Natural origin` = "#0072B2", Planted = "#D55E00"); orig <- function(p) factor(ifelse(p == 1, "Planted", "Natural origin"), levels = names(OR))
theme_koa <- function() theme_classic(base_size = 11) + theme(axis.text = element_text(colour = "black", size = 9), axis.title = element_text(face = "bold", size = 9.5), legend.position = "bottom", legend.title = element_blank(), legend.text = element_text(size = 9), legend.key.size = unit(4, "mm"), plot.tag = element_text(face = "bold", size = 11), strip.background = element_blank(), strip.text = element_text(face = "bold", size = 10), plot.margin = margin(9, 14, 3, 3))
band <- function(fun, Mx, grid) { m <- apply(Mx, 1, function(b) fun(b, grid)); data.table(lo = apply(m, 1, quantile, .025, na.rm = TRUE), hi = apply(m, 1, quantile, .975, na.rm = TRUE)) }
g4 <- function(b, d) exp(b[[1]] + b[[2]] * log(d$dbh + 1) + b[[3]] * d$dbh + b[[4]] * d$x + b[[5]] * log(d$byi) + b[[6]] * d$pl); g6 <- function(b, d) 1 - exp(-exp(b[[1]] + b[[2]] * log(d$dbh + 1) + b[[3]] * d$dbh + b[[4]] * d$dbh^2 + b[[5]] * d$bal + b[[6]] * log(d$rd) + b[[7]] * log(d$byi) + b[[8]] * d$pl)); gs <- function(b, d) exp(b[[1]] + b[[2]] * log(d$byi) + b[[3]] * d$pl)
mk <- function(xname, xs, fun, Mx, est) rbindlist(lapply(c(0, 1), function(p) { d <- data.table(dbh = 15, x = 0.25, bal = 10, rd = 0.5, byi = byiq[planted == p, md], pl = p)[rep(1, length(xs))]; d[[xname]] <- xs; cbind(data.table(x = xs, origin = orig(p), y = fun(est, d)), band(fun, Mx, d)) }))
lp <- function(d, xl, yl) ggplot(d, aes(x, y, colour = origin, fill = origin)) + geom_ribbon(aes(ymin = lo, ymax = hi), alpha = 0.25, colour = NA) + geom_line(linewidth = 0.6) + scale_colour_manual(values = OR, drop = FALSE) + scale_fill_manual(values = OR, drop = FALSE) + labs(x = xl, y = yl)
yi <- "Diameter increment\n(cm yr⁻¹)"; ym <- "Annual mortality\nprobability"; rdx <- scale_x_continuous(breaks = seq(0, 1, 0.25), labels = c("0", "0.25", "0.5", "0.75", "1"))
pS <- lp(mk("byi", seq(60, 450, length.out = 80), gs, K[, kS], bs), "BYI (Mg ha⁻¹)", "Maximum SDI\n(stems ha⁻¹)") + geom_point(data = M[, .(x = BYI, y = smax, origin = orig(planted))], aes(x, y, colour = origin), inherit.aes = FALSE, size = 0.3, alpha = 0.35, show.legend = FALSE) + coord_cartesian(ylim = c(0, 2500)) + scale_x_continuous(breaks = seq(100, 500, 200))
hd <- f$hd; xs <- seq(1, 100, length.out = 120); h1 <- rbindlist(lapply(c(0, 1), function(p) { by <- byiq[planted == p, md]; m <- apply(BJ, 1, function(b) kh(b, xs, by)); data.table(origin = orig(p), x = xs, y = kh(thJ, xs, by), lo = apply(m, 1, quantile, 0.025), hi = apply(m, 1, quantile, 0.975)) }))
pH <- ggplot() + geom_point(data = hd[DBH <= 100], aes(DBH, HT, colour = orig(planted)), size = 0.25, alpha = 0.25, show.legend = FALSE) + geom_ribbon(data = h1, aes(x, ymin = lo, ymax = hi, fill = origin), alpha = 0.35, show.legend = FALSE) + geom_line(data = h1, aes(x, y, colour = origin), linewidth = 0.6, show.legend = FALSE) + scale_colour_manual(values = OR) + scale_fill_manual(values = OR) + labs(x = "DBH (cm)", y = "Total height (m)")
# crown ratio on competition, natural trees only (the crown records)
C63 <- readRDS("out/crown_base_63.rds"); cd <- C63$fr; bE <- C63$b; BOE <- C63$BO; baM <- median(cd$BA_k)
crE <- function(b, d) 1 / (1 + exp(-(b[[1]] + b[[2]] * log(d$ht / d$dbh) + b[[3]] * sqrt(d$bal * d$ba + 1) + b[[4]] * log(d$ba + 1))))   # crown ratio 1 - HCB/HT under E3e
cg <- rbindlist(lapply(c(8, 20), function(h) { d <- data.table(ht = h, dbh = pmax((-log(1 - ((h - 1.37) / cf$e2[["a0"]])^(1 / cf$e2[["c"]])) / cf$e2[["b"]]), 2), bal = seq(0, 25, length.out = 60), ba = baM)
  P <- sapply(seq_len(nrow(BOE)), function(j) crE(BOE[j, ], d)); data.table(x = d$bal, hcl = factor(paste0("Height ", h, " m")), y = crE(bE, d), lo = apply(P, 1, quantile, .025), hi = apply(P, 1, quantile, .975)) }))
CC <- c(`Height 8 m` = "#56B4E9", `Height 20 m` = "#00674C")
cat("crown records drawn in Fig. 3c:", nrow(cd), "; koa BAL above 25 m2 per ha, not drawn:", cd[BAL_k > 25, .N], "; median koa BA", round(baM, 1), "\n")
pC <- ggplot(cg, aes(x, y)) + geom_point(data = cd[BAL_k <= 25], aes(BAL_k, CR), inherit.aes = FALSE, colour = OR[["Natural origin"]], size = 0.3, alpha = 0.35) + geom_ribbon(aes(ymin = lo, ymax = hi, fill = hcl), alpha = 0.25, show.legend = FALSE) + geom_line(aes(colour = hcl), linewidth = 0.6, show.legend = FALSE) + scale_colour_manual(values = CC) + scale_fill_manual(values = CC) +
  annotate("text", x = 24.5, y = c(0.92, 0.84), label = names(CC), colour = CC, hjust = 1, size = 3.2, fontface = "bold") + coord_cartesian(xlim = c(0, 25), ylim = c(0, 1)) + labs(x = "Koa BAL (m² ha⁻¹)", y = "Crown ratio")
pD <- lp(mk("x", seq(0, 1, length.out = 80), g4, K[, kG], bg), "(BAL / BA) × relative density", yi) + coord_cartesian(xlim = c(0, 1)) + rdx
# height increment by height class: observed, fitted form, rule (full-frame predictions, each pair weighted as in fitting)
pr1 <- proj(thJ[1:6], G$B2); pr0 <- proj(thJ, function(th, H, D, D1, x, lb, pl) kh(th, D1, exp(lb)) - kh(th, D, exp(lb))); hb <- data.table(origin = orig(prs$planted), hc = cut(prs$H0, c(1.37, seq(4, 28, 3), 40), include.lowest = TRUE), H0 = prs$H0, w = prs$w0, obs = prs$adh, fit = (pr1$end - prs$H0) / prs$yip, rule = (pr0$end - prs$H0) / prs$yip)
hs <- hb[, .(n = .N, x = sum(w * H0) / sum(w), obs = sum(w * obs) / sum(w), fit = sum(w * fit) / sum(w), rule = sum(w * rule) / sum(w)), by = .(origin, hc)][n >= 15]
pI <- ggplot(hs, aes(x, colour = origin)) + geom_point(aes(y = obs), size = 1.1) + geom_line(aes(y = fit), linewidth = 0.6) + geom_line(aes(y = rule), linewidth = 0.5, linetype = "22") + scale_colour_manual(values = OR, drop = FALSE) + labs(x = "Height at start (m)", y = "Height increment\n(m yr⁻¹)") + guides(colour = "none")
pM <- lp(mk("rd", seq(0.05, 1, length.out = 80), g6, K[, kM], bm), "Relative density", ym) + coord_cartesian(xlim = c(0, 1)) + rdx
fig3 <- (pS + pH + pC + pD + pM + guide_area()) + plot_layout(ncol = 3, guides = "collect") + plot_annotation(tag_levels = "a", tag_prefix = "(", tag_suffix = ")") & theme_koa() & guides(fill = "none"); ggsave("ms_v159/Fig3_equations.png", fig3, width = 180, height = 135, units = "mm", dpi = 300, type = "cairo")
cvc <- C63$cv; cat("Fig. S4c crown base E3e held out on the folds of record: n", nrow(cvc), " RMSE", round(sqrt(mean((cvc$obs - cvc$pred)^2)), 4), "\n"); pc2 <- ggplot(cvc, aes(pred, obs)) + annotate("ribbon", x = c(0, 30), ymin = c(0, 0.75 * 30), ymax = c(0, 1.25 * 30), fill = "#56B4E9", alpha = 0.25) + geom_abline(slope = 1, intercept = 0, linewidth = 0.3, colour = "#0072B2") + geom_point(size = 0.5, alpha = 0.5, colour = OR[["Natural origin"]]) + coord_cartesian(xlim = c(0, 30), ylim = c(0, 30), expand = FALSE) + labs(x = "Predicted crown base, held out (m)", y = "Observed crown base (m)")
fwrite(hs, "ms_v159/fig4a_height_increment_by_class.csv"); 

# ================= Fig. 4 height increment (new, v159) and Table 4 data =================
set.seed(159)
cb <- readRDS("out/j1_eval_52.rds")$cb; cb[, origin := orig(planted)]
cat("check weighted/unweighted RMSE Eq6:", round(sqrt(mean((cb$obs - cb$pJ)^2)), 3), round(sqrt(weighted.mean((cb$obs - cb$pJ)^2, cb$w0)), 3), " bias", round(mean(cb$obs - cb$pJ), 3), round(weighted.mean(cb$obs - cb$pJ, cb$w0), 3), "\n")
slope_of <- function(d, v) { x <- d[[v]]; y <- d$obs; cov(x, y) / var(x) }
pids <- unique(cb$pid); idx <- split(seq_len(nrow(cb)), cb$pid)
boot_stat <- function(sub, B = 500) { ii <- idx[names(idx) %in% unique(sub$pid)]; rows <- lapply(seq_len(B), function(b) { s <- sample(names(ii), length(ii), TRUE); unlist(ii[s], use.names = FALSE) })
  sub2 <- cb[unlist(ii, use.names = FALSE)]; sapply(rows, function(r) { d <- cb[r]; if (!is.null(sub$flt)) d <- d[planted == sub$flt]; c(bias = mean(d$obs - d$pJ), rmse = sqrt(mean((d$obs - d$pJ)^2)), sl = slope_of(d, "pJ"), biasR = mean(d$obs - d$pR), rmseR = sqrt(mean((d$obs - d$pR)^2)), slR = slope_of(d, "pR")) }) }
tabrow <- function(lab, d, flt = NULL) { B <- boot_stat(list(pid = unique(d$pid), flt = flt)); q <- function(v, p) quantile(B[v, ], p, na.rm = TRUE)
  data.table(group = lab, n_pairs = nrow(d), n_plots = uniqueN(d$pid), meanobs = mean(d$obs), form = c("Eq. 6", "Fallback rule"),
    bias = c(mean(d$obs - d$pJ), mean(d$obs - d$pR)), bias_se = c(sd(B["bias", ]), sd(B["biasR", ])), rmse = c(sqrt(mean((d$obs - d$pJ)^2)), sqrt(mean((d$obs - d$pR)^2))), rmse_se = c(sd(B["rmse", ]), sd(B["rmseR", ])),
    slope = c(slope_of(d, "pJ"), slope_of(d, "pR")), slope_lo = c(q("sl", .05), q("slR", .05)), slope_hi = c(q("sl", .95), q("slR", .95)), slope_se = c(sd(B["sl", ]), sd(B["slR", ]))) }
tb <- rbind(tabrow("All pairs", cb), tabrow("Natural origin", cb[planted == 0], 0), tabrow("Planted", cb[planted == 1], 1))
tb[, rmse_vs_rule_pct := 100 * (rmse / rmse[2] - 1), by = group]; fwrite(tb, "ms_v159/table4_height_increment_heldout.csv"); print(tb[, lapply(.SD, function(v) if (is.numeric(v)) round(v, 3) else v)])
# panel a: Eq. 6 by starting height, median BYI of each origin, competition share 0.25, 95% plot-cluster bootstrap band
if (!exists("bnd")) bnd <- function(A, k, m, H) pmax(0, m * k * H * ((A / H)^(1 / m) - 1)); b6 <- BJ[, 1:6]; th6 <- thJ[1:6]
dht <- function(th, H, byi, pl, x) bnd(exp(th[[1]] + th[[2]] * log(byi)), exp(th[[3]] + th[[6]] * pl), exp(th[[4]]), H) * exp(th[[5]] * x)
bandf <- function(f) { m <- apply(b6, 1, f); data.table(lo = apply(m, 1, quantile, .025, na.rm = TRUE), hi = apply(m, 1, quantile, .975, na.rm = TRUE)) }
mkc <- function(xs, f) rbindlist(lapply(c(0, 1), function(p) { fp <- function(th) f(th, xs, p); cbind(data.table(x = xs, origin = orig(p), y = fp(th6)), bandf(fp)) }))
byiM <- c(byiq[planted == 0, md], byiq[planted == 1, md])
hrng <- prs[, .(lo = quantile(H0, .01), hi = quantile(H0, .99)), by = planted]
ca <- rbindlist(lapply(c(0, 1), function(p) { xs <- seq(max(1.5, hrng[planted == p, lo]), hrng[planted == p, hi], length.out = 80); mkc(xs, function(th, xs, pp) dht(th, xs, byiM[pp + 1], pp, 0.25))[origin == orig(p)] }))
npt <- hs[, .(origin, x, y = obs, n)]
pa <- ggplot(ca, aes(x, y, colour = origin, fill = origin)) + geom_ribbon(aes(ymin = lo, ymax = hi), alpha = 0.25, colour = NA) + geom_line(linewidth = 0.6) + geom_point(data = npt, aes(x, y, size = n, colour = origin), inherit.aes = FALSE, shape = 16, alpha = 0.9, show.legend = FALSE) + scale_size_area(max_size = 3, guide = "none") + scale_colour_manual(values = OR, drop = FALSE) + scale_fill_manual(values = OR, drop = FALSE) + labs(x = "Height at start (m)", y = "Height increment\n(m yr⁻¹)")
# panel b: observed on held-out predicted, binned means, 1:1, fitted line with 95% cluster band, 25% region
qb <- cb[, .(px = mean(pJ), py = mean(obs), n = .N), by = .(origin, bin = cut(pJ, quantile(pJ, seq(0, 1, .05)), include.lowest = TRUE))][n >= 30]
fl <- rbindlist(lapply(c(0, 1), function(p) { d <- cb[planted == p]; xs <- seq(quantile(d$pJ, .01), quantile(d$pJ, .99), length.out = 40); ii <- idx[names(idx) %in% unique(d$pid)]; M <- sapply(seq_len(300), function(b) { s <- sample(names(ii), length(ii), TRUE); dd <- cb[unlist(ii[s], use.names = FALSE)]; dd <- dd[planted == p]; cf <- coef(lm(obs ~ pJ, dd)); cf[1] + cf[2] * xs })
  cf0 <- coef(lm(obs ~ pJ, d)); data.table(origin = orig(p), x = xs, y = cf0[1] + cf0[2] * xs, lo = apply(M, 1, quantile, .025), hi = apply(M, 1, quantile, .975)) }))
lim <- c(0, 1.8)
pb4 <- ggplot() + annotate("ribbon", x = lim, ymin = 0.75 * lim, ymax = 1.25 * lim, fill = "#56B4E9", alpha = 0.2) + geom_abline(slope = 1, intercept = 0, linewidth = 0.4, colour = "black") +
  geom_ribbon(data = fl, aes(x, ymin = lo, ymax = hi, fill = origin), alpha = 0.25) + geom_line(data = fl, aes(x, y, colour = origin), linewidth = 0.6) + geom_point(data = qb, aes(px, py, colour = origin, size = n), shape = 16, alpha = 0.9, show.legend = FALSE) + scale_size_area(max_size = 3, guide = "none") + scale_colour_manual(values = OR) + scale_fill_manual(values = OR) + coord_equal(xlim = lim, ylim = lim, expand = FALSE) + labs(x = "Predicted, held out (m yr⁻¹)", y = "Observed height increment\n(m yr⁻¹)")
# panel c: BYI response at 10 m start height; panel d: competition response
cr <- cb  # placeholder to keep object names simple
brng <- prs[, .(lo = quantile(exp(lbyi), .025), hi = quantile(exp(lbyi), .975)), by = planted]
cc <- rbindlist(lapply(c(0, 1), function(p) { xs <- seq(brng[planted == p, lo], brng[planted == p, hi], length.out = 60); mkc(xs, function(th, xs, pp) dht(th, 10, xs, pp, 0.25))[origin == orig(p)] }))
pc4 <- ggplot(cc, aes(x, y, colour = origin, fill = origin)) + geom_ribbon(aes(ymin = lo, ymax = hi), alpha = 0.25, colour = NA) + geom_line(linewidth = 0.6) + scale_colour_manual(values = OR, drop = FALSE) + scale_fill_manual(values = OR, drop = FALSE) + labs(x = "BYI (Mg ha⁻¹)", y = "Height increment at 10 m\n(m yr⁻¹)")
cd4 <- rbindlist(lapply(c(0, 1), function(p) { xs <- seq(0, 1, length.out = 60); mkc(xs, function(th, xs, pp) dht(th, 10, byiM[pp + 1], pp, xs))[origin == orig(p)] }))
pd4 <- ggplot(cd4, aes(x, y, colour = origin, fill = origin)) + geom_ribbon(aes(ymin = lo, ymax = hi), alpha = 0.25, colour = NA) + geom_line(linewidth = 0.6) + scale_colour_manual(values = OR, drop = FALSE) + scale_fill_manual(values = OR, drop = FALSE) + coord_cartesian(xlim = c(0, 1)) + rdx + labs(x = "(BAL / BA) × relative density", y = "Height increment at 10 m\n(m yr⁻¹)")
fig4 <- (pa + pb4 + pc4 + pd4) + plot_layout(ncol = 2, guides = "collect") + plot_annotation(tag_levels = "a", tag_prefix = "(", tag_suffix = ")") & theme_koa() & guides(fill = "none")
ggsave("ms_v159/Fig4_height_increment.png", fig4, width = 170, height = 150, units = "mm", dpi = 300, type = "cairo"); ggsave("ms_v159/Fig4_height_increment.pdf", fig4, width = 170, height = 150, units = "mm", device = cairo_pdf)
fwrite(ca, "ms_v159/fig4a_curves.csv"); fwrite(cc, "ms_v159/fig4c_curves.csv"); fwrite(cd4, "ms_v159/fig4d_curves.csv")
cat("median BYI", byiM, " BYI drawn range by origin:"); print(brng); cat("start height range:"); print(hrng); cat("DONE\n")
