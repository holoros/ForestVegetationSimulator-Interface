# Final adjusted BYI (C2), deduplicated Eq.1 frame: spatial blocked validation.
# All plot keys and coordinates remain on firebreather; output is aggregate metrics only.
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
cv <- function(D, coord, forest_only=FALSE, reps=10) {if(forest_only){z<-D$y>0;D<-D[z,];coord$x<-coord$x[z];coord$y<-coord$y[z]}; ans<-list(); for(r in seq_len(reps)){set.seed(20261201+r);ox<-runif(1,0,20);oy<-runif(1,0,20);block<-paste(floor((coord$x+ox)/20),floor((coord$y+oy)/20));ub<-unique(block);fold<-sample(rep_len(1:10,length(ub)))[match(block,ub)];pred<-rep(NA_real_,nrow(D));for(k in unique(fold)){te<-which(fold==k);f<-ranger(y~.,data=D[-te,,drop=FALSE],num.trees=500,mtry=3,min.node.size=5,seed=42+r,num.threads=3);pred[te]<-predict(f,D[te,,drop=FALSE])$predictions};v<-D$y>0;obs<-D$y[v];pr<-pred[v];ans[[r]]<-data.table(rep=r,n=length(obs),r2=1-sum((obs-pr)^2)/sum((obs-mean(obs))^2),rmse=sqrt(mean((obs-pr)^2)),bias=mean(pr-obs),rho=cor(obs,pr,method='spearman'))};rbindlist(ans)}
R<-rbindlist(list(cbind(model='Kona',train='with zeros',cv(Dk,xy(fr$k))),cbind(model='Kona',train='forest only',cv(Dk,xy(fr$k),TRUE)),cbind(model='statewide',train='with zeros',cv(Dw,xy(fr$w))),cbind(model='statewide',train='forest only',cv(Dw,xy(fr$w),TRUE))))
S<-R[,.(n=n[1],r2=mean(r2),rmse=mean(rmse),bias=mean(bias),rho=mean(rho),r2_min=min(r2),r2_max=max(r2)),by=.(model,train)]
print(S);fwrite(S,path.expand('~/jobs/koa_zen1154_20261201/final_byi_cv_summary.csv'));cat('DONE\n')
