# 90_referee_checks_v146.R  Two referee checks for manuscript v146 (aggregates only; no identifier printed).
# (a) Planted scenarios with the planted contrast of Eq. 5 fading with diameter (form pD of script 82: planted x DBH), all other equations as adopted.
#     Deterministic point projections from the list of record at the three BYI levels of Table 4, as a percentage change from the adopted system.
# (b) Basal area and QMD at years 40 and 100 at median BYI across the 42 planted starting lists of script 83b, by starting density.
L51 <- readLines("~/jobs/koa_1150_20261121/scripts/51_j1_items.R"); eval(parse(text = L51[1:(grep("^# ---- \\(3\\) Monte Carlo bands", L51) - 1)]))
CF <- fread("out/e4_origin_size_82_coef.csv"); bpD <- CF[form == "pD", value]; stopifnot(length(bpD) == 7); cat("\nscript 82 refit of Eq. 5 against the coefficients of record, largest difference:", signif(max(abs(CF[form == "E4r", value] - bg)), 3), "\n"); print(rbind(record = round(bg, 4), refit82 = round(CF[form == "E4r", value], 4)))
xm0 <- xm; L <- getL(1); R <- rbindlist(lapply(which(SC$planted == 1), function(i) { a <- simx(L$DBH, L$HT, L$EXPF_c, SC$byi[i], 1, 100, SC$sdimax[i])
  xm <<- function(S, BAL, BA, SDI, sm, byi, pl) cbind(xm0(S, BAL, BA, SDI, sm, byi, pl), pl * S); b <- simx(L$DBH, L$HT, L$EXPF_c, SC$byi[i], 1, 100, SC$sdimax[i], bg. = bpD); xm <<- xm0
  yy <- c(20, 40, 100) + 1; data.table(byi = round(SC$byi[i]), year = yy - 1, BA = a[yy, "BA"], BA_fading = b[yy, "BA"], QMD = a[yy, "QMD"], QMD_fading = b[yy, "QMD"], TPH = a[yy, "TPH"], TPH_fading = b[yy, "TPH"]) }))
R[, `:=`(BA_pct = 100 * (BA_fading / BA - 1), QMD_pct = 100 * (QMD_fading / QMD - 1), TPH_pct = 100 * (TPH_fading / TPH - 1))]; cat("\n(a) planted scenarios, planted contrast fading with DBH (pD) against the adopted Eq. 5\n"); print(R[, lapply(.SD, round, 1)]); fwrite(R, "out/referee90_fading.csv")
TR <- fread("bakuzis_142_lists/trajectories_planted_lists.csv")[lev == "p50" & age %in% c(40, 100)]
cat("\n(b) across", uniqueN(TR$id), "planted starting lists, median BYI: range of basal area and QMD by starting density\n")
print(TR[, .(lists = .N, BA_min = round(min(BAPH), 1), BA_median = round(median(BAPH), 1), BA_max = round(max(BAPH), 1), BA_record = round(BAPH[id == "L01"], 1), QMD_min = round(min(QMD), 1), QMD_max = round(max(QMD), 1), QMD_record = round(QMD[id == "L01"], 1)), by = .(age, n0)][order(age, n0)]); cat("90 done\n")
