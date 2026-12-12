# RUN - koa_byialt_20261212 (12 Dec 2026)
Order: 97a_alt_indices.R -> 97_alt_growth_test.R, 97b_growth_intercept.R, 98_byi_map_terrain.R (Rscript from this folder; R 4.x, data.table, nlme, ranger, glmnet 4.x from ~/R/glmnetlib).
97 and 97b inherit setwd("~/jobs/koa_1150_20261121") from the 22t setup; their result CSVs were written there in the run of record and moved here
unchanged; the scripts now write here directly (path edit only, after the run). PREREG.md was frozen before fitting (Addendum 1 and Deviation 1 logged in it).
Keyed index file: ~/restricted/koa_byialt_20261212/ (never deposited).

## Intervals (12 Dec 2026, evening; Aaron asked for confidence intervals on the held-out comparison)
Scripts 97a, 97, 97b and 98 were rerun from ci/ with two non-numerical edits: they now keep their held-out predictions in ~/restricted (pred97, pred97b,
map98_oof, map97a_oof) and write results under ci/. All four result tables were byte-identical to the run of record (97, 97b by the first nine columns,
98 and 97a whole), so the scripts here are the rerun versions and the logs are the rerun logs. 99_ci_bootstrap.R then gives paired installation bootstrap
intervals (2,000 resamples, installations resampled within their majority-origin stratum) for held-out RMSE and its % change against BYI, the share of
resamples meeting the adoption rule, and 20 km block bootstrap intervals (200 per block placement, pooled over 10 placements) for the map metrics.
The intervals were not part of the rule written beforehand and do not change it; they are reported beside it.

## Addendum 2 runs (12 Dec 2026, late evening)
100_byi_forestonly.R (BYI from forests trained on forested plots only, script 80 logic; keyed output in ~/restricted), 101_growth_forestonly.R (Eq. 5 with
that BYI, as script 97), 97c_growth_intercept_shrunk.R (empirical Bayes shrunken growth-plot BGI, as script 97b), 103_ci_addendum2.R (intervals as script 99).
Neither candidate met the rule.

## Script 104 (12 Dec 2026, night)
104_all_location_metrics.R gives R2 and RMSE over all 582 locations from the out-of-fold predictions of the script 98 rerun (cited in supplement v147 Section S2.2 and Table S6).
