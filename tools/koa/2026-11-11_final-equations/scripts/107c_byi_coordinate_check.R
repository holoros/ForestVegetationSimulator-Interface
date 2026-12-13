# 04_learning.R  Learning arm of the release test: does training at TRUE positions add skill over the public FUZZED positions?
# Covariates for both arms are extracted from the same public layers; folds are 20 km blocks cut at true positions, 5 repetitions, same seeds.
suppressMessages({library(terra); library(ranger); library(data.table)})
R <- path.expand("~/restricted/koa_byimap_20261212"); setwd("~/jobs/koa_byimap_20261212"); set.seed(20261212)
L <- readLines("~/jobs/koa_byi2_20261101/v2/01_index.R"); iq <- grep("quit(status = 1)", L, fixed = TRUE); L[iq] <- "invisible(NULL)"
env <- new.env(); eval(parse(text = L[1:6]), envir = env); env$O <- file.path(R, "work04"); dir.create(env$O, showWarnings = FALSE)
eval(parse(text = L[7]), envir = env); env$a <- env$a[!duplicated(env$a), ]; eval(parse(text = L[8:79]), envir = env)
F <- readRDS(file.path(R, "forests_1151_RESTRICTED.rds")); fr <- env$fr; E <- env$E
rain <- rast("contemporary_climatology_rainfall_mean_30yr_annual_statewide_1991-2020.tif"); temp <- rast("legacy_climatology_mean_air_temperature_mean_30yr_annual_statewide_1978-2007.tif")
gs <- project(vect("MapUnitPolygon_gSSURGO.shp"), "+proj=longlat +datum=WGS84"); geo <- project(vect("HIGeology_AgeRange.shp"), "+proj=longlat +datum=WGS84")
dem <- rast("Kona30mDEM.tif"); skf <- rast("KonaSKF.tif")
soilv <- c("aws025wta", "aws050wta", "aws0100wta", "aws0150wta", "WHC25", "WHC50", "WHC100", "WHC150", "AWS100")
hp <- unique(fread("~/jobs/koa_rv_byi_20260928/in/HI_PLOT.csv", select = c("COUNTYCD", "PLOT", "LAT", "LON"))[!is.na(LAT)], by = c("COUNTYCD", "PLOT")); hp[, key := paste(COUNTYCD, PLOT)]
covs <- function(lat, lon) { p <- vect(cbind(lon, lat), crs = "+proj=longlat +datum=WGS84")
  d <- data.frame(rain = extract(rain, p)[, 2], temp = extract(temp, p)[, 2], Kona30mDEM = extract(dem, p)[, 2], KonaSKF = extract(skf, p)[, 2])
  s <- extract(gs, p); for (v in soilv) d[[v]] <- s[[v]][match(seq_len(nrow(d)), s$id.y)]
  g <- extract(geo, p); d$PTYPE <- factor(as.character(g$PTYPE[match(seq_len(nrow(d)), g$id.y)]), levels = F$ptype_levels); d$GEO_YR <- g$AvgYear[match(seq_len(nrow(d)), g$id.y)]
  d }
met <- function(o, p) c(R2 = 1 - sum((o - p)^2) / sum((o - mean(o))^2), RMSE = sqrt(mean((o - p)^2)), bias = mean(p - o), slope = unname(coef(lm(p ~ o))[2]))
out <- list()
for (fm in c("k", "w")) {
  X <- fr[[fm]]; vars <- if (fm == "k") F$kv else F$wv
  pid <- paste(X$COUNTYCD, X$PLOT, sep = "/"); y <- ifelse(X$SI > 0, E$C2[match(pid, E$pid)], 0)
  fz <- hp[match(paste(X$COUNTYCD, X$PLOT), key)]; ok <- !is.na(fz$LAT) & !is.na(y)
  X <- X[ok]; y <- y[ok]; fz <- fz[ok]
  Ct <- covs(X$LAT, X$LON); Cf <- covs(fz$LAT, fz$LON)
  okc <- complete.cases(Ct[, vars]) & complete.cases(Cf[, vars]); Ct <- Ct[okc, vars]; Cf <- Cf[okc, vars]; y <- y[okc]; X <- X[okc]
  lat0 <- mean(X$LAT); cx <- (X$LON - mean(X$LON)) * 111.32 * cos(lat0 * pi / 180); cy <- (X$LAT - lat0) * 110.57
  for (r in 1:5) { ox <- runif(1, 0, 20); oy <- runif(1, 0, 20); blk <- paste(floor((cx + ox) / 20), floor((cy + oy) / 20)); ub <- unique(blk)
    fo <- sample(rep_len(1:10, length(ub)))[match(blk, ub)]
    for (arm in c("true", "fuzzed")) { C <- if (arm == "true") Ct else Cf; p <- numeric(length(y))
      for (f in unique(fo)) { te <- which(fo == f); D <- cbind(y = y[-te], C[-te, , drop = FALSE])
        m <- ranger(y ~ ., data = D, num.trees = 500, mtry = 3, min.node.size = 5, seed = 42 + r, num.threads = 8)
        p[te] <- predict(m, C[te, , drop = FALSE])$predictions }
      nz <- y > 0
      out[[length(out) + 1]] <- data.table(forest = if (fm == "k") "Kona" else "statewide", arm = arm, rep = r, n = sum(nz), t(met(y[nz], p[nz]))) } }
  cat(fm, "plots used", length(y), "forested", sum(y > 0), "\n") }
O <- rbindlist(out); fwrite(O, "out/04_learning_by_rep.csv")
S <- O[, .(n = n[1], R2 = sprintf("%.3f ± %.3f", mean(R2), sd(R2)), RMSE = sprintf("%.1f ± %.1f", mean(RMSE), sd(RMSE)), bias = sprintf("%.1f ± %.1f", mean(bias), sd(bias)), slope = sprintf("%.3f ± %.3f", mean(slope), sd(slope))), by = .(forest, arm)]
W <- dcast(O, forest + rep ~ arm, value.var = "R2"); Dd <- W[, .(dR2_true_minus_fuzzed = sprintf("%.3f ± %.3f", mean(true - fuzzed), sd(true - fuzzed))), by = forest]
print(S); print(Dd); fwrite(merge(S, Dd, by = "forest"), "out/04_learning_summary.csv")
cat("done 04\n")
