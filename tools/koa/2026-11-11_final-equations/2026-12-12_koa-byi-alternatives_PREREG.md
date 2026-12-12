# PREREG - koa_byialt_20261212: is BYI the best available site term for koa growth?

Written and frozen on firebreather before any candidate in this job was fitted. Context: koa system 1.15.1 (manuscript v152).
Already known and not re-tested here: script 87 (koa_v144_env_20261130/87.log) compared BYI with no site term and with ln rain, ln temp, ln aws050.
Exploration done before this file: column inventories and missing counts of the terrain derivatives in dDBH_v103.csv and work_frames_RESTRICTED.rds,
counts of growth plots with two or more intervals (50 of 97 frame plots; 5 natural origin), FIA HI_TREE height coverage (19,265 live trees, all with HT).
No index below has been computed and no model below has been fitted.

## Requested by Aaron (12 Dec 2026)
Growth and map tests; decision rule "1% lower RMSE, both origins"; all terrain derivatives with lasso selection inside folds; growth-based and other
age-independent indices (height-diameter index, basal area growth index, dominant height growth index) held to the same rule.

## Fixed elements
Eq. 5 (E4r) of koa 1.15.1 as in script 87: frames_v142.rds, sdimax_byi_v142.rds, setup of 22t_rdbyi_final.R, fitZ with iterative variance weights,
projection over the interval with start-of-interval competition for prediction, held out by installation on the folds of record (fold_s), S1 refitted
in each training fold where SDImax uses BYI. Response scored: annual diameter increment (cm yr-1). Rows: the 5,111 intervals on 94 plots with rain,
temperature and aws050 (script 87). Metric: held-out RMSE pooled, natural origin, planted; bias; RMSE by source.

## Decision rule (verbatim)
"An alternative replaces or joins BYI only if its pooled held-out RMSE is at least 1% lower than that of the BYI model of record on the same rows and its
held-out RMSE is not higher in either origin." Ties within 1% favour BYI (the model of record). Each alternative is compared with byi; byi_o is also
reported so BYI-free candidates are seen against BYI under the same origin-only SDImax.

## Part A: full frame (94 plots)
- byi: ln BYI, SDImax from Eq. 2 (model of record).
- byi_o: ln BYI, SDImax from origin only.
- none_o: no site term, SDImax from origin only.
- cs: ln rain + ln temp + ln aws050, origin SDImax (script 87 env_noBYI).
- ter: lasso-selected terrain terms, origin SDImax.
- cs_ter: cs plus lasso-selected terrain, origin SDImax.
- byi_ter: byi plus lasso-selected terrain, Eq. 2 SDImax.
- hdi_m: ln HDI measured at the plot, origin SDImax.
- hdi_map: ln HDI mapped by random forest, origin SDImax.

Terrain set (20): KonaTWI, KonaLSfac, KonaConvInx, KonaSlope, KonaSPI, KonaTVF, KonaTPI, KonaSWI, KonaSKF, KonaLandFrm (indicator of class 113 vs 97),
KonaMBI, KonaAng (used as given: its range 3 to 80 is not compass aspect and its definition is undocumented, so no trigonometric transform), KonaNrmHt,
KonaMidSlpPos, KonaSlpLen, KonaTRI, KonaWEI, Kona30mDEM, slopegradd, slopegradw. KonaMPI is empty and dropped.
Lasso inside each training fold: fit the base model (none_o for ter, cs for cs_ter, byi for byi_ter); plot residual = interval-count-weighted mean of
ln((obs + 0.01)/(pred + 0.01)) with start-of-interval prediction; terrain values winsorized at the training-fold 2.5 and 97.5 percentiles, missing values
filled with the training-fold median, standardized with training-fold mean and SD, zero-variance columns dropped; cv.glmnet (alpha 1, weights = intervals,
foldid by installation, at most 10 inner folds); terms at lambda.1se, else lambda.min, else none (model = base). Selected terms enter the exponent of Eq. 5
with start value 0. Selection frequency across folds and the full-data selection are reported.

HDI (height-diameter index, age free, one measurement): ln(HT - 1.37) = a + b/(DBH + 1) + random plot intercept, HT m, DBH cm, lme ML.
HDI_i = 1.37 + exp(a_i + b/26), the plot's height of a 25 cm tree.
- hdi_m: fitted to the koa height-diameter frame (frames_v142 hd, 310 plots), first measurement of each plot, fixed planted shift included in a_i.
- hdi_map: fitted to all live FIA Hawaii trees (HI_TREE, DIA in to cm, HT ft to m), species fixed shifts (koa SPCD 6006 reference; species with 300 or more
  trees their own level; the rest pooled), random intercept by plot (visits pooled); HDI at the koa reference. Mapped with the Kona predictors of record
  (ranger 500 trees, mtry 3, min.node.size 5, seed 42) trained on the forested Hawaii Island FIA plots of fr$k (no zeros: a height has no zero), predicted to
  growth plots from PLT.GEO.V2_v102 exactly as BYI (statewide forest when Kona predictors are incomplete).

