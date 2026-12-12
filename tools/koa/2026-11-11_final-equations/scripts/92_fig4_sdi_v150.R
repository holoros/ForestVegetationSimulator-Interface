# 91_fig4_primary_v150.R  Fig. 4 of manuscript v150 redrawn from the PRIMARY benchmark (Eqs. 2, 5, 7 refitted without each plot's installation fold; folds of script 28a).
# Observed on predicted at each plot's longest horizon, 1:1 line, 25% region, fitted line with 95% plot-cluster bootstrap band (2,000 resamples). Plot identifiers are used in memory only and never written.
suppressMessages({library(data.table); library(ggplot2); library(patchwork)}); source("scripts/28_common.R"); RNGkind("L'Ecuyer-CMRG"); set.seed(20261202)
FKr <- readRDS(Sys.getenv("KOA_CHECK28A", "out/check28a.rds"))$FK; fo <- setNames(P$fold, P$pid)
b_ho <- benchrun(function(x) { q <- FKr[[as.character(fo[[x$p]])]]; list(sm = s1p(q$bs, log(x$byi), x$pl), bg = q$bg, bm = q$bm) }); stopifnot(nrow(b_ho) == 182, abs(sqrt(mean((b_ho$o_ba - b_ho$p_ba)^2)) - 7.13) < 0.02)
N0 <- sapply(PI, function(x) sum(x$L$EXPF_c)); names(N0) <- sapply(PI, function(x) x$p); sdi <- function(n, q) n * (q / 25)^1.605
b_ho[, `:=`(o_sdi = sdi(N0[as.character(pid)] * o_surv, o_qmd), p_sdi = sdi(N0[as.character(pid)] * p_surv, p_qmd))]
last <- b_ho[, .SD[which.max(h)], by = pid]; stopifnot(nrow(last) == 53); last[, origin := factor(ifelse(planted == 1, "Planted", "Natural"), levels = c("Natural", "Planted"))]
V <- list(surv = c("o_surv", "p_surv"), sdi = c("o_sdi", "p_sdi"), ba = c("o_ba", "p_ba")); LB <- list(surv = function(p) p, sdi = function(p) bquote(bold(.(p) ~ "SDI (trees ha"^-1 * ")")), ba = function(p) bquote(bold(.(p) ~ "basal area (m"^2 ~ "ha"^-1 * ")"))); LB$surv <- function(p) paste(p, "survival")
B <- 2000; pl <- split(seq_len(nrow(last)), last$origin); OR <- c(Natural = "#0072B2", Planted = "#D55E00")
panel <- function(v, o, show_strip) { d <- last[origin == o]; x <- d[[V[[v]][2]]]; y <- d[[V[[v]][1]]]; mx <- if (v == "surv") 1.05 else max(c(x, y)) * 1.05; g <- seq(0, mx, length.out = 60); n <- nrow(d)
  fit <- function(i) { f <- tryCatch(coef(lm(y[i] ~ x[i])), error = function(e) c(NA, NA)); f }
  bt <- t(replicate(B, fit(sample.int(n, n, TRUE)))); ok <- complete.cases(bt); bt <- bt[ok, , drop = FALSE]; cf <- coef(lm(y ~ x))
  band <- data.table(x = g, lo = apply(bt, 1, function(b) NA)[1], hi = NA); ci <- t(sapply(g, function(z) quantile(bt[, 1] + bt[, 2] * z, c(0.025, 0.975)))); band[, `:=`(lo = ci[, 1], hi = ci[, 2], fit = cf[1] + cf[2] * g)]
  sl <- quantile(bt[, 2], c(0.025, 0.975)); ob <- mean(y); bp <- 100 * mean(x - y) / ob; rp <- 100 * sqrt(mean((y - x)^2)) / ob
  lab <- if (v == "surv") sprintf("Bias %+.0f%%\nRMSE %.0f%%", bp, rp) else sprintf("Slope %.2f\n(95%% CI %.2f to %.2f)", cf[2], sl[1], sl[2])
  gg <- ggplot() + annotate("ribbon", x = c(0, mx), ymin = c(0, 0.75 * mx), ymax = c(0, 1.25 * mx), fill = "#56B4E9", alpha = 0.22) + geom_ribbon(data = band, aes(x, ymin = lo, ymax = hi), fill = OR[[o]], alpha = 0.25) +
    geom_abline(slope = 1, intercept = 0, linewidth = 0.4, colour = "#1B2A49") + geom_line(data = band, aes(x, fit), colour = OR[[o]], linewidth = 0.6, linetype = "22") +
    geom_point(data = data.table(x = x, y = y, h = d$h), aes(x, y, fill = h), shape = 21, size = 1.8, stroke = 0.2) + annotate("text", x = 0.96 * mx, y = 0.04 * mx, label = gsub("-", "\u2212", lab, fixed = TRUE), hjust = 1, vjust = 0, size = 3.2, lineheight = 0.95, fontface = "bold", colour = "#1B2A49") +
    scale_fill_viridis_c(option = "plasma", end = 0.9, name = "Horizon (yr)", limits = range(last$h)) + coord_cartesian(xlim = c(0, mx), ylim = c(0, mx), expand = FALSE) +
    labs(x = LB[[v]]("Projected"), y = if (o == "Natural") LB[[v]]("Observed") else NULL, title = if (show_strip) sprintf("%s (n = %d plots)", o, n) else NULL) +
    theme_classic(base_size = 11) + theme(axis.text = element_text(colour = "black", size = 9), axis.title = element_text(face = "bold", size = 9), plot.title = element_text(face = "bold", size = 10, hjust = 0.5), legend.position = "bottom", legend.title = element_text(size = 9, face = "bold"), legend.text = element_text(size = 9), legend.key.width = unit(12, "mm"))
  list(g = gg, s = data.table(var = v, origin = o, n = n, slope = cf[2], lo = sl[1], hi = sl[2], rmse = sqrt(mean((y - x)^2)), bias_pct = 100 * mean(x - y) / mean(y))) }
res <- list(); rows <- lapply(names(V), function(v) { a <- panel(v, "Natural", v == "surv"); b <- panel(v, "Planted", v == "surv"); res[[length(res) + 1]] <<- a$s; res[[length(res) + 1]] <<- b$s; a$g + b$g })
fig <- (rows[[1]] / rows[[2]] / rows[[3]]) + plot_layout(guides = "collect") + plot_annotation(tag_levels = "a", tag_prefix = "(", tag_suffix = ")") & theme(legend.position = "bottom", plot.tag = element_text(face = "bold", size = 11))
dir.create("ms_v150", showWarnings = FALSE); ggsave("ms_v150/Fig4_benchmark_sdi.png", fig, width = 140, height = 190, units = "mm", dpi = 300, type = "cairo"); ggsave("ms_v150/Fig4_benchmark_sdi.pdf", fig, width = 140, height = 190, units = "mm")
S <- rbindlist(res); fwrite(S, "ms_v150/Fig4_sdi_summary.csv"); print(S[, lapply(.SD, function(z) if (is.numeric(z)) round(z, 3) else z)]); cat("Fig4 primary done\n")
