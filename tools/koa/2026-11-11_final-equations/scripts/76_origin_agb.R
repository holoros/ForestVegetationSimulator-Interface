# 76_origin_agb.R  (mai = biomass gained since the starting state divided by years since the start, so natural and planted starts are comparable)   MAI and PAI by origin and BYI for the TropHTIRC summary. Same equations, starting lists and Chave AGB as 72_workbook_1150.R.
src <- readLines("scripts/72_workbook_1150.R"); i <- grep("^# ---- \\(6\\) workbook grid", src)
eval(parse(text = src[1:(i - 1)]))   # preamble: fits, simx, onedraw, pick, getL
library(parallel); ND2 <- as.integer(Sys.getenv("KOA_NDRAW2", "150")); NC <- as.integer(Sys.getenv("KOA_CORES", "6")); YRS <- 100
chave <- function(QMD, HT, TPH, rho = 0.55) 0.0673 * (rho * QMD^2 * HT)^0.976 * TPH / 1000
agb_of <- function(z) chave(z[, "QMD"], z[, "HT"], z[, "TPH"])
Lp <- getL(1); Ln <- getL(0); cat("natural list trees", nrow(Ln), "QMD", round(sqrt(sum(Ln$DBH^2 * Ln$EXPF_c) / sum(Ln$EXPF_c)), 1), "TPH", round(sum(Ln$EXPF_c)), "\n")
q0 <- sqrt(sum(Lp$DBH^2 * Lp$EXPF_c) / sum(Lp$EXPF_c)); d0 <- Lp$DBH * 7.24 / q0
sc <- rbind(data.table(origin = "Natural", byi = c(170, 317, 400), pl = 0), data.table(origin = "Planted", byi = c(116, 159, 308), pl = 1))
# planted check against the workbook (Good, 494 stems ha-1 = 200 per acre, BYI 340, central)
sm <- s1p(bs, log(340), 1); zc <- simx(d0, kh3(d0, 340), Lp$EXPF_c * 200 * 2.471054 / sum(Lp$EXPF_c), 340, 1, 199, sm); cat("CHECK planted Good 200/ac AGB years 10,20,40:", round(agb_of(zc)[c(11, 21, 41)], 1), "\n")
res <- list()
for (r in seq_len(nrow(sc))) { s <- sc[r]; L <- if (s$pl == 1) { data.table(DBH = d0, HT = kh3(d0, s$byi), EXPF_c = Lp$EXPF_c) } else Ln
  smc <- s1p(bs, log(s$byi), s$pl); ex0 <- L$EXPF_c; if (s$pl == 1) ex0 <- L$EXPF_c * 494 / sum(L$EXPF_c)
  pt <- simx(L$DBH, L$HT, ex0, s$byi, s$pl, YRS, smc, ing = IG(s$pl)); A0 <- agb_of(pt)
  dr <- mclapply(seq_len(ND2), function(k) agb_of(onedraw(L$DBH, L$HT, ex0, s$byi, s$pl, YRS, TRUE)), mc.cores = NC); M <- do.call(cbind, dr)
  yrs <- 0:YRS; mai <- function(a) (a - a[1]) / pmax(yrs, 1); pai <- function(a) c(NA, diff(a))
  Mm <- apply(M, 2, mai); Pm <- apply(M, 2, pai)
  res[[r]] <- data.table(origin = s$origin, byi = s$byi, year = yrs, tph0 = sum(ex0), agb = A0, mai = mai(A0), pai = pai(A0), agb_lo = apply(M, 1, quantile, .05), agb_hi = apply(M, 1, quantile, .95), mai_lo = apply(Mm, 1, quantile, .05), mai_hi = apply(Mm, 1, quantile, .95), pai_lo = apply(Pm, 1, quantile, .05, na.rm = TRUE), pai_hi = apply(Pm, 1, quantile, .95, na.rm = TRUE), ndraw = ND2)
  cat(s$origin, s$byi, "done\n") }
out <- rbindlist(res); fwrite(out, "out/origin/origin_agb_76.csv"); cat("76 done\n")
