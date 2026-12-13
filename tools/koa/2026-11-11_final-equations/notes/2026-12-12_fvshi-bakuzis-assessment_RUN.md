# FVS-HI Bakuzis assessment, HiGy 0.4.0-1151 (koa equations 1.15.1), December 12, 2026

| Relation | Evaluated | Not evaluated | Flagged |
|---|---|---|---|
| Monotonicity (height rises, stems fall with age) | 40 | 0 | 0 |
| Site ordering, height and volume | 8 groups × 41 ages | 0 | 0 |
| Site ordering, basal area (ages 5 to 200) | 64 cells | 0 | 4 (planted, age 200) |
| Reineke, whole trajectory (bundled check) | 40 | 0 | 10 |
| Reineke, ages 50 to 200 (script 110f) | 40 | 0 | 40 (all steeper than −1.9) |
| Eichhorn (CV of volume across sites at matched height) | 8 | 0 | 8 (CV 15.5% to 18.8%; threshold 15%) |
| Magnitude against observed 99.9th percentiles | 40 | 0 | 0 |
| Density response (QMD falls, stems rise with starting density) | 100 cells | 0 | see Section 4 |
| Parity, FVS-HI against the R reference | 1,640 stand-ages | 0 | 0 (max relative difference 3.1 × 10⁻⁶) |

Projection step 5 years (FVS cycles; reference annual, compared at 5-year ages). qmd_rate 0.10 cm yr⁻¹. Driver: BYI assigned as stand attribute (Compute BYI), 5th to 95th percentiles of the observed plot BYI within origin; no external height driver, height from E2 and E5. Observed plot visits: basal area 99th and 99.9th percentiles 98.8 and 151.3 m² ha⁻¹; SDI 1,676 and 2,044 stems ha⁻¹. Volume is 0.40 × BA × height, so Eichhorn here tests basal area against height.

The Bakuzis test falsifies; it does not confirm. Passing a relation means the projection is not obviously broken on that axis.

## 1. Design

Firebreather job `koa_fvshi_bakuzis_20261212`. Two starting lists: the median natural origin list (85 trees, 2,108 stems ha⁻¹, QMD 13.19 cm) and the median planted list (37 trees, 1,834 stems ha⁻¹, QMD 7.75 cm) (script 110a). Each list was rescaled to four starting densities (natural 500, 1,000, 2,000, 4,000; planted 300, 600, 1,200, 2,400 stems ha⁻¹) and crossed with five BYI levels (natural 144.5, 170.0, 317.0, 399.5, 408.7; planted 104.8, 116.5, 159.4, 307.6, 341.6 Mg ha⁻¹), 40 stands. FVS-HI ran 40 five-year cycles through customRun_fvsRunHi.R and rFVS with the retagged HiGy.R (md5 121e7aa1a7d4aefeb9c7582732882fb6), no ingrowth (script 110b). The same 40 stands were projected annually with the R reference implementation (script 110c). Script 110d builds trajectories and runs the site, density and magnitude checks; 110e runs the bundled check per engine, density and origin; 110f gives the late self-thinning slope.

## 2. Parity

FVS-HI reproduces the R reference at every age and stand: maximum relative difference 9.4 × 10⁻⁷ in stems, 3.1 × 10⁻⁶ in basal area, 3.9 × 10⁻⁷ in QMD and 6.6 × 10⁻⁸ in height (`out/fvshi_bakuzis/parity_fvs_reference.csv`). Every flag below therefore belongs to the 1.15.1 equations, not to the FVS-HI implementation; the bundled check gives identical output for both engines.

## 3. Flags

