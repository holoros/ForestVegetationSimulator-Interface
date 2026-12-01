# 88b_band_margin_v144.R  Width the nominal 90% Monte Carlo bands would need to hold 90% of held-out benchmark observations (aggregates only).
# Reads the held-out coverage draws of script 88 at the estimates of record (phi x 1, tau x 1). For each plot the distance of the observation from the band
# centre is expressed as a multiple of the half-width; the widening factor is the split-conformal 90% quantile of that multiple, ceiling((n + 1) 0.9) of n.
# The factor is also chosen without each installation fold and scored on the fold. An additive margin in the units of the variable is given beside it.
suppressMessages(library(data.table)); setwd("~/jobs/koa_1150_20261121"); C <- fread("out/open88_coverage_grid.csv")[cphi == 1 & ctau == 1]
C[, `:=`(m = ifelse(obs >= lo & obs <= hi, pmin(abs(obs - (lo + hi) / 2) / pmax((hi - lo) / 2, 1e-9), 1), abs(obs - (lo + hi) / 2) / pmax((hi - lo) / 2, 1e-9)), d = pmax(lo - obs, obs - hi, 0))]  # an observation on the band limit counts as inside, as in script 83a
cq <- function(x) sort(x)[min(length(x), ceiling((length(x) + 1) * 0.9))]
cv <- function(D, col) mean(unlist(lapply(sort(unique(D$fold)), function(k) D[fold == k][[col]] <= cq(D[fold != k][[col]]))))
one <- function(D, set) D[, .(set = set, plots = .N, coverage_nominal = round(mean(m <= 1), 3), factor = round(cq(m), 2), coverage_cv_factor = round(cv(.SD, "m"), 3), margin = signif(cq(d), 3), coverage_cv_margin = round(cv(.SD, "d"), 3), mean_width = signif(mean(hi - lo), 3)), by = .(site_dev, var)]
R <- rbind(one(C, "all"), one(C[planted == 1], "planted"), one(C[planted == 0], "natural"))[order(site_dev, var, set)]; print(R); fwrite(R, "out/open88b_band_margin.csv")
cat("share of misses below the band (observed under the 5th percentile), no site deviation:\n"); print(C[site_dev == FALSE & (obs < lo | obs > hi), .(misses = .N, below = sum(obs < lo), above = sum(obs > hi)), by = .(var, planted)][order(var, planted)])
cat("88b done\n")
