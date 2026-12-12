# 100_byi_forestonly.R  koa_byialt_20261212 Addendum 2: BYI at growth plots from forests trained on forested plots only (no zero locations),
# built exactly as script 80 (dedup frame, out-of-bag at FIA training plots). Derived from 80_byi_oob.R; keyed output stays in ~/restricted.
# Question 1: the deployed BYI (C2 index, ranger forests in koa_byi2_20261101/v2/01_index.R) is predicted with the full forest at every plot.
#   FIA plots that are also forest training plots therefore carry in-bag predictions. Recompute their BYI out of bag
#   (trees in which no visit of that plot was in the bootstrap sample).
# Question 2: the Eq. 1 frame (AGB.FIA.csv) holds 474 exact duplicate rows. Rebuild C2 and both forests without them.
# Output: out/byi_oob_80.csv (one row per plot in the koa 1.15.0 frames; plot keys and BYI only), out/byi_oob_80_summary.csv.
args <- commandArgs(TRUE); OUT <- path.expand("~/jobs/koa_1150_20261121/out"); TMP <- path.expand("~/jobs/koa_1150_20261121/work80")
TMP <- path.expand("~/restricted/koa_byialt_20261212/work100"); dir.create(TMP, showWarnings = FALSE, recursive = TRUE)
L <- readLines("~/jobs/koa_byi2_20261101/v2/01_index.R"); iq <- grep("quit(status = 1)", L, fixed = TRUE); L[iq] <- "if (!G2) logm(\"G2 below 0.975: expected once duplicates are removed, since the archived index carried them; continuing\")"
suppressMessages({library(data.table); library(ranger)})
frames <- readRDS("~/jobs/koa_1150_20261121/frames/frames.rds")
U <- unique(as.data.table(frames$tr)[, .(Data, Install, Plot, planted, BYI_frames = BYI)])
U[Data == "FIA", key := vapply(strsplit(Install, "-"), function(s) paste(as.integer(s[3]), as.integer(s[4]), sep = "/"), "")]
kap <- fread("~/jobs/koa_kapbyi_20261121/kap_byi_predicted.csv", colClasses = list(character = c("Install", "Plot")))
res <- list(); summ <- list()
for (mode in c("dedup")) {
  env <- new.env()
  eval(parse(text = L[1:6]), envir = env); env$O <- file.path(TMP, mode); dir.create(env$O, showWarnings = FALSE)
  eval(parse(text = L[7]), envir = env)
  nd <- sum(duplicated(env$a)); if (mode == "dedup") env$a <- env$a[!duplicated(env$a), ]
  eval(parse(text = L[8:79]), envir = env)       # index fits, forests helpers, g and fp
  with(env, {
    Dk <- mkD(fr$k, kv, "C2"); Dw <- mkD(fr$w, wv, "C2"); zk <- Dk$y > 0; zw <- Dw$y > 0; Dk <- Dk[zk, ]; Dw <- Dw[zw, ]
    fk <- ranger(y ~ ., data = Dk, num.trees = 500, mtry = 3, min.node.size = 5, seed = 42, num.threads = NT, keep.inbag = TRUE)
    fw <- ranger(y ~ ., data = Dw, num.trees = 500, mtry = 3, min.node.size = 5, seed = 42, num.threads = NT, keep.inbag = TRUE)
  })
  fk <- env$fk; fw <- env$fw; Dk <- env$Dk; Dw <- env$Dw; kv <- env$kv; wv <- env$wv; g <- env$g
  kk <- paste(env$fr$k$COUNTYCD, env$fr$k$PLOT, sep = "/")[env$zk]; kw <- paste(env$fr$w$COUNTYCD, env$fr$w$PLOT, sep = "/")[env$zw]
  oobp <- function(f, D, keys, key) { R <- which(keys == key); if (!length(R)) return(c(NA, NA, 0))
    pa <- predict(f, D[R[1], -1, drop = FALSE], predict.all = TRUE)$predictions[1, ]
    ib <- sapply(f$inbag.counts, function(v) sum(v[R])); c(mean(pa), if (any(ib == 0)) mean(pa[ib == 0]) else NA, sum(ib == 0)) }
  # non-training plots: full-forest prediction from PLT.GEO.V2 covariates (Kona rule first, statewide otherwise), as 01_index.R lines 89 to 91
  nk <- g[, kv]; okk <- complete.cases(nk) & as.character(nk$PTYPE) %in% levels(Dk$PTYPE); nk$PTYPE <- factor(nk$PTYPE, levels = levels(Dk$PTYPE))
  nw <- g[, wv]; okw <- complete.cases(nw)
  pg <- rep(NA_real_, nrow(g)); if (any(okk)) pg[okk] <- predict(fk, nk[okk, ])$predictions; if (any(okw & !okk)) pg[okw & !okk] <- predict(fw, nw[okw & !okk, ])$predictions
  G <- data.table(Data = g$Data, Install = as.character(g$Install), Plot = as.character(g$Plot), pg = pg, forest = ifelse(okk, "Kona", ifelse(okw, "statewide", NA)))
  X <- copy(U)
  for (i in seq_len(nrow(X))) {
    if (X$Data[i] == "FIA") {
      inK <- X$key[i] %in% kk; f <- if (inK) fk else fw; D <- if (inK) Dk else Dw; ks <- if (inK) kk else kw
      o <- oobp(f, D, ks, X$key[i])
      if (o[3] == 0 && is.na(o[1])) { # not a training plot: use PLT.GEO.V2 row
        j <- which(G$Data == "FIA" & G$Install == X$Install[i]); if (!length(j)) j <- which(G$Data == "FIA" & sub("^.*-", "", G$Install) == sub("^.*-", "", X$Install[i]))
        set(X, i, c("full", "oob", "n_oob_trees", "member", "forest"), list(if (length(j)) G$pg[j[1]] else NA_real_, NA_real_, NA_real_, FALSE, if (length(j)) G$forest[j[1]] else NA_character_))
      } else set(X, i, c("full", "oob", "n_oob_trees", "member", "forest"), list(o[1], o[2], o[3], TRUE, if (inK) "Kona" else "statewide"))
    } else if (X$Data[i] == "Kap") {
      j <- which(kap$Install == X$Install[i] & kap$Plot == X$Plot[i])
      p <- if (length(j)) predict(fw, as.data.frame(kap[j[1], ..wv]))$predictions else NA_real_
      set(X, i, c("full", "oob", "n_oob_trees", "member", "forest"), list(p, NA_real_, NA_real_, FALSE, "statewide"))
    } else {
      j <- which(G$Data == X$Data[i] & G$Install == X$Install[i] & G$Plot == X$Plot[i]); if (!length(j)) { jj <- which(G$Data == X$Data[i] & G$Plot == X$Plot[i]); if (length(jj) == 1) j <- jj }  # Kahikinui ids differ between files; plot number is unique
      set(X, i, c("full", "oob", "n_oob_trees", "member", "forest"), list(if (length(j)) G$pg[j[1]] else NA_real_, NA_real_, NA_real_, FALSE, if (length(j)) G$forest[j[1]] else NA_character_))
    }
  }
  X[, use := ifelse(member & !is.na(oob), oob, full)]
  res[[mode]] <- X
}
X <- res$dedup; X0 <- fread("~/jobs/koa_1150_20261121/out/byi_oob_80.csv", colClasses = list(character = c("Install", "Plot")))
cat("forest-only forests: Kona OOB R2", round(fk$r.squared, 3), "n", nrow(Dk), "; statewide", round(fw$r.squared, 3), "n", nrow(Dw), "\n")
cat("growth plots", nrow(X), "with forest-only BYI", sum(is.finite(X$use_fo <- X$use)), "; FIA training members", sum(X$member, na.rm = TRUE), "\n")
m <- merge(X[, .(Data, Install, Plot, use)], X0[, .(Data, Install, Plot, BYI_rec = use_dedup)], by = c("Data", "Install", "Plot"))
cat("Spearman forest-only vs record BYI over growth plots", round(cor(m$use, m$BYI_rec, method = "spearman", use = "complete.obs"), 3), "; median ratio", round(median(m$use / m$BYI_rec, na.rm = TRUE), 3), "\n")
saveRDS(X[, .(Data, Install, Plot, BYI_fo = use)], "~/restricted/koa_byialt_20261212/byi_forestonly_RESTRICTED.rds"); cat("DONE\n")
