# 87_env_vs_byi_v144.R  Does BYI predict diameter increment better than direct climate and soil covariates? (manuscript v144; aggregates only)
# Frames and SDImax of koa 1.15.1 (v142) copied from Cardinal; plot rainfall, temperature and available water supply from the v103 increment frame.
# Eq. 5 of record against (a) no site term, (b) ln rain + ln temp + ln aws050 in place of ln BYI, (c) as (b) with SDImax from origin alone, so BYI enters nowhere.
# Held out by installation on the folds of record, start-of-interval competition, S1 refitted in each fold. No plot or installation identifier is printed.
J <- "~/jobs/koa_v144_env_20261130/"; src <- readLines("~/jobs/koa_1150_20261121/scripts/22t_rdbyi_final.R"); i1 <- grep("^G <- fitg\\(", src); tx <- src[8:i1]
tx <- gsub('readRDS("frames/frames.rds")', sprintf('readRDS("%sframes_v142.rds")', J), tx, fixed = TRUE); tx <- gsub('readRDS("out/sdimax_byi.rds")', sprintf('readRDS("%ssdimax_byi_v142.rds")', J), tx, fixed = TRUE); eval(parse(text = tx))
cat("\ncheck against Table 2: b4", round(bg[[5]], 3), " b5", round(bg[[6]], 3), "\n"); stopifnot(abs(bg[[5]] - 0.516) < 0.002)
e <- unique(fread("~/jobs/koa_v105final_20261103/frames/v103/dDBH_v103.csv", select = c("Data", "Install", "Plot", "rain", "temp", "aws050wta"), colClasses = list(character = c("Install", "Plot"))))
d[, `:=`(Install = as.character(Install), Plot = as.character(Plot))]; d <- merge(d, e, by = c("Data", "Install", "Plot"), all.x = TRUE); ok <- with(d, is.finite(rain) & rain > 0 & is.finite(temp) & temp > 0 & is.finite(aws050wta) & aws050wta > 0)
cat("intervals", nrow(d), "; with rainfall, temperature and available water:", sum(ok), "on", uniqueN(d$pid[ok]), "plots; by origin:", paste(names(table(d$planted[ok])), table(d$planted[ok]), collapse = " "), "\n"); d <- d[ok]
d[, `:=`(z1 = log(rain) - mean(log(rain)), z2 = log(temp) - mean(log(temp)), z3 = log(aws050wta) - mean(log(aws050wta)), zb = lbyi)]
cat("Spearman correlation of ln BYI with rain, temp, aws over plots:", round(sapply(c("rain", "temp", "aws050wta"), function(v) { p <- unique(d[, .(pid, BYI, x = get(v))]); cor(p$BYI, p$x, method = "spearman") }), 2), "\n")
xb <- function(S, BAL, BA, SDI, sm, pl) cbind(1, log(S + 1), S, BAL / pmax(BA, 1e-6) * SDI / sm, pl)
projZ <- function(p, dd, Z, sm, start_only = FALSE) { b <- p[1:5]; g <- p[-(1:5)]; zs <- if (length(g)) as.numeric(Z %*% g) else 0 * dd$S0; S <- dd$S0; n <- dd$yip; acc <- numeric(nrow(dd))
  for (t in seq_len(max(n))) { a <- t <= n; if (!any(a)) break; w <- if (start_only) 0 * n[a] else (t - 1) / n[a]; iw <- function(v0, v1) (1 - w) * v0[a] + w * v1[a]
    gg <- exp(xb(S[a], iw(dd$BAL, dd$e_BAL), iw(dd$BA_koa, dd$e_BA_koa), iw(dd$SDI_koa, dd$e_SDI_koa), sm[a], dd$planted[a]) %*% b + zs[a]); S[a] <- S[a] + gg; acc[a] <- acc[a] + gg }; list(end = S, gbar = acc / n) }
fitZ <- function(dd, Z, sm, p0) { w <- 1 / dd$yip; for (it in 1:3) { o <- optim(p0, function(p) sum(w * (dd$S1 - projZ(p, dd, Z, sm)$end)^2), method = "BFGS", control = list(maxit = 600, reltol = 1e-10)); p0 <- o$par
    pr <- projZ(p0, dd, Z, sm); r <- dd$S1 - pr$end; dl <- max(0, min(1.5, coef(lm(log(pmax(r^2 / dd$yip, 1e-8)) ~ log(pmax(pr$gbar, 0.01))))[[2]] / 2)); w <- 1 / (dd$yip * pmax(pr$gbar, 0.01)^(2 * dl)) }; list(p = p0, wsse = sum(w * r^2), conv = o$convergence) }
s0fit <- function(dm) coef(lm(ls ~ planted, data = dm, weights = w)); b5 <- unname(bg[c(1, 2, 3, 4, 6)])
MOD <- list(byi = list(z = "zb", s = "eq2", g0 = bg[[5]]), none = list(z = character(0), s = "eq2", g0 = numeric(0)), env = list(z = c("z1", "z2", "z3"), s = "eq2", g0 = c(0, 0, 0)), env_noBYI = list(z = c("z1", "z2", "z3"), s = "origin", g0 = c(0, 0, 0)), none_noBYI = list(z = character(0), s = "origin", g0 = numeric(0)))
smf <- function(mod, Mtr, x) if (mod$s == "eq2") { bk <- s1fit(Mtr); s1p(bk, x$lbyi, x$planted) } else { b0 <- s0fit(Mtr); exp(b0[[1]] + b0[[2]] * x$planted) }
Zm <- function(mod, x) if (length(mod$z)) as.matrix(x[, mod$z, with = FALSE]) else matrix(0, nrow(x), 0)
res <- rbindlist(lapply(names(MOD), function(nm) { mod <- MOD[[nm]]; full <- fitZ(d, Zm(mod, d), smf(mod, M, d), c(b5, mod$g0))
  cv <- rbindlist(parallel::mclapply(sort(unique(d$fold_s)), function(k) { trn <- d[fold_s != k]; te <- d[fold_s == k]; Mtr <- M[fold != k]; f <- fitZ(trn, Zm(mod, trn), smf(mod, Mtr, trn), full$p)
    data.table(planted = te$planted, Data = te$Data, obs = (te$S1 - te$S0) / te$yip, pred = (projZ(f$p, te, Zm(mod, te), smf(mod, Mtr, te), start_only = TRUE)$end - te$S0) / te$yip) }, mc.cores = 4))
  r <- function(x) sqrt(mean((x$obs - x$pred)^2)); cat(sprintf("%-11s site coefficients %s ; in-sample weighted SSE %.1f ; held-out RMSE %.4f (natural %.4f, planted %.4f) bias %.4f (natural %.4f, planted %.4f) ; by source %s\n", nm, paste(round(full$p[-(1:5)], 3), collapse = " "), full$wsse, r(cv), r(cv[planted == 0]), r(cv[planted == 1]), mean(cv$obs - cv$pred), mean(cv[planted == 0, obs - pred]), mean(cv[planted == 1, obs - pred]), paste(cv[, .(v = sqrt(mean((obs - pred)^2))), by = Data][order(Data), sprintf("%s %.3f", Data, v)], collapse = ", ")))
  data.table(model = nm, rmse = r(cv)) }))
res[, pct_vs_byi := round(100 * (rmse / rmse[model == "byi"] - 1), 2)]; print(res)