## Part B: remeasured subset (plots with 2 or more intervals)
The first interval of each plot supplies the index; scoring uses that plot's later intervals only; every Part B model is fitted and scored on the same
later-interval rows, folds fold_s. Models: byi, byi_o, none_o, hdi_m, bgi, dhgi (origin SDImax for the last four).
- bgi (basal area / diameter growth index): in each training fold fit none_o on the training later-interval rows; for every plot (training and held-out)
  BGI = exp(interval-weighted mean over its first-interval trees of ln((obs + 0.01)/(pred + 0.01))) with start-of-interval prediction.
- dhgi (dominant height growth index): H100 per plot measurement from frame tr = EXPF-weighted mean HT of the largest-DBH live koa trees up to 100 stems ha-1
  (trees with HT only); first-interval rate dH = (H100_1 - H100_0)/years, floored at 0.05 m yr-1; in each training fold OLS ln dH = c0 + c1 ln H100_0 +
  c2 planted on training plots; DHGI = exp(ln dH - fitted) for every plot using training coefficients.
The rule is applied as in Part A against byi on the same rows, natural origin rests on 5 plots and is reported as such.

## Part C: map test (BYI surface)
20 km blocks with random offsets, 10 folds, 10 repetitions, ranger as of record, metrics on forested plots (Spearman, R2, RMSE, bias), trained with zeros
(as deployed) and forest only. Forests: Kona of record; Kona plus the 19 numeric terrain derivatives plus slopegrad (missing values filled with the column
median before CV, 1 and 5 plots); statewide of record; statewide plus terrain. Also the HDI forest (forest only) for map skill.
Map rule: the terrain forest replaces the deployed Kona forest only if, trained with zeros, its mean forested-plot Spearman rises by at least 0.05 and its
RMSE does not rise. If adopted, Part A byi is rerun with the new surface before any manuscript change.

## Outputs
Aggregates only. No plot, installation, PLT_CN or coordinate is printed or written outside ~/restricted. Nothing changes a deployed model file.
Frozen: 2026-12-12 16:35:59 AST

## Addendum 1 (before any fitting; Aaron 15:35 "FIA plots are probably our best bet")
Growth-based indices are also built from the FIA 2010 to 2019 remeasurement, so they are independent of the koa growth plots, cover both origins, and can be
mapped to every growth plot exactly as BYI is. Inventory checked before this addendum: 221 remeasured plots, 6,496 live to live trees (Hawaii Island,
COUNTYCD 1: 4,879), REMPER 4 to 12 years (median 7.9), koa on only 28 plots, so the indices are all-species with species fixed shifts, as BYI is.
Added to Part A (origin SDImax, compared with byi under the same rule):
- bgi_map: Hawaii Island remeasured FIA plots, live to live trees linked by PREV_TRE_CN; g = ln(max(dDBH, 0) + 0.05), dDBH cm yr-1 = (DIA - PREVDIA) x 2.54 / REMPER;
  lme ML with fixed species group (koa 6006 reference, species with 300 or more trees, rest pooled), ln(D0 + 1), D0, plot basal area at the first visit
  (m2 ha-1, live trees, TPA_UNADJ x 2.47105) and tree BAL at the first visit, random plot intercept; BGI_i = exp(u_i).
- dhgi_map: same plots; H100 per visit = TPA-weighted mean HT (ft to m) of the largest-DBH live trees with measured height (HTCD 1) up to 100 stems ha-1;
  dH = (H100_2019 - H100_2010)/REMPER; OLS ln(max(dH, 0) + 0.05) ~ ln H100_2010; DHGI = exp(residual).
- Mapping for bgi_map and dhgi_map: Kona predictors of record, ranger as of record, trained forest only on the remeasured Hawaii Island plots that carry
  the index, predicted to growth plots as BYI. Map skill of each under the Part C blocked CV (forest only) is reported.
Part B (growth-plot growth intercepts) is retained unchanged.
Addendum 1 frozen: 2026-12-12 16:36:33 AST

## Deviation 1 (after the first run failed, before any terrain or growth-intercept result existed)
Observed annual diameter increments below zero (347 of 5,396 frame intervals) made ln(obs + 0.01) undefined in the lasso residual (Part A) and in the
growth-plot BGI (Part B). Both now use ln((max(obs, 0) + 0.01)/(max(pred, 0) + 0.01)). Completed results before the failure (byi 1.1391, byi_o, none_o, cs)
were not used to change anything; the whole script is rerun.
Deviation 1 logged: 2026-12-12 16:44:41 AST

## Addendum 2 (12 Dec 2026 evening, before either analysis was run; red team recommendations, Aaron "resolve all open items")
Two further candidates, held to the same rule against byi on the same rows, with the paired installation bootstrap intervals of script 99.
- byifo_o (Part A): ln BYI from Kona and statewide forests trained on forested plots only (no zero locations), same predictors, settings and assignment
  as the forests of record (script 80 logic, deduplicated Eq. 1 frame; out-of-bag predictions at FIA growth plots that are training plots), origin SDImax.
  Compared with byi and with byi_o (same SDImax). Question: does the growth effect hold with a map that ranks forested plots better.
- bgi_s (Part B): the growth-plot BGI shrunk toward zero by empirical Bayes: plot mean m_i of the first-interval log ratios, n_i trees, within-plot variance
  s2 pooled over training plots, between-plot variance tau2 = max(var(m_i over training plots) - mean(s2/n_i), 1e-4); shrunken index = m_i * tau2/(tau2 + s2/n_i).
Frozen before running.
Addendum 2 frozen: 2026-12-12 18:16:48 AST
