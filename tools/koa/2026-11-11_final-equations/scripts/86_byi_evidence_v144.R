# 86_byi_evidence_v144.R  Referee items for manuscript v144 (aggregates only; no plot or installation identifier is printed).
# (a) benchmark bias and RMSE as percent of the observed mean, by origin; (b) relative density percentiles of the diameter increment frame by origin;
# (c) Eq. 5 held out by installation with and without ln(BYI); (d) the ln(BYI) coefficient of Eq. 5 within source and with source terms, plot-cluster bootstrap.
src <- readLines("~/jobs/koa_1150_20261121/scripts/22t_rdbyi_final.R"); i1 <- grep("^G <- fitg\\(", src); eval(parse(text = src[8:i1]))
NC <- as.integer(Sys.getenv("KOA_CORES", "24")); NB <- as.integer(Sys.getenv("KOA_NBOOT", "300")); set.seed(86)
cat("\ncheck: b4 of record", round(bg[[5]], 3), " b5", round(bg[[6]], 3), "\n")
B <- fread("out/benchmark_j1.csv"); st <- function(x, lab) { r <- function(o, p) c(mean_obs = mean(o), bias = mean(o - p), rmse = sqrt(mean((o - p)^2)), bias_pct = 100 * mean(o - p) / mean(o), rmse_pct = 100 * sqrt(mean((o - p)^2)) / mean(o))
  cat("(a)", lab, "n", nrow(x), "\n"); print(round(rbind(survival = r(x$o_surv, x$p_surv), qmd = r(x$o_qmd, x$p_qmd), ba = r(x$o_ba, x$p_ba)), 3)) }
st(B, "all plot-horizons"); st(B[planted == 1], "planted"); st(B[planted == 0], "natural")
d[, rd := SDI_koa / sm]; cat("\n(b) relative density at the start of diameter increment intervals, 5th 25th 50th 75th 95th percentile and share above 1:\n")
print(d[, as.list(c(n = .N, round(quantile(rd, c(.05, .25, .5, .75, .95)), 3), above1 = round(mean(rd > 1), 3))), by = .(planted)])
# (c) held out by installation: Eq. 5 of record against Eq. 5 without ln(BYI) (S1 refitted in each fold in both)
nob <- function(b) { b[5] <- 0; b }
fitg0 <- function(dd, b, sm = dd$sm) { w <- 1 / dd$yip; dl <- 0; b <- nob(b); for (it in 1:3) { o <- optim(b[-5], function(bb) { bf <- append(bb, 0, 4); sum(w * (dd$S1 - proj(bf, dd, sm)$end)^2) }, method = "BFGS", control = list(maxit = 500, reltol = 1e-10)); b <- append(o$par, 0, 4)
    pr <- proj(b, dd, sm); r <- dd$S1 - pr$end; dl <- max(0, min(1.5, coef(lm(log(pmax(r^2 / dd$yip, 1e-8)) ~ log(pmax(pr$gbar, 0.01))))[[2]] / 2)); w <- 1 / (dd$yip * pmax(pr$gbar, 0.01)^(2 * dl)) }; b }
cvf <- function(withbyi) rbindlist(parallel::mclapply(sort(unique(d$fold_s)), function(k) { bk <- s1fit(M[fold != k]); trn <- d[fold_s != k]; te <- d[fold_s == k]; smt <- s1p(bk, trn$lbyi, trn$planted); sme <- s1p(bk, te$lbyi, te$planted)
  b <- if (withbyi) fitg(trn, bg, smt)$b else fitg0(trn, bg, smt); te2 <- copy(te); te2[, `:=`(e_BAL = BAL, e_BA_koa = BA_koa, e_SDI_koa = SDI_koa)]
  data.table(planted = te$planted, obs = (te$S1 - te$S0) / te$yip, pred = (proj(b, te2, sme)$end - te$S0) / te$yip) }, mc.cores = min(NC, 10)))
