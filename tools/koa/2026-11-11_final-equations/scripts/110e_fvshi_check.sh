#!/bin/bash
# 110e_check.sh  runs the bundled Bakuzis check once per engine, density class and origin (one origin per file, so every site set is complete)
cd ~/jobs/koa_fvshi_bakuzis_20261212; mkdir -p out/check
for e in ${ENGINES:-fvs ref}; do for d in 1 2 3 4; do for o in natural planted; do
  f=out/check/traj_${e}_d${d}_${o}.csv
  Rscript -e "x<-read.csv('out/traj_${e}_d${d}.csv'); x<-x[x\$origin=='$o',]; x\$origin<-NULL; write.csv(x,'$f',row.names=FALSE)"
  Rscript bakuzis_check.R $f 0.40 0.10 > out/check/bakuzis_${e}_d${d}_${o}.txt 2>&1
done; done; done
grep -H "FLAGS:\|Eichhorn\|mean CV\|inversions" out/check/bakuzis_*.txt
