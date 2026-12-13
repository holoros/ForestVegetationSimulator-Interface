suppressMessages({library(terra)}); terraOptions(progress = 0); setwd("~/jobs/koa_byimap_20261212")
M <- rast("out/BYI_1151.tif"); kona <- vect("Koa.shp"); crs(kona) <- "EPSG:4269"; kp <- project(kona, M)
M2 <- crop(M, ext(kp) + 0.05); E <- rasterize(as.lines(kp), M2, touches = TRUE)
m <- as.matrix(M2, wide = TRUE); e <- as.matrix(E, wide = TRUE); e[is.na(e)] <- 0
d <- abs(m[, -1] - m[, -ncol(m)]); ee <- (e[, -1] + e[, -ncol(e)]) > 0
cat("mean |adjacent difference| across the Kona edge", round(mean(d[ee], na.rm = TRUE), 2), "elsewhere in the window", round(mean(d[!ee], na.rm = TRUE), 2), "| p95 edge", round(quantile(d[ee], .95, na.rm = TRUE), 1), "elsewhere", round(quantile(d[!ee], .95, na.rm = TRUE), 1), "\n")
