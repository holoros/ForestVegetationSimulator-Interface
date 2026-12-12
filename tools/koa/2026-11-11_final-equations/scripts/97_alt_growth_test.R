# 97_alt_growth_test.R  koa_byialt_20261212, PREREG Part A (+ Addendum 1). Eq. 5 held out by installation: BYI against climate+soil, terrain (lasso in fold),
# and the age-independent indices HDI (measured, mapped), BGI and DHGI (FIA remeasurement, mapped). Aggregates only; no plot or installation identifier printed.
.libPaths(c(path.expand("~/R/glmnetlib"), .libPaths())); suppressMessages(library(glmnet))
J <- "~/jobs/koa_v144_env_20261130/"; src <- readLines("~/jobs/koa_1150_20261121/scripts/22t_rdbyi_final.R"); i1 <- grep("^G <- fitg\\(", src); tx <- src[8:i1]
tx <- gsub('readRDS("frames/frames.rds")', sprintf('readRDS("%sframes_v142.rds")', J), tx, fixed = TRUE); tx <- gsub('readRDS("out/sdimax_byi.rds")', sprintf('readRDS("%ssdimax_byi_v142.rds")', J), tx, fixed = TRUE); eval(parse(text = tx))
stopifnot(abs(bg[[5]] - 0.516) < 0.002)
TV <- c("KonaTWI", "KonaLSfac", "KonaConvInx", "KonaSlope", "KonaSPI", "KonaTVF", "KonaTPI", "KonaSWI", "KonaSKF", "KonaLandFrm", "KonaMBI", "KonaAng", "KonaNrmHt", "KonaMidSlpPos", "KonaSlpLen", "KonaTRI", "KonaWEI", "Kona30mDEM", "slopegradd", "slopegradw")
e <- unique(fread("~/jobs/koa_v105final_20261103/frames/v103/dDBH_v103.csv", select = c("Data", "Install", "Plot", "rain", "temp", "aws050wta", TV), colClasses = list(character = c("Install", "Plot"))))
e <- e[!duplicated(paste(Data, Install, Plot))]; e[, KonaLandFrm := as.numeric(KonaLandFrm == 113)]
A <- readRDS(path.expand("~/restricted/koa_byialt_20261212/alt_index_growthplots_RESTRICTED.rds"))[, .(Data, Install, Plot, hdi_m, hdi_map, bgi_map, dhgi_map)]
d[, `:=`(Install = as.character(Install), Plot = as.character(Plot))]; d <- merge(d, e, by = c("Data", "Install", "Plot"), all.x = TRUE); d <- merge(d, A, by = c("Data", "Install", "Plot"), all.x = TRUE)
ok <- with(d, is.finite(rain) & rain > 0 & is.finite(temp) & temp > 0 & is.finite(aws050wta) & aws050wta > 0); d <- d[ok]
cat("intervals", nrow(d), "plots", uniqueN(d$pid), "installations", uniqueN(paste(d$Data, d$Install)), "; natural", sum(d$planted == 0), "planted", sum(d$planted == 1), "\n")
IXV <- c("hdi_m", "hdi_map", "bgi_map", "dhgi_map")
for (v in IXV) { pp <- unique(d[, .(pid, x = get(v))]); nm <- sum(!is.finite(pp$x) | pp$x <= 0); cat(sprintf("%s: plots missing or <= 0: %d ; Spearman with BYI over plots %.2f\n", v, nm, cor(unique(d[, .(pid, BYI, x = get(v))])[is.finite(x), .(BYI, x)], method = "spearman")[1, 2]))
  if (nm > 0) { mdv <- median(pp$x[is.finite(pp$x) & pp$x > 0]); d[!is.finite(get(v)) | get(v) <= 0, (v) := mdv] } }
d[, `:=`(z1 = log(rain) - mean(log(rain)), z2 = log(temp) - mean(log(temp)), z3 = log(aws050wta) - mean(log(aws050wta)), zb = lbyi)]
for (v in IXV) d[, paste0("z_", v) := log(get(v)) - mean(log(get(v)))]
xb <- function(S, BAL, BA, SDI, sm, pl) cbind(1, log(S + 1), S, BAL / pmax(BA, 1e-6) * SDI / sm, pl)
projZ <- function(p, dd, Z, sm, start_only = FALSE) { b <- p[1:5]; g <- p[-(1:5)]; zs <- if (length(g)) as.numeric(Z %*% g) else 0 * dd$S0; S <- dd$S0; n <- dd$yip; acc <- numeric(nrow(dd))
  for (t in seq_len(max(n))) { a <- t <= n; if (!any(a)) break; w <- if (start_only) 0 * n[a] else (t - 1) / n[a]; iw <- function(v0, v1) (1 - w) * v0[a] + w * v1[a]
    gg <- exp(xb(S[a], iw(dd$BAL, dd$e_BAL), iw(dd$BA_koa, dd$e_BA_koa), iw(dd$SDI_koa, dd$e_SDI_koa), sm[a], dd$planted[a]) %*% b + zs[a]); S[a] <- S[a] + gg; acc[a] <- acc[a] + gg }; list(end = S, gbar = acc / n) }
