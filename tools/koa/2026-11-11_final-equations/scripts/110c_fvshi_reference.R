# 110c_reference.R  The same 40 runs with the R reference implementation of koa 1.15.1 (koa_step_rdbyi.R), annual steps, no ingrowth
# (FVS-HI carries none), for parity with FVS-HI and the Bakuzis comparison.
suppressMessages(library(data.table)); setwd("~/jobs/koa_fvshi_bakuzis_20261212")
e <- new.env(); sys.source("koa_step_rdbyi.R", e); cf <- e$koa_read_coef("koa_rdbyi_equations.csv")
L <- fread("lists.csv"); S <- fread("stands.csv")
run1 <- function(p, byi, n0, years = 200) { l <- L[planted == p]; dbh <- l$DBH; ht <- l$HT; expf <- l$EXPF * n0 / sum(l$EXPF); sdm <- e$koa_sdimax(byi, p, cf); out <- vector("list", years + 1)
  for (y in 0:years) { s <- e$koa_stand(dbh, ht, expf); ba <- pi / 40000 * dbh^2
    out[[y + 1]] <- data.table(age = y, TPH = sum(expf), BAPH = sum(ba * expf), QMD = sqrt(sum(dbh^2 * expf) / sum(expf)), HT = sum(ht * ba * expf) / sum(ba * expf))
    if (y < years) { z <- e$koa_step(dbh, ht, expf, byi, p, cf, sdm, "E5"); dbh <- z$dbh; ht <- z$ht; expf <- z$expf } }
  rbindlist(out) }
R <- rbindlist(lapply(seq_len(nrow(S)), function(i) cbind(S[i], run1(S$planted[i], S$byi[i], S$n0[i]))))
R[, VOL := 0.40 * BAPH * HT]; fwrite(R, "traj_reference.csv"); cat("reference rows", nrow(R), "\n")
