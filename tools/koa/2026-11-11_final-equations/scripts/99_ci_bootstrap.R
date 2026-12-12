# 99_ci_bootstrap.R  koa_byialt_20261212: 95% intervals for the comparison of site terms (requested by Aaron, 12 Dec 2026, after the rule-based test).
# Growth (97, 97b): paired installation-cluster bootstrap, installations resampled within their majority-origin stratum, of held-out RMSE and its % change against BYI, pooled and by origin, and the share of resamples
# in which each alternative meets the adoption rule. Map (98, 97a): paired 20 km block bootstrap within each of the 10 block placements, pooled over
# placements, for the forested-plot Spearman correlation and R2. Reads held-out predictions kept on the server; writes aggregates only.
suppressMessages(library(data.table)); set.seed(20261212); B <- 2000; Bm <- 200
O <- path.expand("~/restricted/koa_byialt_20261212")
pc <- function(x) quantile(x, c(.025, .975), na.rm = TRUE)
grow <- function(P, part) {
  A <- rbindlist(lapply(names(P), function(m) P[[m]][, .(model = m, ins, planted, e2 = (obs - pred)^2)]))
  G <- A[, .(sse = sum(e2), n = .N), by = .(model, ins, planted)]
  ins <- sort(unique(G$ins)); mods <- unique(G$model); ni <- length(ins)
  arr <- function(o) { Z <- G[if (is.null(o)) TRUE else planted == o, .(sse = sum(sse), n = sum(n)), by = .(model, ins)]
    S <- matrix(0, length(mods), ni, dimnames = list(mods, ins)); N <- S; S[cbind(match(Z$model, mods), match(Z$ins, ins))] <- Z$sse; N[cbind(match(Z$model, mods), match(Z$ins, ins))] <- Z$n; list(S = S, N = N) }
  L <- list(all = arr(NULL), nat = arr(0), pl = arr(1))
  pp <- G[model == 'byi', .(p = sum(n * planted) / sum(n)), by = ins]; insv <- ins; st <- as.integer(pp$p[match(insv, pp$ins)] >= 0.5)   # stratum: majority origin of each installation
  W <- matrix(0, B, ni); for (b in 1:B) for (s in 0:1) { k <- which(st == s); if (length(k)) { d <- tabulate(sample.int(length(k), length(k), replace = TRUE), length(k)); W[b, k] <- d } }
  cat(part, ": installations", ni, "(majority natural origin", sum(st == 0), "), resampled within origin stratum\n")
  rm_ <- lapply(L, function(x) sqrt((W %*% t(x$S)) / (W %*% t(x$N))))   # B x models
  pt <- lapply(L, function(x) sqrt(rowSums(x$S) / rowSums(x$N)))
  out <- rbindlist(lapply(mods, function(m) {
    d <- lapply(names(L), function(k) 100 * (rm_[[k]][, m] / rm_[[k]][, "byi"] - 1)); names(d) <- names(L)
    ok <- d$all <= -1 & d$nat <= 0 & d$pl <= 0
    data.table(part = part, model = m, rmse = pt$all[[m]], rmse_lo = pc(rm_$all[, m])[[1]], rmse_hi = pc(rm_$all[, m])[[2]],
      pct = 100 * (pt$all[[m]] / pt$all[["byi"]] - 1), pct_lo = pc(d$all)[[1]], pct_hi = pc(d$all)[[2]],
      pct_nat = 100 * (pt$nat[[m]] / pt$nat[["byi"]] - 1), nat_lo = pc(d$nat)[[1]], nat_hi = pc(d$nat)[[2]],
      pct_pl = 100 * (pt$pl[[m]] / pt$pl[["byi"]] - 1), pl_lo = pc(d$pl)[[1]], pl_hi = pc(d$pl)[[2]],
      p_rule = if (m == "byi") NA_real_ else mean(ok, na.rm = TRUE), installations = ni,
      inst_nat = sum(colSums(L$nat$N) > 0) / length(mods) * length(mods) / length(mods)) }))
  out[, inst_nat := sum(colSums(L$nat$N) > 0)][]
}
PA <- readRDS(file.path(O, "pred97_RESTRICTED.rds"))
PB0 <- readRDS(file.path(O, "pred97b_RESTRICTED.rds")); PB <- split(PB0[, .(model, ins, planted, obs, pred)], by = "model", keep.by = FALSE)
R <- rbind(grow(PA, "A all intervals"), grow(PB, "B later intervals"))
print(R[, .(part, model, rmse = round(rmse, 3), ci = sprintf("%.3f to %.3f", rmse_lo, rmse_hi), pct = sprintf("%+.1f (%+.1f to %+.1f)", pct, pct_lo, pct_hi),
  nat = sprintf("%+.1f (%+.1f to %+.1f)", pct_nat, nat_lo, nat_hi), pl = sprintf("%+.1f (%+.1f to %+.1f)", pct_pl, pl_lo, pl_hi), p_rule = round(p_rule, 3), installations, inst_nat)])
