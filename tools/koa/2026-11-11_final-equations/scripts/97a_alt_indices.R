# 97a_alt_indices.R  koa_byialt_20261212 (PREREG.md + Addendum 1). Builds the age-independent alternative indices and maps them to the growth plots.
# HDI (height-diameter, FIA and koa frame), BGI and DHGI (FIA 2010-2019 remeasurement). Keyed outputs stay in ~/restricted; the log carries aggregates only.
suppressMessages({library(data.table); library(nlme); library(ranger)})
set.seed(20261212); NT <- 6
J1 <- path.expand("~/jobs/koa_rv_byi_20260928"); W <- path.expand("~/jobs/koa_v104_20261030"); O <- path.expand("~/restricted/koa_byialt_20261212")
dir.create(O, recursive = TRUE, showWarnings = FALSE, mode = "0700")
fr <- readRDS(file.path(J1, "work_frames_RESTRICTED.rds"))
kv <- readRDS(file.path(J1, "in/BYI_srf_fit.RDS"))$ranger.arguments$predictor.variable.names; wv <- readRDS(file.path(J1, "in/BYI_srf_fit_HI.RDS"))$ranger.arguments$predictor.variable.names
t <- fread(file.path(J1, "in/HI_TREE.csv"), integer64 = "character", select = c("CN", "PREV_TRE_CN", "PLT_CN", "INVYR", "COUNTYCD", "PLOT", "STATUSCD", "SPCD", "DIA", "HT", "PREVDIA", "HTCD", "TPA_UNADJ"))
p <- fread(file.path(J1, "in/HI_PLOT.csv"), integer64 = "character", select = c("CN", "REMPER"))
t[, `:=`(pid = paste(COUNTYCD, PLOT, sep = "/"), D = DIA * 2.54, H = HT * 0.3048, tph = TPA_UNADJ * 2.47105)]
big <- t[STATUSCD == 1, .N, by = SPCD][N >= 300 & SPCD != 6006, SPCD]; t[, sg := factor(ifelse(SPCD == 6006, "koa", ifelse(SPCD %in% big, paste0("s", SPCD), "other")))]; t[, sg := relevel(sg, "koa")]
cat("species groups:", paste(levels(t$sg), collapse = " "), "\n")
## HDI, FIA: all live trees with height
h <- t[STATUSCD == 1 & is.finite(D) & is.finite(H) & H > 1.4 & D > 0]
mh <- lme(log(H - 1.37) ~ sg + I(1 / (D + 1)), random = ~ 1 | pid, data = h, method = "ML", control = lmeControl(opt = "optim"))
fe <- fixef(mh); u <- ranef(mh)[, 1]; HF <- data.table(pid = rownames(ranef(mh)), hdi = 1.37 + exp(fe[[1]] + u + fe[["I(1/(D + 1))"]] / 26))
cat(sprintf("HDI FIA: trees %d plots %d ; b %.3f ; plot SD %.3f residual SD %.3f ; HDI median %.1f m (10th %.1f, 90th %.1f)\n", nrow(h), nrow(HF), fe[["I(1/(D + 1))"]], sqrt(getVarCov(mh)[1]), mh$sigma, median(HF$hdi), quantile(HF$hdi, .1), quantile(HF$hdi, .9)))
## BGI and DHGI, FIA remeasurement (Hawaii Island)
pr <- t[, .(CN, pD = D, pS = STATUSCD)]; r <- merge(t[STATUSCD == 1 & !is.na(PREV_TRE_CN) & PREV_TRE_CN != "" & COUNTYCD == 1], pr, by.x = "PREV_TRE_CN", by.y = "CN")
r <- r[pS == 1]; r <- merge(r, p[, .(PLT_CN = CN, REMPER)], by = "PLT_CN"); r <- r[is.finite(pD) & pD > 0 & is.finite(D) & REMPER > 0]
t0 <- t[STATUSCD == 1 & INVYR == 2010 & is.finite(D)]; t0[, ba := pi * (D / 200)^2 * tph]
s0 <- t0[, .(BA0 = sum(ba)), by = pid]; setorder(t0, pid, -D); t0[, BAL0 := cumsum(ba) - ba, by = pid]
r <- merge(r, t0[, .(CN, BAL0)], by.x = "PREV_TRE_CN", by.y = "CN", all.x = TRUE); r <- merge(r, s0, by = "pid", all.x = TRUE); r <- r[is.finite(BAL0) & is.finite(BA0)]
r[, `:=`(dD = (D - pD) / REMPER)]; r[, g := log(pmax(dD, 0) + 0.05)]
mb <- lme(g ~ sg + log(pD + 1) + pD + BA0 + BAL0, random = ~ 1 | pid, data = r, method = "ML", control = lmeControl(opt = "optim"))
BF <- data.table(pid = rownames(ranef(mb)), bgi = exp(ranef(mb)[, 1]))
cat(sprintf("BGI FIA: trees %d plots %d ; negative increments %d ; plot SD %.3f residual SD %.3f ; coefficients %s\n", nrow(r), nrow(BF), sum(r$dD < 0), sqrt(getVarCov(mb)[1]), mb$sigma, paste(names(fixef(mb))[-1], round(fixef(mb)[-1], 4), collapse = "; ")))
H100 <- function(x) { x <- x[order(-D)]; cw <- cumsum(x$tph); w <- pmin(x$tph, pmax(0, 100 - (cw - x$tph))); if (sum(w) < 50) return(NA_real_); sum(w * x$H) / sum(w) }
hh <- t[STATUSCD == 1 & HTCD == 1 & COUNTYCD == 1 & is.finite(H) & is.finite(D) & tph > 0, .(h100 = H100(.SD)), by = .(pid, INVYR)]
hw <- dcast(hh, pid ~ INVYR, value.var = "h100"); setnames(hw, c("2010", "2019"), c("h0", "h1"), skip_absent = TRUE)
rp <- unique(r[, .(pid, REMPER)])[, .(REMPER = median(REMPER)), by = pid]; hw <- merge(hw, rp, by = "pid")[is.finite(h0) & is.finite(h1)]
hw[, dH := (h1 - h0) / REMPER]; md <- lm(log(pmax(dH, 0) + 0.05) ~ log(h0), data = hw); hw[, dhgi := exp(residuals(md))]
cat(sprintf("DHGI FIA: plots %d ; median H100 2010 %.1f m ; median dH100 %.2f m/yr (%.1f%% <= 0) ; slope on ln H100 %.3f ; R2 %.3f\n", nrow(hw), median(hw$h0), median(hw$dH), 100 * mean(hw$dH <= 0), coef(md)[2], summary(md)$r.squared))
## HDI measured on koa growth/height frame (first measurement per plot)
F <- readRDS("~/jobs/koa_v144_env_20261130/frames_v142.rds"); hd <- as.data.table(F$hd)[is.finite(HT) & HT > 1.4 & is.finite(DBH) & DBH > 0]
hd <- hd[, .SD[Measure == min(Measure)], by = pid]
mk <- lme(log(HT - 1.37) ~ planted + I(1 / (DBH + 1)), random = ~ 1 | pid, data = hd, method = "ML", control = lmeControl(opt = "optim"))
fk <- fixef(mk); pk <- unique(hd[, .(pid, planted, Data, Install, Plot)]); pk[, hdi_m := 1.37 + exp(fk[[1]] + fk[["planted"]] * planted + ranef(mk)[pid, 1] + fk[["I(1/(DBH + 1))"]] / 26)]
cat(sprintf("HDI measured (koa frame, first measurement): trees %d plots %d ; b %.3f planted %.3f ; plot SD %.3f ; median %.1f m\n", nrow(hd), nrow(pk), fk[[3]], fk[[2]], sqrt(getVarCov(mk)[1]), median(pk$hdi_m)))
## Map the FIA indices to growth plots with the Kona predictors of record (forest only), statewide fallback
IX <- list(hdi_map = HF[, .(pid, y = hdi)], bgi_map = BF[, .(pid, y = bgi)], dhgi_map = hw[, .(pid, y = dhgi)])
mkD <- function(X, vars, ix) { pid <- paste(X$COUNTYCD, X$PLOT, sep = "/"); y <- IX[[ix]]$y[match(pid, IX[[ix]]$pid)]; k <- X$SI > 0 & is.finite(y)
  D <- as.data.frame(X[k, vars, with = FALSE]); D <- cbind(y = y[k], D); if ("PTYPE" %in% vars) D$PTYPE <- factor(D$PTYPE); list(D = D, k = k) }
