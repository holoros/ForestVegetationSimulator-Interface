# Reproduction boundary for the 1.15.1 koa equations

Checked 2 December 2026 against the public 1.15.4 Zenodo package and this GitHub folder. This note describes what the deposited files actually permit; it does not treat an inventory table as a fitted analysis frame.

| Result | Public route | Current limit |
|---|---|---|
| Annual point projections | Run `Rscript tests/reference_inputs.R` here; `koa_step_rdbyi.R` reads `koa_rdbyi_equations.csv` | This checks the released coefficients, not their estimation |
| Coefficient table and bootstrap intervals | Inspect `koa_rdbyi_equations.csv` and the scripts and logs in the final-equations archive | Fit scripts load `frames/frames.rds` and other files by firebreather path; the exact final frames are not in the public package |
| BYI out-of-bag correction | Read script 80 and `out/v142/byi_oob_80_summary.csv` in the archive | Script 80 requires restricted FIA true coordinates; the plot-level output is withheld |
| 1.15.1 plot BYI | Inspect `site_byi_142.csv` in Zenodo | Values alone do not reconstruct the spatial forest or its training frame |
| Recorded remeasurement inventory | The complete stand, plot, and tree inventory was supplied separately to the FVS-HI collaborator | It is not in Zenodo 1.15.4; the deposited `koa_frames.sqlite` is an earlier derived analysis database, not the complete recorded inventory |
| FVS-HI behavior | Use `customRun_fvsRunHi.R` with the Hawaii test input database and installed production FVS-HI | A standalone R projection is not a substitute for this integration check |

The final fit scripts reference `frames/frames.rds`, brms SDImax output, and a PSP thinning input through server paths. `koa_frames.sqlite` in Zenodo reflects an earlier processing stage. A reader cannot rebuild the released coefficient table from the public deposit by running the scripts as written. The repository preserves these scripts and logs as provenance; the public reference remains executable.

For a new release, rebuild the nonrestricted final fit frames and a machine-readable input manifest from the authorized source inventory. Verify that the frames omit true coordinates and other restricted columns before deposit. The restricted BYI spatial step must stay server-side; archive its exact code, aggregate diagnostics, and the public BYI values only after the restricted-data gate. Do not infer missing measurements from calculated fields when constructing inventory tables.

The FVS carrier caps BYI at 600 Mg ha⁻¹. The standalone reference rejects values above 600. Neither choice validates extrapolation to that threshold; consult the observed BYI range and the manuscript's benchmark limits before using the system for a local decision.
