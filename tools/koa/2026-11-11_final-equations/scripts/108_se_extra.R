# 108_se_extra.R  Standard errors for the quantities reported outside Table 2: Eq. 1 curve shape (route-1 nls, duplicate rows removed),
# and the bootstrap SD of the tau 0.99 koa limiting line used for relative density in the BYI adjustment.
suppressMessages({library(data.table)})
L <- readLines("~/jobs/koa_byi2_20261101/v2/01_index.R"); env <- new.env()
eval(parse(text = L[1:6]), envir = env); env$O <- tempdir(); eval(parse(text = L[7]), envir = env); env$a <- env$a[!duplicated(env$a), ]
eval(parse(text = L[8:12]), envir = env)
print(coef(summary(env$sh))[, 1:2])
b <- fread("~/jobs/koa_selfthin_qr_20260927/out/bootstrap_coefs.csv")[set == "ALL" & tau == 0.99]
cat("tau 0.99 line: bootstrap resamples", nrow(b), "SD b0", round(sd(b$b0), 3), "SD b1", round(sd(b$b1), 3), "\n")