fitZ <- function(dd, Z, sm, p0) { w <- 1 / dd$yip; for (it in 1:3) { o <- optim(p0, function(p) sum(w * (dd$S1 - projZ(p, dd, Z, sm)$end)^2), method = "BFGS", control = list(maxit = 600, reltol = 1e-10)); p0 <- o$par
    pr <- projZ(p0, dd, Z, sm); r <- dd$S1 - pr$end; dl <- max(0, min(1.5, coef(lm(log(pmax(r^2 / dd$yip, 1e-8)) ~ log(pmax(pr$gbar, 0.01))))[[2]] / 2)); w <- 1 / (dd$yip * pmax(pr$gbar, 0.01)^(2 * dl)) }; list(p = p0, wsse = sum(w * r^2), conv = o$convergence) }
s0fit <- function(dm) coef(lm(ls ~ planted, data = dm, weights = w)); b5 <- unname(bg[c(1, 2, 3, 4, 6)])
smf <- function(s, Mtr, x) if (s == "eq2") { bk <- s1fit(Mtr); s1p(bk, x$lbyi, x$planted) } else { b0 <- s0fit(Mtr); exp(b0[[1]] + b0[[2]] * x$planted) }
Zm <- function(z, x) if (length(z)) as.matrix(x[, z, with = FALSE]) else matrix(0, nrow(x), 0)
## terrain standardization from training plots, then lasso on base-model plot residuals
tprep <- function(trn, te) { P <- unique(trn[, c("pid", TV), with = FALSE]); Q <- unique(te[, c("pid", TV), with = FALSE]); keep <- character(0)
  for (v in TV) { x <- P[[v]]; lo <- quantile(x, .025, na.rm = TRUE); hi <- quantile(x, .975, na.rm = TRUE); m <- median(x, na.rm = TRUE)
    f <- function(y) { y[!is.finite(y)] <- m; pmin(pmax(y, lo), hi) }; xs <- f(x); s <- sd(xs); if (!is.finite(s) || s < 1e-12) next
    mu <- mean(xs); P[[paste0("t_", v)]] <- (xs - mu) / s; Q[[paste0("t_", v)]] <- (f(Q[[v]]) - mu) / s; keep <- c(keep, paste0("t_", v)) }
  list(P = P[, c("pid", keep), with = FALSE], Q = Q[, c("pid", keep), with = FALSE], v = keep) }
lasso_sel <- function(trn, Mtr, base, TP) { f <- fitZ(trn, Zm(base$z, trn), smf(base$s, Mtr, trn), c(b5, base$g0))
  pr <- (projZ(f$p, trn, Zm(base$z, trn), smf(base$s, Mtr, trn), start_only = TRUE)$end - trn$S0) / trn$yip; ob <- (trn$S1 - trn$S0) / trn$yip
  R <- trn[, .(pid, ins = paste(Data, Install))][, lr := log((pmax(ob, 0) + 0.01) / (pmax(pr, 0) + 0.01))][, .(y = mean(lr), n = .N, ins = ins[1]), by = pid]
  R <- merge(R, TP, by = "pid"); X <- as.matrix(R[, setdiff(names(TP), "pid"), with = FALSE]); ui <- unique(R$ins); nf <- min(10, length(ui))
  set.seed(20261212); fid <- sample(rep_len(1:nf, length(ui)))[match(R$ins, ui)]
  cvg <- cv.glmnet(X, R$y, weights = R$n, foldid = fid, alpha = 1, standardize = FALSE)
  sel <- function(l) { b <- as.matrix(coef(cvg, s = l))[-1, 1]; names(b)[b != 0] }; s <- sel("lambda.1se"); if (!length(s)) s <- sel("lambda.min"); list(sel = s, base = f) }
