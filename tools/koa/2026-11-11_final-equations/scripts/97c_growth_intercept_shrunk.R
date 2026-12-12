# 97c_growth_intercept_shrunk.R  koa_byialt_20261212 Addendum 2: growth-plot BGI shrunk by empirical Bayes (bgi_s) against byi and unshrunk bgi, as script 97b. Aggregates only.
# and the age-independent indices HDI (measured, mapped), BGI and DHGI (FIA remeasurement, mapped). Aggregates only; no plot or installation identifier printed.
.libPaths(c(path.expand("~/R/glmnetlib"), .libPaths())); suppressMessages(library(glmnet))
J <- "~/jobs/koa_v144_env_20261130/"; src <- readLines("~/jobs/koa_1150_20261121/scripts/22t_rdbyi_final.R"); i1 <- grep("^G <- fitg\\(", src); tx <- src[8:i1]
tx <- gsub('readRDS("frames/frames.rds")', sprintf('readRDS("%sframes_v142.rds")', J), tx, fixed = TRUE); tx <- gsub('readRDS("out/sdimax_byi.rds")', sprintf('readRDS("%ssdimax_byi_v142.rds")', J), tx, fixed = TRUE); eval(parse(text = tx))
stopifnot(abs(bg[[5]] - 0.516) < 0.002)
TV <- c("KonaTWI", "KonaLSfac", "KonaConvInx", "KonaSlope", "KonaSPI", "KonaTVF", "KonaTPI", "KonaSWI", "KonaSKF", "KonaLandFrm", "KonaMBI", "KonaAng", "KonaNrmHt", "KonaMidSlpPos", "KonaSlpLen", "KonaTRI", "KonaWEI", "Kona30mDEM", "slopegradd", "slopegradw")
e <- unique(fread("~/jobs/koa_v105final_20261103/frames/v103/dDBH_v103.csv", select = c("Data", "Install", "Plot", "rain", "temp", "aws050wta", TV), colClasses = list(character = c("Install", "Plot"))))
e <- e[!duplicated(paste(Data, Install, Plot))]; e[, KonaLandFrm := as.numeric(KonaLandFrm == 113)]
A <- readRDS(path.expand("~/restricted/koa_byialt_20261212/alt_index_growthplots_RESTRICTED.rds"))[, .(Data, Install, Plot, hdi_m)]
d[, `:=`(Install = as.character(Install), Plot = as.character(Plot))]; d <- merge(d, e[, .(Data, Install, Plot, rain, temp, aws050wta)], by = c("Data", "Install", "Plot"), all.x = TRUE); d <- merge(d, A[, .(Data, Install, Plot, hdi_m)], by = c("Data", "Install", "Plot"), all.x = TRUE)
d <- d[is.finite(rain) & rain > 0 & is.finite(temp) & temp > 0 & is.finite(aws050wta) & aws050wta > 0]
m0 <- d[, .(m0 = min(Measure), nm = uniqueN(Measure)), by = pid]; d <- merge(d, m0, by = "pid"); d <- d[nm >= 2]
tr <- as.data.table(f$tr)[Status == "live" & is.finite(HT) & is.finite(DBH) & EXPF > 0]
H100 <- function(x) { x <- x[order(-DBH)]; cw <- cumsum(x$EXPF); w <- pmin(x$EXPF, pmax(0, 100 - (cw - x$EXPF))); if (sum(w) < 50) return(NA_real_); sum(w * x$HT) / sum(w) }
hh <- tr[, .(h100 = H100(.SD)), by = .(pid, Measure)]
fi <- unique(d[Measure == m0, .(pid, planted, Measure, e_Measure, yip)])[, .(e_Measure = e_Measure[1], yrs = yip[1]), by = .(pid, planted, Measure)]
fi <- merge(fi, hh, by = c("pid", "Measure"), all.x = TRUE); fi <- merge(fi, hh[, .(pid, e_Measure = Measure, h1 = h100)], by = c("pid", "e_Measure"), all.x = TRUE); fi[, dH := (h1 - h100) / yrs]
cat("remeasured plots", uniqueN(d$pid), "(natural", uniqueN(d[planted == 0]$pid), ") ; index intervals", nrow(d[Measure == m0]), "; scored intervals", nrow(d[Measure > m0]), "(natural", nrow(d[Measure > m0 & planted == 0]), ") ; plots with first-interval dH100", sum(is.finite(fi$dH)), "; median dH100", round(median(fi$dH, na.rm = TRUE), 2), "m/yr\n")
d[, zb := lbyi]; d[, z_hdi_m := log(hdi_m) - mean(log(hdi_m))]; D1 <- d[Measure == m0]; D2 <- d[Measure > m0]
xb <- function(S, BAL, BA, SDI, sm, pl) cbind(1, log(S + 1), S, BAL / pmax(BA, 1e-6) * SDI / sm, pl)
projZ <- function(p, dd, Z, sm, start_only = FALSE) { b <- p[1:5]; g <- p[-(1:5)]; zs <- if (length(g)) as.numeric(Z %*% g) else 0 * dd$S0; S <- dd$S0; n <- dd$yip; acc <- numeric(nrow(dd))
  for (t in seq_len(max(n))) { a <- t <= n; if (!any(a)) break; w <- if (start_only) 0 * n[a] else (t - 1) / n[a]; iw <- function(v0, v1) (1 - w) * v0[a] + w * v1[a]
    gg <- exp(xb(S[a], iw(dd$BAL, dd$e_BAL), iw(dd$BA_koa, dd$e_BA_koa), iw(dd$SDI_koa, dd$e_SDI_koa), sm[a], dd$planted[a]) %*% b + zs[a]); S[a] <- S[a] + gg; acc[a] <- acc[a] + gg }; list(end = S, gbar = acc / n) }