**Reineke.** The whole-trajectory slope depends on where the stand starts relative to its limiting line: −1.01 to −1.13 for planted stands started at 300 stems ha⁻¹, which spend decades approaching the line, and −2.26 to −2.35 for natural stands started at 4,000 stems ha⁻¹, which overshoot it. The middle densities pass (−1.36 to −2.14). This is the start-point artifact of a whole-trajectory fit. The diagnostic flag is the late segment: from age 50 to 200 the slope is −2.36 (SD 0.14) for natural origin and −2.60 (SD 0.25) for planted runs; from age 20 to 100 it is −1.86 and −1.82. Stands fall below the limiting line as they age, with basal area declining after about year 100 (natural median start, 32.0 to 25.0 m² ha⁻¹ from year 100 to 200). Responsible components: E6r mortality, which keeps removing large trees at a rate the slow diameter growth of old koa does not replace, and the absence of ingrowth in FVS-HI. Most of the decline lies beyond the measured ages, so it is an extrapolation flag; Table 4 of the manuscript already stops at 100 years.

**Eichhorn.** At matched height, basal area (and so volume) differs across BYI levels by a CV of 15.5% to 16.6% for natural origin and 17.4% to 18.8% for planted runs, just over the 15% threshold. BYI enters diameter increment (E4r) more strongly than height increment (E5), so better sites carry more basal area at the same height. The 1.15.0 run (script 68) gave 12.7% to 20.2%. This is a defensible consequence of the site term rather than a structural error, and it is the same in both engines.

**Basal area site ordering at age 200.** For planted runs at all four densities the two best sites fall below the median site in basal area at year 200 (30.3 and 30.6 against 30.7 m² ha⁻¹ at 2,400 stems ha⁻¹), because the best sites reach their asymptotic height earliest and self-thin hardest. Height, QMD and volume stay ordered. Beyond the data; same responsible component as the late Reineke flag.

## 4. Density response

Higher starting density gives more basal area at every age to 100 years in every cell, as it should. Stem counts converge: by year 40 the natural runs started at 1,000 to 4,000 stems ha⁻¹ carry 323 to 349 stems ha⁻¹, and the 4,000 start ends slightly below the 2,000 start (345 against 349 at year 40; 123 against 125 at year 100). In the natural runs QMD at the highest density exceeds QMD at 2,000 stems ha⁻¹ from year 10 (19.9 against 19.2 cm), because mortality removes the smallest trees first. These are small crossovers (about 1%) of a stand converging on its limiting density, not inversions of the competition effect.

## 5. Magnitude

No run of either engine exceeds the observed 99.9th percentile of basal area or SDI at any age. Peak planted basal area at the best site is about 55 m² ha⁻¹.

## 6. Check script defect found

With origin as a column and different BYI levels in each origin, the bundled `bakuzis_check.R` evaluates Eichhorn on site sets that are empty for one origin, gets Inf bounds, and prints nothing: the Eichhorn axis was silently skipped (20 warnings, FLAGS 0). Its monotonicity block also lists origin × site combinations that do not exist. Running one origin per file (script 110e) evaluates every axis. The skill's check script should count Eichhorn and monotonicity as evaluated or not evaluated the way it does Reineke.

## 7. Recommended refinements

1. Before any projection past 100 years in FVS-HI, add the ingrowth scenario of the paper or cap the projection length; the late decline is driven by mortality without replacement.
2. Review E6r at large diameters on old plots if long rotations become a use case; the data constrain it poorly there.
3. Keep the Eichhorn result as a documented property of the site term; no refit indicated.
4. Fix the silent Eichhorn skip in the bakuzis-assessment skill.

## Files

`scripts/110a_fvshi_lists.R`, `110b_fvshi_build.py`, `110c_fvshi_reference.R`, `110d_fvshi_assess.R`, `110e_fvshi_check.sh`, `110f_fvshi_reineke_late.R`; logs in `logs/fvshi_bakuzis/`; trajectories, parity, check output and the matrix (`2026-12-12_fvshi-bakuzis-matrix_DRAFT.png`, reference density, 1,000 natural and 600 planted stems ha⁻¹) in `out/fvshi_bakuzis/`.
