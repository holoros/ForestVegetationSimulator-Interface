# 109_data_summary.R  Summary statistics of the koa data by source for Table 1 and Table S2: records (live trees with DBH > 0),
# installations, and mean, SD, minimum and maximum of DBH, height (records with a height), stand basal area of the record's plot visit,
# and record-weighted BYI of koa 1.15.1 (byi_oob_80.csv; Kualoa plots predicted by the statewide forest of 01_forests.R).
suppressMessages({library(data.table); library(DBI); library(RSQLite); library(ranger)})
con <- dbConnect(SQLite(), "~/jobs/koa_1150_20261121/in/koa.sqlite")
tr <- as.data.table(dbGetQuery(con, "select Data, Install, Plot, DBH, HT, BAPH, Status from tree")); dbDisconnect(con)
l <- tr[Status == "live" & DBH > 0]; l[, `:=`(Install = as.character(Install), Plot = as.character(Plot))]
dead <- tr[, .(dead_pct = round(100 * mean(Status != "live"), 1)), by = Data]
B <- fread("~/jobs/koa_1150_20261121/out/byi_oob_80.csv", colClasses = list(character = c("Install", "Plot")))
l <- merge(l, B[, .(Data, Install, Plot, BYI = BYI_v142)], by = c("Data", "Install", "Plot"), all.x = TRUE)
F <- readRDS("~/restricted/koa_byimap_20261212/forests_1151_RESTRICTED.rds")
g <- as.data.frame(fread("~/jobs/koa_v104_20261030/inputs/PLT.GEO.V2_v102.csv")); k <- which(g$Data == "Kualoa"); nw <- g[k, F$wv]; ok <- complete.cases(nw)
kb <- rep(NA_real_, length(k)); kb[ok] <- predict(F$fw, nw[ok, , drop = FALSE])$predictions
l[Data == "Kualoa", BYI := kb[match(Plot, as.character(g$Plot[k]))]]
l[Data == "Kualoa", BAPH := NA_real_]   # single-tree plots carry no stand basal area
st <- function(x) { x <- x[!is.na(x)]; c(n = length(x), mean = mean(x), sd = sd(x), min = min(x), max = max(x)) }
one <- function(d, who) { r <- data.table(source = who, records = nrow(d), installations = uniqueN(d$Install))
  for (v in c("DBH", "HT", "BAPH", "BYI")) { s <- st(d[[v]]); r[, paste0(v, c("_n", "_mean", "_sd", "_min", "_max")) := as.list(round(s, 2))] }; r }
R <- rbindlist(c(lapply(sort(unique(l$Data)), function(s) one(l[Data == s], s)), list(one(l, "Total"))))
R <- merge(R, rbind(dead, data.table(Data = "Total", dead_pct = round(100 * tr[, mean(Status != "live")], 1))), by.x = "source", by.y = "Data", all.x = TRUE, sort = FALSE)
options(width = 250); print(R); fwrite(R, "out/109_data_summary.csv"); cat("done 109\n")
