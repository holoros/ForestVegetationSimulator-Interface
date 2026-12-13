# 110d_assess.R  FVS-HI Bakuzis assessment: stand trajectories from the FVS-HI tree lists (FVSOut.db, 5-year cycles, 200 years), parity with the
# R reference implementation at the same ages, the bundled bakuzis_check.R on every starting density for both engines, the site ordering,
# competition and magnitude checks of script 68, and the Bakuzis matrix at the reference starting density. Aggregates only.
suppressMessages({library(data.table); library(DBI); library(RSQLite)}); setwd("~/jobs/koa_fvshi_bakuzis_20261212"); dir.create("out", showWarnings = FALSE)
S <- fread("stands.csv"); S[, di := match(n0, sort(unique(n0))), by = planted]
con <- dbConnect(SQLite(), "run/FVSOut.db"); t <- as.data.table(dbGetQuery(con, "select StandID, Year, TPA, DBH, Ht from FVS_TreeList")); dbDisconnect(con)
t <- t[TPA > 0]; t[, `:=`(N = TPA * 2.47105, dbh = DBH * 2.54, ht = Ht * 0.3048)]; t[, ba := 0.00007854 * dbh^2 * N]
F <- t[, .(TPH = sum(N), BAPH = sum(ba), QMD = sqrt(sum(dbh^2 * N) / sum(N)), HT = sum(ht * ba) / sum(ba)), by = .(stand = StandID, age = Year - 2000L)]
F <- merge(F, S, by = "stand"); F[, VOL := 0.40 * BAPH * HT]; F[, SDI := TPH * (QMD / 25.4)^1.605]
cat("FVS-HI stands", uniqueN(F$stand), "of", nrow(S), "| rows", nrow(F), "| ages", min(F$age), "to", max(F$age), "\n")
R <- fread("traj_reference.csv"); R[, SDI := TPH * (QMD / 25.4)^1.605]
P <- merge(F[, .(stand, age, TPH, BAPH, QMD, HT)], R[, .(stand, age, TPH, BAPH, QMD, HT)], by = c("stand", "age"), suffixes = c("_fvs", "_ref"))
rd <- function(a, b) abs(a / b - 1)
PS <- P[, .(n = .N, TPH_med = median(rd(TPH_fvs, TPH_ref)), TPH_max = max(rd(TPH_fvs, TPH_ref)), BA_med = median(rd(BAPH_fvs, BAPH_ref)), BA_max = max(rd(BAPH_fvs, BAPH_ref)),
             QMD_max = max(rd(QMD_fvs, QMD_ref)), HT_max = max(rd(HT_fvs, HT_ref))), by = .(horizon = cut(age, c(-1, 10, 50, 100, 200)))]
cat("\nparity, FVS-HI against the R reference, relative difference by horizon:\n"); print(PS, digits = 3); fwrite(PS, "out/parity_fvs_reference.csv")
## observed magnitudes (all plot visits of the inventory, live koa)
con <- dbConnect(SQLite(), "~/jobs/koa_1150_20261121/in/koa.sqlite"); pl <- as.data.table(dbGetQuery(con, "select BAPH, SDI from plot")); dbDisconnect(con)
OB <- pl[, .(BA_p99 = quantile(BAPH, .99, na.rm = TRUE), BA_p999 = quantile(BAPH, .999, na.rm = TRUE), SDI_p99 = quantile(SDI, .99, na.rm = TRUE), SDI_p999 = quantile(SDI, .999, na.rm = TRUE))]
cat("\nobserved plot visits: BA 99th and 99.9th pct", round(OB$BA_p99, 1), round(OB$BA_p999, 1), "| SDI", round(OB$SDI_p99), round(OB$SDI_p999), "\n")
for (eng in c("fvs", "ref")) { X <- if (eng == "fvs") F else R[S, on = "stand", di := i.di][age %% 5 == 0]
  M <- X[, .(BAmax = max(BAPH), SDImax = max(TPH * (QMD / 25.4)^1.605)), by = .(planted, level, n0)]
  cat(eng, ": runs whose peak BA exceeds the observed 99.9th pct", M[BAmax > OB$BA_p999, .N], "of", nrow(M), "| peak SDI above 99.9th pct", M[SDImax > OB$SDI_p999, .N], "\n")
  for (d in 1:4) { Y <- X[di == d, .(origin = ifelse(planted == 1, "planted", "natural"), site = round(byi, 1), age, HT, TPH, BAPH, QMD, VOL)]
    fwrite(Y, sprintf("out/traj_%s_d%d.csv", eng, d)) } }
## site ordering and competition (script 68 tests) on FVS-HI
ordv <- function(v) all(diff(v) >= -1e-6)
SO <- F[age %in% c(5, 10, 20, 40, 60, 100, 150, 200)][order(byi), .(HT = ordv(HT), QMD = ordv(QMD), BA = ordv(BAPH), VOL = ordv(VOL)), by = .(planted, n0, age)]
cat("\nFVS-HI site ordering, share of origin x density x age cells that hold:\n"); print(SO[, lapply(.SD, mean), by = planted, .SDcols = c("HT", "QMD", "BA", "VOL")])
CS <- F[age %in% c(10, 20, 40, 100, 200)][order(n0), .(qmd_falls = all(diff(QMD) <= 1e-6), ba_rises = all(diff(BAPH) >= -1e-6), tph_rises = all(diff(TPH) >= -1e-6)), by = .(planted, level, age)]
cat("FVS-HI competition, share of origin x site cells by age:\n"); print(CS[, lapply(.SD, mean), by = .(planted, age), .SDcols = c("qmd_falls", "ba_rises", "tph_rises")])
fwrite(SO, "out/site_order_fvs.csv"); fwrite(CS, "out/competition_fvs.csv"); fwrite(F, "out/traj_fvs_all.csv"); cat("done 110d\n")