c1 <- cvf(TRUE); c0 <- cvf(FALSE); rm2 <- function(x) sqrt(mean((x$obs - x$pred)^2))
cat("\n(c) held-out RMSE of annual diameter increment (cm/yr): with ln(BYI)", round(rm2(c1), 4), " without", round(rm2(c0), 4), " change", round(100 * (rm2(c0) / rm2(c1) - 1), 2), "%\n")
for (pl in 0:1) cat("    planted =", pl, ": with", round(rm2(c1[planted == pl]), 4), " without", round(rm2(c0[planted == pl]), 4), " bias with", round(mean(c1[planted == pl, obs - pred]), 4), " without", round(mean(c0[planted == pl, obs - pred]), 4), "\n")
# (d) ln(BYI) coefficient within subsets; origin term dropped where the subset has one origin; plot-cluster bootstrap
fits <- function(dd, drop6) { b0 <- bg; f <- function(bb) { bf <- if (drop6) c(bb, 0) else bb; sum((1 / dd$yip) * (dd$S1 - proj(bf, dd)$end)^2) }; o <- optim(if (drop6) b0[-6] else b0, f, method = "BFGS", control = list(maxit = 500, reltol = 1e-10)); o$par[5] }
sub <- list(all = list(d, FALSE), planted_all = list(d[planted == 1], TRUE), natural_all = list(d[planted == 0], TRUE), PSP_planted = list(d[Data == "PSP" & planted == 1], TRUE), DOFAW_natural = list(d[Data == "DOFAW" & planted == 0], TRUE))
cat("\n(d) ln(BYI) coefficient of Eq. 5 (unweighted refit, SDImax from Eq. 2 of record), with plot-cluster bootstrap 95% interval (", NB, "resamples):\n")
for (nm in names(sub)) { dd <- sub[[nm]][[1]]; dr <- sub[[nm]][[2]]; est <- fits(dd, dr); pids <- unique(dd$pid); idx <- split(seq_len(nrow(dd)), dd$pid)
  bt <- unlist(parallel::mclapply(seq_len(NB), function(i) { s <- sample(pids, replace = TRUE); tryCatch(fits(dd[unlist(idx[s])], dr), error = function(e) NA_real_) }, mc.cores = NC))
  cat(sprintf("  %-14s intervals %5d plots %3d sources %d BYI 10th-90th %3.0f-%3.0f  b4 %6.3f  (%6.3f to %6.3f)  share positive %.2f  failed %d\n", nm, nrow(dd), length(pids), uniqueN(dd$Data), quantile(dd$BYI, .1), quantile(dd$BYI, .9), est, quantile(bt, .025, na.rm = TRUE), quantile(bt, .975, na.rm = TRUE), mean(bt > 0, na.rm = TRUE), sum(is.na(bt)))) }
# source terms added to the full model: indicator of each data source with at least 100 intervals, PSP as the reference
dS <- copy(d); srcs <- setdiff(dS[, .N, by = Data][N >= 100, Data], "PSP"); Xs <- sapply(srcs, function(s) as.numeric(dS$Data == s))
projS <- function(b, g) { bb <- b; S <- dS$S0; n <- dS$yip; ad <- as.numeric(Xs %*% g); for (t in seq_len(max(n))) { a <- t <= n; if (!any(a)) break; w <- (t - 1) / n[a]; iw <- function(v0, v1) (1 - w) * v0[a] + w * v1[a]
  gg <- exp(xm(S[a], iw(dS$BAL, dS$e_BAL), iw(dS$BA_koa, dS$e_BA_koa), iw(dS$SDI_koa, dS$e_SDI_koa), dS$sm[a], dS$BYI[a], dS$planted[a]) %*% bb + ad[a]); S[a] <- S[a] + gg }; S }
oS <- optim(c(bg, rep(0, length(srcs))), function(p) sum((1 / dS$yip) * (dS$S1 - projS(p[1:6], p[-(1:6)]))^2), method = "BFGS", control = list(maxit = 800, reltol = 1e-10))
cat("\n    full model with source indicators (", paste(srcs, collapse = ", "), "; PSP reference): b4", round(oS$par[5], 3), " b5", round(oS$par[6], 3), " convergence", oS$convergence, "\n")
