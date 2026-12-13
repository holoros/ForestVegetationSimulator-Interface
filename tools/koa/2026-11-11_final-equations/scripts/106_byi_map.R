# 02_map.R  Map the koa 1.15.1 BYI (C2, relative-density adjusted) with the forests of 01_forests.R, on the grid of the archived BYI_all.tif.
# Rule as at the growth plots: Kona forest where its predictors are complete and the parent type was in training, statewide forest elsewhere.
# Kona window at 30 m on the Kona DEM grid; statewide at the rainfall grid, resampled bilinear to 30 m, as the archived surface was built.
suppressMessages({library(terra); library(ranger); library(data.table)})
terraOptions(memfrac = 0.5, progress = 0)
R <- path.expand("~/restricted/koa_byimap_20261212"); setwd("~/jobs/koa_byimap_20261212")
F <- readRDS(file.path(R, "forests_1151_RESTRICTED.rds")); NT <- 12
rain <- rast("contemporary_climatology_rainfall_mean_30yr_annual_statewide_1991-2020.tif"); temp <- rast("legacy_climatology_mean_air_temperature_mean_30yr_annual_statewide_1978-2007.tif")
gs <- project(vect("MapUnitPolygon_gSSURGO.shp"), "+proj=longlat +datum=WGS84"); geo <- project(vect("HIGeology_AgeRange.shp"), "+proj=longlat +datum=WGS84")
kona <- vect("Koa.shp"); crs(kona) <- "EPSG:4269"; HI <- vect("HI.shp")
soilv <- c("aws025wta", "aws050wta", "aws0100wta", "aws0150wta", "WHC25", "WHC50", "WHC100", "WHC150", "AWS100")
pred_chunks <- function(f, df, ok) { out <- rep(NA_real_, nrow(df)); idx <- which(ok); for (s in split(idx, ceiling(seq_along(idx) / 2e6))) out[s] <- predict(f, df[s, , drop = FALSE], num.threads = NT)$predictions; out }
## statewide surface on the rainfall grid
clim <- c(rain, temp); names(clim) <- c("rain", "temp")
S <- c(clim, rast(lapply(soilv, function(v) { r <- rasterize(gs, clim, field = v); names(r) <- v; r })))
dw <- as.data.frame(S[[F$wv]], na.rm = FALSE); okw <- complete.cases(dw)
W <- rast(clim[[1]]); values(W) <- pred_chunks(F$fw, dw, okw); names(W) <- "BYI"
cat("statewide cells predicted", sum(okw), "\n")
## Kona window at 30 m
dem <- rast("Kona30mDEM.tif"); skf <- rast("KonaSKF.tif"); names(dem) <- "Kona30mDEM"; names(skf) <- "KonaSKF"
K <- c(dem, skf, resample(clim, dem, method = "bilinear"))
geo$pcode <- match(as.character(geo$PTYPE), F$ptype_levels); pt <- rasterize(geo, dem, field = "pcode"); gy <- rasterize(geo, dem, field = "AvgYear"); names(gy) <- "GEO_YR"
K <- c(K, gy, rast(lapply(soilv, function(v) { r <- rasterize(gs, dem, field = v); names(r) <- v; r })))
dk <- as.data.frame(K, na.rm = FALSE)
pv <- values(pt)[, 1]; pv[!(pv %in% seq_along(F$ptype_levels))] <- NA; dk$PTYPE <- factor(F$ptype_levels[pv], levels = F$ptype_levels)
cat("parent type levels in training", length(F$ptype_levels), "| Kona-window cells with a known type", sum(!is.na(dk$PTYPE)), "\n")
okk <- complete.cases(dk[, F$kv]); okw2 <- !okk & complete.cases(dk[, F$wv])
pk <- pred_chunks(F$fk, dk[, F$kv], okk); pw <- pred_chunks(F$fw, dk[, F$wv], okw2); pk[okw2] <- pw[okw2]
KB <- rast(dem); values(KB) <- pk; names(KB) <- "BYI"
cat("Kona window cells: Kona forest", sum(okk), "statewide forest", sum(okw2), "\n")
## assemble on the archived 30 m grid, Kona polygon inserted, footprint of the archived surface
A <- rast("BYI_all.tif"); kp <- project(kona, A)
Wh <- resample(W, A, method = "bilinear"); Kx <- resample(KB, A, method = "near")
out <- cover(mask(Kx, kp), mask(Wh, kp, inverse = TRUE)); out <- mask(out, A); names(out) <- "BYI_1151"
writeRaster(out, file.path(R, "BYI_1151_RESTRICTED.tif"), overwrite = TRUE, gdal = c("COMPRESS=DEFLATE", "PREDICTOR=3"), datatype = "FLT4S")
v <- values(out, na.rm = TRUE); a <- values(A, na.rm = TRUE)
cat("BYI 1.15.1 map: cells", length(v), "quantiles 5/50/95", round(quantile(v, c(.05, .5, .95)), 1), "| archived surface", round(quantile(a, c(.05, .5, .95)), 1), "\n")
cat("done 02\n")
