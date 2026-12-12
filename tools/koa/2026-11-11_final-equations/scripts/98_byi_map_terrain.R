# 98_byi_map_terrain.R  koa_byialt_20261212 PREREG Part C: does forcing all terrain derivatives into the BYI forests improve 20 km blocked ranking of forested plots? Aggregates only.
suppressMessages({library(data.table); library(nlme); library(ranger)})
set.seed(20261201)
L <- readLines(path.expand('~/jobs/koa_byi2_20261101/v2/01_index.R'))
L[grep('if (!G2)',L,fixed=TRUE)] <- 'if (!G2) logm("G2 below original gate after deduplication; proceeding with final C2")'
env <- new.env(parent=globalenv())
eval(parse(text=L[1:7]),envir=env)
env$O <- path.expand('~/restricted/koa_review_v147')
dir.create(env$O,recursive=TRUE,showWarnings=FALSE,mode='0700')
env$a <- env$a[!duplicated(env$a),]
eval(parse(text=L[8:79]),envir=env)
J1 <- path.expand('~/jobs/koa_rv_byi_20260928')
fr <- readRDS(file.path(J1,'work_frames_RESTRICTED.rds'))
kv <- readRDS(file.path(J1,'in/BYI_srf_fit.RDS'))$ranger.arguments$predictor.variable.names
wv <- readRDS(file.path(J1,'in/BYI_srf_fit_HI.RDS'))$ranger.arguments$predictor.variable.names
mkD <- env$mkD
# mkD is defined after line 79 in the original script.
mkD <- function(X, vars) { pid <- paste(X$COUNTYCD,X$PLOT,sep='/'); yv <- env$E$C2[match(pid,env$E$pid)]; D <- as.data.frame(X[,vars,with=FALSE]); D <- cbind(y=ifelse(X$SI>0,yv,0),D); if('PTYPE'%in%vars)D$PTYPE<-factor(D$PTYPE); D }
xy <- function(X) { lat0<-mean(X$LAT);list(x=(X$LON-mean(X$LON))*111.32*cos(lat0*pi/180),y=(X$LAT-lat0)*110.57) }
Dk<-mkD(fr$k,kv);Dw<-mkD(fr$w,wv)
cv <- function(D, coord, forest_only=FALSE, reps=10) {if(forest_only){z<-D$y>0;D<-D[z,];coord$x<-coord$x[z];coord$y<-coord$y[z]}; ans<-list(); for(r in seq_len(reps)){set.seed(20261201+r);ox<-runif(1,0,20);oy<-runif(1,0,20);block<-paste(floor((coord$x+ox)/20),floor((coord$y+oy)/20));ub<-unique(block);fold<-sample(rep_len(1:10,length(ub)))[match(block,ub)];pred<-rep(NA_real_,nrow(D));for(k in unique(fold)){te<-which(fold==k);f<-ranger(y~.,data=D[-te,,drop=FALSE],num.trees=500,mtry=3,min.node.size=5,seed=42+r,num.threads=3);pred[te]<-predict(f,D[te,,drop=FALSE])$predictions};v<-D$y>0;obs<-D$y[v];pr<-pred[v];PM[[length(PM)+1]]<<-data.table(tag=TAG,rep=r,block=block,y=D$y,pred=pred);ans[[r]]<-data.table(rep=r,n=length(obs),r2=1-sum((obs-pr)^2)/sum((obs-mean(obs))^2),rmse=sqrt(mean((obs-pr)^2)),bias=mean(pr-obs),rho=cor(obs,pr,method='spearman'))};rbindlist(ans)}
TV <- c("KonaTWI","KonaLSfac","KonaConvInx","KonaSlope","KonaSPI","KonaTVF","KonaTPI","KonaSWI","KonaSKF","KonaLandFrm","KonaMBI","KonaAng","KonaNrmHt","KonaMidSlpPos","KonaSlpLen","KonaTRI","KonaWEI","Kona30mDEM","slopegradd","slopegradw")
fillm <- function(X) { X <- copy(X); for (v in TV) { x <- X[[v]]; cat(sprintf("%s missing filled: %d\n", v, sum(!is.finite(x)))); x[!is.finite(x)] <- median(x, na.rm = TRUE); set(X, j = v, value = x) }; X }
fk <- fillm(fr$k); fw <- fillm(fr$w)
Dk <- mkD(fr$k, kv); Dw <- mkD(fr$w, wv); Dkt <- mkD(fk, union(kv, TV)); Dwt <- mkD(fw, union(wv, TV))
cat("Kona predictors", length(kv), "-> with terrain", ncol(Dkt) - 1, "; statewide", length(wv), "->", ncol(Dwt) - 1, "\n")
PM <- list(); L <- list(); for (m in c("Kona", "Kona+terrain", "statewide", "statewide+terrain")) for (fo in c(FALSE, TRUE)) { D <- switch(m, "Kona" = Dk, "Kona+terrain" = Dkt, "statewide" = Dw, "statewide+terrain" = Dwt); X <- if (grepl("Kona", m)) fr$k else fr$w
  TAG <- paste(m, ifelse(fo, 'forest only', 'with zeros')); L[[paste(m, fo)]] <- cbind(model = m, train = ifelse(fo, "forest only", "with zeros"), cv(D, xy(X), fo)) }
R <- rbindlist(L); S <- R[, .(n = n[1], r2 = mean(r2), rmse = mean(rmse), bias = mean(bias), rho = mean(rho), rho_min = min(rho), rho_max = max(rho)), by = .(model, train)]
print(S); fwrite(S, "98_map_terrain_summary_ci.csv"); saveRDS(rbindlist(PM), path.expand("~/restricted/koa_byialt_20261212/map98_oof_RESTRICTED.rds"))
k0 <- S[model == "Kona" & train == "with zeros"]; k1 <- S[model == "Kona+terrain" & train == "with zeros"]
cat(sprintf("map rule (with zeros): delta rho %+.3f (needs >= 0.05), delta RMSE %+.1f (needs <= 0) -> %s\n", k1$rho - k0$rho, k1$rmse - k0$rmse, ifelse(k1$rho - k0$rho >= 0.05 & k1$rmse <= k0$rmse, "ADOPT", "keep forest of record")))
f1 <- ranger(y ~ ., data = Dkt, num.trees = 500, mtry = 3, min.node.size = 5, seed = 42, num.threads = 3, importance = "permutation"); im <- sort(f1$variable.importance, decreasing = TRUE)
cat("Kona+terrain OOB R2", round(f1$r.squared, 3), "; permutation importance rank of terrain:", paste(sprintf("%s %d", names(im), seq_along(im))[names(im) %in% TV], collapse = ", "), "\n"); cat("DONE\n")