fitZ <- function(dd, Z, sm, p0) { w <- 1 / dd$yip; for (it in 1:3) { o <- optim(p0, function(p) sum(w * (dd$S1 - projZ(p, dd, Z, sm)$end)^2), method = "BFGS", control = list(maxit = 600, reltol = 1e-10)); p0 <- o$par
    pr <- projZ(p0, dd, Z, sm); r <- dd$S1 - pr$end; dl <- max(0, min(1.5, coef(lm(log(pmax(r^2 / dd$yip, 1e-8)) ~ log(pmax(pr$gbar, 0.01))))[[2]] / 2)); w <- 1 / (dd$yip * pmax(pr$gbar, 0.01)^(2 * dl)) }; list(p = p0, wsse = sum(w * r^2), conv = o$convergence) }
s0fit <- function(dm) coef(lm(ls ~ planted, data = dm, weights = w)); b5 <- unname(bg[c(1, 2, 3, 4, 6)])
smf <- function(s, Mtr, x) if (s == "eq2") { bk <- s1fit(Mtr); s1p(bk, x$lbyi, x$planted) } else { b0 <- s0fit(Mtr); exp(b0[[1]] + b0[[2]] * x$planted) }
Zm <- function(z, x) if (length(z)) as.matrix(x[, z, with = FALSE]) else matrix(0, nrow(x), 0)
r <- function(x) sqrt(mean((x$obs - x$pred)^2)); prd <- function(f, te, Z, sm) (projZ(f$p, te, Z, sm, start_only = TRUE)$end - te$S0) / te$yip
MOD <- c("byi", "bgi", "bgi_s")
cv <- rbindlist(parallel::mclapply(sort(unique(D2$fold_s)), function(k) { trn <- D2[fold_s != k]; te <- D2[fold_s == k]; Mtr <- M[fold != k]; out <- list()
  fo <- fitZ(trn, Zm(character(0), trn), smf("origin", Mtr, trn), b5); smo <- function(x) smf("origin", Mtr, x)
  bgi <- D1[, .(pid, lr = log((pmax((S1 - S0) / yip, 0) + 0.01) / (pmax(prd(fo, .SD, Zm(character(0), .SD), smo(.SD)), 0) + 0.01)))][, .(lbgi = mean(lr), v = if (.N > 1) var(lr) else NA_real_, n = .N), by = pid]
  tp0 <- unique(trn$pid); s2 <- bgi[pid %in% tp0 & is.finite(v), weighted.mean(v, n - 1)]; tau2 <- max(bgi[pid %in% tp0, var(lbgi) - mean(s2 / n)], 1e-4); bgi[, lbgi_s := lbgi * tau2 / (tau2 + s2 / n)]; bgi <- bgi[, .(pid, lbgi, lbgi_s)]
  tp <- unique(trn$pid); ft <- fi[pid %in% tp & is.finite(dH) & h100 > 0]; md <- lm(log(pmax(dH, 0) + 0.05) ~ log(h100) + planted, data = ft)
  dh <- fi[is.finite(dH) & h100 > 0, .(pid, ldh = log(pmax(dH, 0) + 0.05) - predict(md, .SD))]; mdh <- median(dh[pid %in% tp]$ldh)
  add <- function(x) { x <- merge(x, bgi, by = "pid", all.x = TRUE, sort = FALSE); x <- merge(x, dh, by = "pid", all.x = TRUE, sort = FALSE); x[!is.finite(ldh), ldh := mdh]; x }
  trn <- add(trn); te <- add(te)
  for (nm in MOD) { z <- switch(nm, byi = "zb", bgi = "lbgi", bgi_s = "lbgi_s"); s <- if (nm == "byi") "eq2" else "origin"
    g0 <- switch(nm, byi = bg[[5]], 0); f <- fitZ(trn, Zm(z, trn), smf(s, Mtr, trn), c(b5, g0))
    out[[nm]] <- data.table(model = nm, fold = k, ins = paste(te$Data, te$Install), coef = if (length(z)) f$p[6] else NA_real_, planted = te$planted, Data = te$Data, obs = (te$S1 - te$S0) / te$yip, pred = prd(f, te, Zm(z, te), smf(s, Mtr, te))) }
  rbindlist(out) }, mc.cores = 4)); if (inherits(cv, "try-error")) print(cv)
res <- cv[, .(rmse = r(.SD), rmse_nat = r(.SD[planted == 0]), rmse_pl = r(.SD[planted == 1]), bias = mean(obs - pred), coef_median = median(unique(.SD[, .(fold, coef)])$coef)), by = model]
B <- res[model == "byi"]; res[, `:=`(pct = round(100 * (rmse / B$rmse - 1), 2), pct_nat = round(100 * (rmse_nat / B$rmse_nat - 1), 2), pct_pl = round(100 * (rmse_pl / B$rmse_pl - 1), 2))]
res[, adopt := model != "byi" & pct <= -1 & pct_nat <= 0 & pct_pl <= 0]; print(res); saveRDS(cv, path.expand("~/restricted/koa_byialt_20261212/pred97c_RESTRICTED.rds")); fwrite(res, "~/jobs/koa_byialt_20261212/97c_results.csv"); cat("DONE\n")
