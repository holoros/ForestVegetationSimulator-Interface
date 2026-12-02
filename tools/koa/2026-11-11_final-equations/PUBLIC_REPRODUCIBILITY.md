# Reproduction boundary for the 1.15.1 koa equations

Checked 2 December 2026 against the 1.15.6 Zenodo package and this GitHub folder. This note describes what the deposited files actually permit; it does not treat an inventory table as a fitted analysis frame.

| Result | Public route | Current limit |
|---|---|---|
| Annual point projections | Run `Rscript tests/reference_inputs.R` here; `koa_step_rdbyi.R` reads `koa_rdbyi_equations.csv` | This checks the released coefficients, not their estimation |
| Coefficient table and bootstrap intervals | Inspect `koa_rdbyi_equations.csv` and the scripts and logs in the final-equations archive | Fit scripts load `frames/frames.rds` and other files by firebreather path; the exact final frames are not in the public package |
| BYI out-of-bag correction | Read script 80 and `out/v142/byi_oob_80_summary.csv` in the archive | Its sourced index script uses public FIA `LAT`/`LON` to form spatial CV blocks; the exact input frame and plot-level output are not deposited |
| 1.15.1 plot BYI | Inspect `site_byi_142.csv` in Zenodo | Values alone do not reconstruct the spatial forest or its training frame |
| Recorded remeasurement inventory | The complete stand, plot, and tree inventory was supplied separately to the FVS-HI collaborator | It is not in Zenodo 1.15.6; the deposited `koa_frames.sqlite` is an earlier derived analysis database, not the complete recorded inventory |
| FVS-HI behavior | Use `customRun_fvsRunHi.R` with the Hawaii test input database and installed production FVS-HI | A standalone R projection is not a substitute for this integration check |

The final fit scripts reference `frames/frames.rds`, brms SDImax output, and a PSP thinning input through server paths. `koa_frames.sqlite` in Zenodo reflects an earlier processing stage. A reader cannot rebuild the released coefficient table from the public deposit by running the scripts as written. The repository preserves these scripts and logs as provenance; the public reference remains executable.

The BYI spatial-validation pipeline uses public FIA `LAT` and `LON`, not true plot coordinates. Its `work_frames_RESTRICTED.rds` is built by `01_counts.R` from `PLT.GEO_FIA.csv`; the latter's coordinate pairs match those in the pipeline's public `HI_PLOT.csv` for all 717 matched plot keys. Script `01_index.R` uses these coordinates only to form 20 km cross-validation blocks. The file's `RESTRICTED` name and the prior assertion of true-coordinate use were misleading. The [US Forest Service Spatial Data Services](https://research.fs.usda.gov/programs/fia/sds) explains that public locations are fuzzed or swapped, so the blocked-validation distances are approximate. This does not prevent use of the public coordinates, but it limits geographic precision. The code and aggregate diagnostics are archived; the exact combined predictor frame and plot-level output are not deposited.

The final fit frames found on firebreather have no coordinate-named columns, but they retain installation, plot, tree, and source identifiers, including non-FIA study records. Their absence from the public package is an access and provenance boundary, not a missing-file oversight. A public refit would require a reviewed, de-identified frame and the companion fit intermediates plus path-independent scripts. The released coefficient table and projection reference are sufficient to reproduce point projections but not the original coefficient estimation.

The FVS carrier caps BYI at 600 Mg ha⁻¹. The standalone reference rejects values above 600. Neither choice validates extrapolation to that threshold; consult the observed BYI range and the manuscript's benchmark limits before using the system for a local decision.
