# Map of the adjusted BYI (December 12, 2026)

Firebreather job `koa_byimap_20261212`. Requested by Ben Rice (December 12, 2026) so FVS-HI users can assign BYI from a map.

## What was run

Script 105 rebuilds the Kona and statewide ranger forests of the 1.15.1 index from the deduplicated training frames (500 trees, mtry 3, min.node.size 5, seed 42). Kona forest: 582 locations, out-of-bag R² 0.261; statewide forest: 581 locations, out-of-bag R² 0.268. At the 124 non-FIA growth plots the rebuilt forests reproduce the out-of-bag predictions of record to 5.12e-13 (`logs/byimap/01.log`).

Script 106 predicts on the 30 m grid of `BYI_all.tif` (12,091 × 18,034 cells): the Kona forest inside the Kona koa polygon where its predictors are complete, the statewide forest elsewhere on rainfall and temperature resampled bilinear to 30 m, masked to the archived footprint. Output `BYI_1151.tif`, md5 2544bad45910e76b71b96b1f7c63ee7f.

Script 107 compares the map with the BYI each plot carries (`out/byimap/05_map_vs_plot_record.csv`): median ratio 1.00 for PSP, DOFAW and KMR (all within 10%), 1.05 for FIA growth plots (out-of-bag) and 0.95 at Kapapala. Against the archived unadjusted surface: 5th, 50th and 95th percentiles 2.1, 108.8 and 363.6 Mg ha⁻¹ (archived 0.2, 101.7 and 432.2), Spearman 0.864 (`out/byimap/05_map_summary.csv`). Script 107b checks polygon edges and nodata (`logs/byimap/06b.log`). 0.8% of land cells without mapped soils carry no value.

## Coordinates

The BYI training frames carry the public FIADB plot coordinates; the restricted coordinate store holds no Hawaii true positions. Script 107c fits the forests at the frame coordinates and at the public HI_PLOT coordinates on identical spatial blocks: every metric is identical (difference 0.000 ± 0.000; `out/byimap/04_learning_summary.csv`), which confirms the two are the same positions. The low R² values in that table are for the 234 forested FIA plots only under 12 km block cross validation and are not the skill of record. The release test of the fia-truecoord-release-test procedure was therefore not needed, and the map was released on Aaron Weiskittel's instruction.