MOD <- list(byi = list(z = "zb", s = "eq2", g0 = bg[[5]]), byi_o = list(z = "zb", s = "origin", g0 = bg[[5]]), none_o = list(z = character(0), s = "origin", g0 = numeric(0)),
  cs = list(z = c("z1", "z2", "z3"), s = "origin", g0 = c(0, 0, 0)),
  ter = list(z = character(0), s = "origin", g0 = numeric(0), lasso = TRUE), cs_ter = list(z = c("z1", "z2", "z3"), s = "origin", g0 = c(0, 0, 0), lasso = TRUE), byi_ter = list(z = "zb", s = "eq2", g0 = bg[[5]], lasso = TRUE),
  hdi_m = list(z = "z_hdi_m", s = "origin", g0 = 0), hdi_map = list(z = "z_hdi_map", s = "origin", g0 = 0), bgi_map = list(z = "z_bgi_map", s = "origin", g0 = 0), dhgi_map = list(z = "z_dhgi_map", s = "origin", g0 = 0))
SELF <- list(); PRED <- list()
runm <- function(nm) { mod <- MOD[[nm]]; isl <- isTRUE(mod$lasso)
  if (isl) { TP <- tprep(d, d); ls <- lasso_sel(d, M, mod, TP$P); dd <- merge(d, TP$P, by = "pid", sort = FALSE); zz <- c(mod$z, ls$sel); full <- fitZ(dd, Zm(zz, dd), smf(mod$s, M, dd), c(b5, mod$g0, rep(0, length(ls$sel)))); fullsel <- ls$sel } else { full <- fitZ(d, Zm(mod$z, d), smf(mod$s, M, d), c(b5, mod$g0)); fullsel <- character(0) }
  cv <- parallel::mclapply(sort(unique(d$fold_s)), function(k) { trn <- d[fold_s != k]; te <- d[fold_s == k]; Mtr <- M[fold != k]; zz <- mod$z; sel <- character(0)
    if (isl) { TP <- tprep(trn, te); sel <- lasso_sel(trn, Mtr, mod, TP$P)$sel; trn <- merge(trn, TP$P, by = "pid", sort = FALSE); te <- merge(te, TP$Q, by = "pid", sort = FALSE); zz <- c(zz, sel); p0 <- c(b5, mod$g0, rep(0, length(sel))) } else p0 <- full$p
    f <- fitZ(trn, Zm(zz, trn), smf(mod$s, Mtr, trn), p0)
    list(sel = sel, pr = data.table(fold = k, ins = paste(te$Data, te$Install), planted = te$planted, Data = te$Data, obs = (te$S1 - te$S0) / te$yip, pred = (projZ(f$p, te, Zm(zz, te), smf(mod$s, Mtr, te), start_only = TRUE)$end - te$S0) / te$yip)) }, mc.cores = 4)
  pr <- rbindlist(lapply(cv, `[[`, "pr")); sf <- table(unlist(lapply(cv, `[[`, "sel"))); nfold <- length(cv)
  r <- function(x) sqrt(mean((x$obs - x$pred)^2))
  cat(sprintf("%-9s site coefficients %s%s ; in-sample weighted SSE %.1f ; held-out RMSE %.4f (natural %.4f, planted %.4f) bias %.4f (natural %.4f, planted %.4f) ; by source %s\n", nm, paste(round(full$p[-(1:5)], 3), collapse = " "),
    if (isl) sprintf(" [full-data terrain: %s ; selected in folds (of %d): %s]", if (length(fullsel)) paste(sub("t_Kona|t_", "", fullsel), collapse = ",") else "none", nfold, if (length(sf)) paste(sprintf("%s %d", sub("t_Kona|t_", "", names(sf)), as.integer(sf)), collapse = ", ") else "none") else "",
    full$wsse, r(pr), r(pr[planted == 0]), r(pr[planted == 1]), mean(pr$obs - pr$pred), mean(pr[planted == 0, obs - pred]), mean(pr[planted == 1, obs - pred]),
    paste(pr[, .(v = sqrt(mean((obs - pred)^2))), by = Data][order(Data), sprintf("%s %.3f", Data, v)], collapse = ", ")))
  PRED[[nm]] <<- pr
  data.table(model = nm, rmse = r(pr), rmse_nat = r(pr[planted == 0]), rmse_pl = r(pr[planted == 1]), bias = mean(pr$obs - pr$pred)) }
res <- rbindlist(lapply(names(MOD), runm))
B <- res[model == "byi"]; res[, `:=`(pct = round(100 * (rmse / B$rmse - 1), 2), pct_nat = round(100 * (rmse_nat / B$rmse_nat - 1), 2), pct_pl = round(100 * (rmse_pl / B$rmse_pl - 1), 2))]
res[, adopt := model != "byi" & pct <= -1 & pct_nat <= 0 & pct_pl <= 0]; print(res); saveRDS(PRED, path.expand("~/restricted/koa_byialt_20261212/pred97_RESTRICTED.rds")); fwrite(res, "~/jobs/koa_byialt_20261212/ci/97_partA_results.csv"); cat("DONE\n")