fwrite(R, "99_growth_ci.csv")
## map
mapci <- function(M, pairs) {
  M[, i := seq_len(.N), by = .(tag, rep)]
  bs <- function(dd) { ub <- unique(dd$block); res <- matrix(NA, Bm, 2)
    for (b in 1:Bm) { s <- sample(ub, length(ub), replace = TRUE); k <- unlist(lapply(s, function(z) which(dd$block == z))); x <- dd[k][y > 0]
      res[b, ] <- c(cor(x$y, x$pred, method = "spearman"), 1 - sum((x$y - x$pred)^2) / sum((x$y - mean(x$y))^2)) }; res }
  one <- rbindlist(lapply(unique(M$tag), function(tg) { z <- rbindlist(lapply(1:10, function(r) { set.seed(r); x <- bs(M[tag == tg & rep == r]); data.table(rho = x[, 1], r2 = x[, 2]) }))
    pt <- M[tag == tg & y > 0, .(rho = cor(y, pred, method = "spearman"), r2 = 1 - sum((y - pred)^2) / sum((y - mean(y))^2)), by = rep]
    data.table(tag = tg, rho = mean(pt$rho), rho_lo = pc(z$rho)[[1]], rho_hi = pc(z$rho)[[2]], r2 = mean(pt$r2), r2_lo = pc(z$r2)[[1]], r2_hi = pc(z$r2)[[2]]) }))
  dif <- rbindlist(lapply(pairs, function(pp) { z <- unlist(lapply(1:10, function(r) { a <- M[tag == pp[1] & rep == r]; b2 <- M[tag == pp[2] & rep == r]; stopifnot(identical(a$y, b2$y), identical(a$block, b2$block))
      ub <- unique(a$block); set.seed(100 + r); sapply(1:Bm, function(b) { s <- sample(ub, length(ub), replace = TRUE); k <- unlist(lapply(s, function(q) which(a$block == q))); f <- a$y[k] > 0
        cor(b2$y[k][f], b2$pred[k][f], method = "spearman") - cor(a$y[k][f], a$pred[k][f], method = "spearman") }) }))
    pt <- mean(sapply(1:10, function(r) { a <- M[tag == pp[1] & rep == r & y > 0]; b2 <- M[tag == pp[2] & rep == r & y > 0]; cor(b2$y, b2$pred, method = "spearman") - cor(a$y, a$pred, method = "spearman") }))
    data.table(tag = paste(pp[2], "minus", pp[1]), rho = pt, rho_lo = pc(z)[[1]], rho_hi = pc(z)[[2]]) }))
  rbind(one, dif, fill = TRUE) }
M98 <- readRDS(file.path(O, "map98_oof_RESTRICTED.rds"))
C98 <- mapci(M98, list(c("Kona with zeros", "Kona+terrain with zeros"), c("Kona forest only", "Kona+terrain forest only"), c("statewide with zeros", "statewide+terrain with zeros"), c("statewide forest only", "statewide+terrain forest only")))
M97a <- readRDS(file.path(O, "map97a_oof_RESTRICTED.rds")); C97a <- mapci(M97a, list())
MC <- rbind(C98, C97a, fill = TRUE); print(MC[, lapply(.SD, function(v) if (is.numeric(v)) round(v, 3) else v)]); fwrite(MC, "99_map_ci.csv"); cat("DONE\n")
