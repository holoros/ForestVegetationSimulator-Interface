# 01_forests.R  Rebuild the koa 1.15.1 BYI forests (C2 index, duplicate Eq. 1 rows removed) exactly as 80_byi_oob.R mode "dedup",
# and save them server side for mapping. Training covariates come from the restricted work frames; nothing plot-level is printed.
suppressMessages({library(data.table); library(ranger)})
R <- path.expand("~/restricted/koa_byimap_20261212"); TMP <- file.path(R, "work01"); dir.create(TMP, showWarnings = FALSE)
L <- readLines("~/jobs/koa_byi2_20261101/v2/01_index.R"); iq <- grep("quit(status = 1)", L, fixed = TRUE); L[iq] <- "if (!G2) logm(\"G2 below 0.975 after dedup, as in 80_byi_oob.R; continuing\")"
env <- new.env()
eval(parse(text = L[1:6]), envir = env); env$O <- TMP
eval(parse(text = L[7]), envir = env)
nd <- sum(duplicated(env$a)); env$a <- env$a[!duplicated(env$a), ]
eval(parse(text = L[8:79]), envir = env)
with(env, {
  Dk <- mkD(fr$k, kv, "C2"); Dw <- mkD(fr$w, wv, "C2")
  fk <- ranger(y ~ ., data = Dk, num.trees = 500, mtry = 3, min.node.size = 5, seed = 42, num.threads = NT)
  fw <- ranger(y ~ ., data = Dw, num.trees = 500, mtry = 3, min.node.size = 5, seed = 42, num.threads = NT)
})
cat("dup rows removed", nd, "| Kona n", nrow(env$Dk), "OOB R2", round(env$fk$r.squared, 3), "| statewide n", nrow(env$Dw), "OOB R2", round(env$fw$r.squared, 3), "\n")
## reproduction check against byi_oob_80.csv (full-forest predictions, dedup) at non-FIA growth plots
g <- env$g; kv <- env$kv; wv <- env$wv; Dk <- env$Dk
nk <- g[, kv]; okk <- complete.cases(nk) & as.character(nk$PTYPE) %in% levels(Dk$PTYPE); nk$PTYPE <- factor(nk$PTYPE, levels = levels(Dk$PTYPE))
nw <- g[, wv]; okw <- complete.cases(nw)
pg <- rep(NA_real_, nrow(g)); pg[okk] <- predict(env$fk, nk[okk, ])$predictions; pg[okw & !okk] <- predict(env$fw, nw[okw & !okk, ])$predictions
G <- data.table(Data = g$Data, Install = as.character(g$Install), Plot = as.character(g$Plot), pg = pg)
Z <- fread("~/jobs/koa_1150_20261121/out/byi_oob_80.csv", colClasses = list(character = c("Install", "Plot")))
M <- merge(Z[Data != "FIA" & Data != "Kap", .(Data, Install, Plot, full_dedup)], G, by = c("Data", "Install", "Plot"))
cat("reproduction at", M[!is.na(pg) & !is.na(full_dedup), .N], "non-FIA growth plots: max |diff|", signif(M[, max(abs(pg - full_dedup), na.rm = TRUE)], 3), "\n")
saveRDS(list(fk = env$fk, fw = env$fw, kv = kv, wv = wv, ptype_levels = levels(Dk$PTYPE)), file.path(R, "forests_1151_RESTRICTED.rds"))
cat("done 01\n")