xy <- function(X) { lat0 <- mean(X$LAT); list(x = (X$LON - mean(X$LON)) * 111.32 * cos(lat0 * pi / 180), y = (X$LAT - lat0) * 110.57) }
rf <- function(D, seed = 42) ranger(y ~ ., data = D, num.trees = 500, mtry = 3, min.node.size = 5, seed = seed, num.threads = NT)
cv20 <- function(D, cx, cy) { out <- list(); for (rr in 1:10) { set.seed(20261201 + rr); ox <- runif(1, 0, 20); oy <- runif(1, 0, 20); blk <- paste(floor((cx + ox) / 20), floor((cy + oy) / 20)); ub <- unique(blk)
    fo <- sample(rep_len(1:10, length(ub)))[match(blk, ub)]; pp <- numeric(nrow(D)); for (f in unique(fo)) { te <- which(fo == f); pp[te] <- predict(rf(D[-te, ], 42 + rr), D[te, ])$predictions }
    PM[[length(PM) + 1]] <<- data.table(tag = TAG, rep = rr, block = blk, y = D$y, pred = pp); out[[rr]] <- data.table(rep = rr, n = nrow(D), r2 = 1 - sum((D$y - pp)^2) / sum((D$y - mean(D$y))^2), rho = cor(D$y, pp, method = "spearman"), rmse = sqrt(mean((D$y - pp)^2))) }; rbindlist(out) }
