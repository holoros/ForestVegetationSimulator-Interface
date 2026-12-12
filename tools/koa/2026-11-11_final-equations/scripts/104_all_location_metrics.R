# 104_all_location_metrics.R  koa_byialt_20261212: R2 and RMSE over all 582 locations (nonforest zeros included) of the BYI forests under the 20 km blocked CV of script 98,
# from the out-of-fold predictions kept by the rerun of script 98. Aggregates only.
suppressMessages(library(data.table))
M <- readRDS(path.expand("~/restricted/koa_byialt_20261212/map98_oof_RESTRICTED.rds"))
S <- M[grepl("with zeros", tag), .(n = .N, r2_all = 1 - sum((y - pred)^2) / sum((y - mean(y))^2), rmse_all = sqrt(mean((y - pred)^2))), by = .(tag, rep)][
  , .(n = n[1], r2_all = mean(r2_all), r2_min = min(r2_all), r2_max = max(r2_all), rmse_all = mean(rmse_all)), by = tag]
print(S); fwrite(S, "104_all_location_metrics.csv"); cat("DONE\n")
