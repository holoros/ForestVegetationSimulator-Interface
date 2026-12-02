# Reproduction boundary for the 1.15.1 koa equations

Checked 2 December 2026 against the 1.15.6 Zenodo package and this GitHub folder. This note describes what the deposited files actually permit; it does not treat an inventory table as a fitted analysis frame.

| Result | Public route | Current limit |
|---|---|---|
| Annual point projections | Run `Rscript tests/reference_inputs.R` here; `koa_step_rdbyi.R` reads `koa_rdbyi_equations.csv` | This checks the released coefficients, not their estimation |
| Coefficient table and bootstrap intervals | Inspect `koa_rdbyi_equations.csv` and the scripts and logs in the final-equations archive | Fit scripts load `frames/frames.rds` and other files by firebreather path; the exact final frames are not in the public package |
| BYI out-of-bag correction | Read script 80 and `out/v142/byi_oob_80_summary.csv` in the archive | Script 80 requires restricted FIA true coordinates; the plot-level output is withheld |
| 1.15.1 plot BYI | Inspect `site_byi_142.csv` in Zenodo | Values alone do not reconstruct the spatial forest or its training frame |
| Recorded remeasurement inventory | The complete stand, plot, and tree inventory was supplied separately to the FVS-HI collaborator | It is not in Zenodo 1.15.6; the deposited `koa_frames.sqlite` is an earlier derived analysis database, not the complete recorded inventory |
| FVS-HI behavior | Use `customRun_fvsRunHi.R` with the Hawaii test input database and installed production FVS-HI | A standalone R projection is not a substitute for this integration check |

The final fit scripts reference `frames/frames.rds`, brms SDImax output, and a PSP thinning input through server paths. `koa_frames.sqlite` in Zenodo reflects an earlier processing stage. A reader cannot rebuild the released coefficient table from the public deposit by running the scripts as written. The repository preserves these scripts and logs as provenance; the public reference remains executable.

Public FIA `LAT` and `LON` are approximate: FIA fuzzes plot locations and may swap records. [US Forest Service Spatial Data Services](https://research.fs.usda.gov/programs/fia/sds) says exact plot coordinates are confidential. Script 80 used exact coordinates on the authorized server; the code, aggregate diagnostics, and public BYI values are archived, while the exact locations remain there. Repeating the spatial fit with public coordinates would test a different coordinate basis and would not reproduce the released BYI surface.

The final fit frames found on firebreather have no coordinate-named columns, but they retain installation, plot, tree, and source identifiers, including non-FIA study records. Their absence from the public package is an access and provenance boundary, not a missing-file oversight. A public refit would require a reviewed, de-identified frame and the companion fit intermediates plus path-independent scripts. The released coefficient table and projection reference are sufficient to reproduce point projections but not the original coefficient estimation.

The FVS carrier caps BYI at 600 Mg ha⁻¹. The standalone reference rejects values above 600. Neither choice validates extrapolation to that threshold; consult the observed BYI range and the manuscript's benchmark limits before using the system for a local decision.
