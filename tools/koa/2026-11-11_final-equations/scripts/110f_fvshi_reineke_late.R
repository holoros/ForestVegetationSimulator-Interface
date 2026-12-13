# 110f_reineke_late.R  self-thinning slope of FVS-HI runs on the segment where stands sit near their limiting density (age 50 to 200), against the whole-trajectory slope of the bundled check
suppressMessages(library(data.table)); setwd("~/jobs/koa_fvshi_bakuzis_20261212")
F <- fread("out/traj_fvs_all.csv")
sl <- function(a, n, q, lo = 50, hi = 200) { k <- a >= lo & a <= hi; coef(lm(log(n[k]) ~ log(q[k])))[2] }
L <- F[, .(slope_whole = coef(lm(log(TPH) ~ log(QMD)))[2], slope_50_200 = sl(age, TPH, QMD), slope_20_100 = sl(age, TPH, QMD, 20, 100)), by = .(origin = ifelse(planted == 1, "planted", "natural"), level, n0)]
print(L[, .(runs = .N, whole_min = min(slope_whole), whole_max = max(slope_whole), late_mean = mean(slope_50_200), late_sd = sd(slope_50_200), late_min = min(slope_50_200), late_max = max(slope_50_200), mid_mean = mean(slope_20_100), mid_min = min(slope_20_100), mid_max = max(slope_20_100)), by = origin], digits = 3)
fwrite(L, "out/reineke_late_fvs.csv")
