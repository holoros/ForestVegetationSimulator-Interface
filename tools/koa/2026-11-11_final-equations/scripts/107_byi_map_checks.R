# 05_qa.R  Checks of the koa 1.15.1 BYI map: (1) the map sampled at the growth-model plots against the plot BYI of record (byi_oob_80.csv, BYI_v142),
# by source; (2) the map against the archived surface (BYI_all.tif); (3) a two-panel figure with no plot locations. Aggregates only.
suppressMessages({library(terra); library(data.table)})
setwd("~/jobs/koa_byimap_20261212"); R <- path.expand("~/restricted/koa_byimap_20261212")
M <- rast(file.path(R, "BYI_1151_RESTRICTED.tif")); A <- rast("BYI_all.tif")
g <- fread("AK.PLT.GEO.csv", select = c("Data", "Install", "Plot", "LAT", "LON"), colClasses = list(character = c("Install", "Plot")))
Z <- fread("~/jobs/koa_1150_20261121/out/byi_oob_80.csv", colClasses = list(character = c("Install", "Plot")))
X <- merge(Z[, .(Data, Install, Plot, BYI_v142, member = member_orig)], g, by = c("Data", "Install", "Plot"))
p <- vect(cbind(X$LON, X$LAT), crs = "+proj=longlat +datum=WGS84")
X[, map := extract(M, p)[, 2]]; X[, arch := extract(A, p)[, 2]]
q <- X[!is.na(map) & !is.na(BYI_v142), .(n = .N, r = cor(map, BYI_v142), med_ratio = median(map / BYI_v142), p10_ratio = quantile(map / BYI_v142, .1), p90_ratio = quantile(map / BYI_v142, .9),
          within_10pct = 100 * mean(abs(map / BYI_v142 - 1) <= 0.10)), by = .(Data, fia_training_plot = member)]
print(q); fwrite(q, "out/05_map_vs_plot_record.csv")
v <- values(c(M, A), na.rm = TRUE)
s <- data.table(surface = c("BYI 1.15.1 map", "archived BYI_all.tif"), cells = nrow(v), p05 = apply(v, 2, quantile, .05), p50 = apply(v, 2, median), p95 = apply(v, 2, quantile, .95),
                share_zero_or_below_1 = apply(v, 2, function(z) 100 * mean(z < 1)))
s[, spearman_between := cor(v[, 1], v[, 2], method = "spearman")]; print(s); fwrite(s, "out/05_map_summary.csv")
png("out/05_byi_1151_vs_archived.png", width = 3000, height = 1500, res = 200)
par(mfrow = c(1, 2), mar = c(2, 2, 3, 5)); zl <- c(0, quantile(v, .995))
plot(A, main = "Archived BYI surface (BYI_all.tif)", range = zl, col = hcl.colors(100, "viridis"), axes = FALSE)
plot(M, main = "BYI 1.15.1 (relative density adjusted)", range = zl, col = hcl.colors(100, "viridis"), axes = FALSE)
dev.off(); cat("done 05\n")