g <- as.data.frame(fread(file.path(W, "inputs/PLT.GEO.V2_v102.csv")))
fp <- unique(rbindlist(lapply(c("dDBH", "dHT"), function(x) fread(file.path(W, sprintf("frames/final/%s_NO_v103_model.csv", x)), select = c("Data", "Install", "Plot", "BYI"), colClasses = list(character = c("Install", "Plot"))))))
fp <- fp[!duplicated(paste(Data, Install, Plot))]
gi <- ifelse(fp$Data == "FIA", match(fp$Install, as.character(g$Install)), match(paste(fp$Data, fp$Install, fp$Plot), paste(g$Data, g$Install, g$Plot))); G <- g[gi, ]
PM <- list(); GP <- data.table(Data = fp$Data, Install = fp$Install, Plot = fp$Plot, BYI = fp$BYI); MS <- list()
for (ix in names(IX)) { a <- mkD(fr$k, kv, ix); b <- mkD(fr$w, wv, ix); fk2 <- rf(a$D); fw2 <- rf(b$D)
  ck <- xy(fr$k[a$k]); TAG <- ix; MS[[ix]] <- data.table(index = ix, forest = "Kona", cv20(a$D, ck$x, ck$y))
  nk <- G[, kv]; okk <- complete.cases(nk) & !is.na(gi) & as.character(nk$PTYPE) %in% levels(a$D$PTYPE); nk$PTYPE <- factor(nk$PTYPE, levels = levels(a$D$PTYPE)); nw <- G[, wv]; okw <- complete.cases(nw) & !is.na(gi)
  pk2 <- rep(NA_real_, nrow(G)); pw2 <- pk2; if (any(okk)) pk2[okk] <- predict(fk2, nk[okk, ])$predictions; if (any(okw)) pw2[okw] <- predict(fw2, nw[okw, ])$predictions
  GP[[ix]] <- ifelse(okk, pk2, pw2)
  cat(sprintf("%s: Kona training plots %d OOB R2 %.3f ; statewide %d OOB R2 %.3f ; growth plots Kona %d statewide %d missing %d ; Spearman with BYI at growth plots %.2f\n", ix, nrow(a$D), fk2$r.squared, nrow(b$D), fw2$r.squared, sum(okk), sum(!okk & okw), sum(!okk & !okw), cor(GP$BYI, GP[[ix]], method = "spearman", use = "complete.obs"))) }
GP <- merge(GP, pk[, .(Data, Install = as.character(Install), Plot = as.character(Plot), hdi_m)], by = c("Data", "Install", "Plot"), all.x = TRUE)
cat(sprintf("hdi_m: growth plots with a value %d of %d ; Spearman with BYI %.2f, with hdi_map %.2f\n", sum(is.finite(GP$hdi_m)), nrow(GP), cor(GP$BYI, GP$hdi_m, method = "spearman", use = "complete.obs"), cor(GP$hdi_map, GP$hdi_m, method = "spearman", use = "complete.obs")))
saveRDS(GP, file.path(O, "alt_index_growthplots_ci_RESTRICTED.rds")); saveRDS(rbindlist(PM), file.path(O, "map97a_oof_RESTRICTED.rds"))
S <- rbindlist(MS)[, .(n = n[1], r2 = mean(r2), rho = mean(rho), rmse = mean(rmse), r2_min = min(r2), r2_max = max(r2)), by = .(index, forest)]
cat("map skill, 20 km blocked CV, forest only, 10 repetitions:\n"); print(S); fwrite(S, "97a_map_skill_alt_indices_ci.csv"); cat("DONE\n")
