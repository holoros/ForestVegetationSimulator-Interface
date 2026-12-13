# 110a_lists.R  Starting lists and BYI levels for the FVS-HI Bakuzis runs: the two measured starting lists of the published scenarios
# (getL of script 51: natural origin plot measured in 1973, planted plot measured in 2015) and the 5th, 10th, 50th, 90th and 95th
# percentiles of koa 1.15.1 plot BYI by origin. Writes lists without plot identifiers.
suppressMessages(library(data.table)); setwd("~/jobs/koa_1150_20261121")
L51 <- readLines("scripts/51_j1_items.R"); k <- grep("^getL <- function", L51)
pre <- L51[1:(grep("^J <- ", L51) - 1)]; eval(parse(text = pre))
eval(parse(text = L51[grep("^vis <- tr", L51)]))
for (ln in L51[(grep("^vis <- tr", L51) + 1):k]) if (grepl("^pick|^kh3|^getL|^byiq", ln)) eval(parse(text = ln))
Z <- fread("out/byi_oob_80.csv", colClasses = list(character = c("Install", "Plot")))
P <- unique(tr[, .(Data, Install = as.character(Install), Plot = as.character(Plot), planted)]); P <- merge(P, Z[, .(Data, Install, Plot, BYI = BYI_v142)], by = c("Data", "Install", "Plot"))
bq <- P[, .(p05 = quantile(BYI, .05), p10 = quantile(BYI, .10), p50 = quantile(BYI, .5), p90 = quantile(BYI, .9), p95 = quantile(BYI, .95)), by = planted]; print(bq)
out <- rbindlist(lapply(0:1, function(p) { L <- getL(p); L0 <- tr[pid == L$pid[1] & Measure == L$Measure[1] & Status == "live" & !is.na(DBH) & DBH > 0]
  data.table(planted = p, DBH = L0$DBH, HT = L0$HT, EXPF = L0$EXPF_c) }))
print(out[, .(trees = .N, stems_ha = sum(EXPF), qmd = sqrt(sum(DBH^2 * EXPF) / sum(EXPF)), ht_missing = sum(is.na(HT) | HT < 1.37)), by = planted])
fwrite(out, "~/jobs/koa_fvshi_bakuzis_20261212/lists.csv"); fwrite(bq, "~/jobs/koa_fvshi_bakuzis_20261212/byi_levels.csv"); cat("done 110a\n")
