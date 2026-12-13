"""Build the koa remeasurement inventory SQLite from the raw source files.

Three tables: stand (one row per installation), plot (one row per plot measurement),
tree (one row per tree record as it appears in the source, every species and status).
Only recorded measurements and observations are kept. Units are converted to cm and m
where the source records inches, feet or a mislabeled unit; the recorded value and unit
are kept beside the converted one. No coordinates, no derived stand values, no ages.

Usage: python3 -I build_koa_inventory.py <KoaDatasets_12152025 dir> <Koa dir> <old sqlite> <out sqlite>
"""
import sqlite3
import sys
import hashlib
from pathlib import Path

import numpy as np
import pandas as pd

DS, KOA, OLD, OUT = (Path(a) for a in sys.argv[1:5])
IN_CM, FT_M = 2.54, 0.3048
sources = []


def md5(p):
    return hashlib.md5(Path(p).read_bytes()).hexdigest()


def tsv(name):
    p = DS / name
    sources.append((p.name, md5(p)))
    d = pd.read_csv(p, sep="\t", encoding="latin-1", low_memory=False)
    return d.loc[:, ~d.columns.astype(str).str.startswith("Unnamed")]


def date(s):
    d = pd.to_datetime(s, errors="coerce", format="mixed")
    return d.dt.strftime("%Y-%m-%d")


def year(s):
    return pd.to_datetime(s, errors="coerce", format="mixed").dt.year.astype("Int64")


stands, plots, trees = [], [], []

# ---- PSP: Forest Solutions permanent sample plots (1/20 ac fixed area) ----
pp, pm, pt = tsv("PSP_PLOT.csv"), tsv("PSP_MEAS.csv").iloc[:, :5], tsv("PSP_TREE.csv")
stands.append(pd.DataFrame({
    "source": "PSP", "installation": pp.PSPcode.astype(str), "location": pp.Location, "island": "Hawaii",
    "origin_recorded": pp.CStratum, "planting_date": date(pp.PLNT_DATE), "establishment_year": pd.NA,
    "elevation": pp.altitude, "elevation_unit": "ft", "block": pp.BLOCK, "field": pp.FIELD,
    "site_prep_or_status": pp.STATUS, "planting_stock": pp.PL_Stock.astype(str), "thin_year": pp.Thin_Yr.astype("Int64"),
    "stand_uid": pp.StandUID.astype(str), "field_area_ha": pp.HECTARES, "notes": pd.NA}))
plots.append(pd.DataFrame({
    "source": "PSP", "installation": pm.PSPcode.astype(str), "plot": pm.PSP.astype(str),
    "measure_date": date(pm.MeasDate), "measure_year": year(pm.MeasDate), "meas_seq": pm.MeasSeq.astype(str),
    "visit_number": pm.Sequence.astype("Int64"), "plot_design": "fixed area", "plot_area_ac": 0.05}))
trees.append(pd.DataFrame({
    "source": "PSP", "installation": pt.PSPcode.astype(str), "plot": pt.PSP.astype(str),
    "measure_date": date(pt["Measure Date"]), "measure_year": year(pt["Measure Date"]), "meas_seq": pt.MeasSeq.astype(str),
    "tree_id": pt.Tree_no.astype(str), "stem_id": pd.NA, "record_uid": pt.RecordUID.astype(str), "tree_uid": pt.TreeUID.astype(str),
    "species_recorded": "AK", "dbh_cm": pt["DBH (cm)"], "ht_m": pt["HT (cm)"],
    "dbh_recorded": pt["DBH (cm)"], "dbh_unit_recorded": "cm", "ht_recorded": pt["HT (cm)"],
    "ht_unit_recorded": "m (source column labeled cm)", "status_recorded": pt.Status, "comments": pd.NA,
    "expansion_recorded": np.nan, "expansion_unit": pd.NA}))

# ---- DOFAW: Division of Forestry and Wildlife PSPs (update of 13 Feb 2026) ----
p = DS / "DOFAW_KoaDataset_Update_02132026.xlsx"; sources.append((p.name, md5(p)))
dt = pd.read_excel(p); dt = dt.loc[:, ~dt.columns.astype(str).str.startswith("Unnamed")]
dp = tsv("DOFAW_PlotData.csv")
stands.append(pd.DataFrame({
    "source": "DOFAW", "installation": dp.Location.astype(str) + "-" + dp.PSP_UID.astype(str), "location": dp.Location,
    "island": dp["Island:"], "origin_recorded": dp.Origin, "planting_date": pd.NA,
    "establishment_year": dp.EstabYear.astype("Int64"), "elevation": dp["Elevation (ft):"], "elevation_unit": "ft",
    "block": pd.NA, "field": pd.NA, "site_prep_or_status": dp["Establishment:"], "planting_stock": pd.NA,
    "thin_year": pd.NA, "stand_uid": dp.PSP_UID.astype(str), "field_area_ha": np.nan,
    "notes": ("species: " + dp["Species:"].astype(str) + "; 2003 status: " + dp["2003 status:"].astype(str)
              + "; slope " + dp.Slope.astype(str) + ", aspect " + dp.Aspect.astype(str)
              + "; rainfall (in) " + dp["Annual rainfall (in):"].astype(str) + "; soil " + dp["1973 soil series:"].astype(str))}))
area = dict(zip(dp.PSP_UID, dp["Plot acreage:"]))
dt["inst"] = dt.Location.astype(str) + "-" + dt.PSP_UID.astype(str)
dmd = pd.to_datetime(dt["Year Measured"], errors="coerce")
dpl = dt.assign(md=dmd.dt.strftime("%Y-%m-%d"), my=dmd.dt.year.astype("Int64")).groupby(["inst", "PSP_UID", "md", "my"], dropna=False).size().reset_index()
plots.append(pd.DataFrame({
    "source": "DOFAW", "installation": dpl.inst, "plot": dpl.PSP_UID.astype(str), "measure_date": dpl.md,
    "measure_year": dpl.my, "meas_seq": pd.NA, "visit_number": pd.NA, "plot_design": "fixed area",
    "plot_area_ac": dpl.PSP_UID.map(area)}))
trees.append(pd.DataFrame({
    "source": "DOFAW", "installation": dt.inst, "plot": dt.PSP_UID.astype(str), "measure_date": dmd.dt.strftime("%Y-%m-%d"),
    "measure_year": dmd.dt.year.astype("Int64"), "meas_seq": pd.NA, "tree_id": dt.TreeID.astype(str), "stem_id": pd.NA,
    "record_uid": pd.NA, "tree_uid": pd.NA, "species_recorded": dt.Species, "dbh_cm": dt.DBH_in * IN_CM,
    "ht_m": dt.Height_ft * FT_M, "dbh_recorded": dt.DBH_in, "dbh_unit_recorded": "in", "ht_recorded": dt.Height_ft,
    "ht_unit_recorded": "ft", "status_recorded": pd.NA, "comments": pd.NA, "expansion_recorded": np.nan, "expansion_unit": pd.NA}))

# ---- KMR PSP (1/20 ac fixed area) ----
k = tsv("KMR_PSP.csv")
kp = k.groupby("PSP_UID").agg(pd_=("Planting Date", "first")).reset_index()
stands.append(pd.DataFrame({
    "source": "KMR PSP", "installation": "KMR", "location": "KMR", "island": "Hawaii", "origin_recorded": "Planted",
    "planting_date": date(pd.Series([k["Planting Date"].dropna().iloc[0]])), "establishment_year": pd.NA, "elevation": np.nan,
    "elevation_unit": pd.NA, "block": pd.NA, "field": pd.NA, "site_prep_or_status": pd.NA, "planting_stock": pd.NA,
    "thin_year": pd.NA, "stand_uid": pd.NA, "field_area_ha": np.nan,
    "notes": "planting dates by plot are on the plot table"}))
kpl = k.groupby(["PSP_UID", "MeasurementDate", "Planting Date"], dropna=False).size().reset_index()
plots.append(pd.DataFrame({
    "source": "KMR PSP", "installation": "KMR", "plot": kpl.PSP_UID.astype(str), "measure_date": date(kpl.MeasurementDate),
    "measure_year": year(kpl.MeasurementDate), "meas_seq": pd.NA, "visit_number": pd.NA, "plot_design": "fixed area",
    "plot_area_ac": 0.05, "planting_date": date(kpl["Planting Date"])}))
trees.append(pd.DataFrame({
    "source": "KMR PSP", "installation": "KMR", "plot": k.PSP_UID.astype(str), "measure_date": date(k.MeasurementDate),
    "measure_year": year(k.MeasurementDate), "meas_seq": pd.NA, "tree_id": k["Tree number"].astype("Int64").astype(str),
    "stem_id": pd.NA, "record_uid": pd.NA, "tree_uid": k.KMR_TreeUID.astype(str), "species_recorded": k.Species,
    "dbh_cm": k["DBH (cm)"], "ht_m": k["HT (M)"], "dbh_recorded": k["DBH (cm)"], "dbh_unit_recorded": "cm",
    "ht_recorded": k["Height (Cm)"].where(k["Height (Cm)"].notna(), k["HT (M)"]),
    "ht_unit_recorded": np.where(k["Height (Cm)"].notna(), "cm", "m"),
    "status_recorded": k["Health status"], "comments": k.Comments, "expansion_recorded": np.nan, "expansion_unit": pd.NA}))

# ---- KMR carbon inventory (1/10 ac fixed area) ----
c = tsv("KMR_Carbon.csv")
stands.append(pd.DataFrame({
    "source": "KMR CAR", "installation": ["KMR"], "location": ["KMR"], "island": ["Hawaii"], "origin_recorded": ["Planted"],
    "planting_date": [pd.NA], "establishment_year": [pd.NA], "elevation": [np.nan], "elevation_unit": [pd.NA],
    "block": [pd.NA], "field": [pd.NA], "site_prep_or_status": [pd.NA], "planting_stock": [pd.NA], "thin_year": [pd.NA],
    "stand_uid": [pd.NA], "field_area_ha": [np.nan], "notes": ["planting year by plot is on the plot table"]}))
cpl = c.groupby(["Plot #", "Date Measured", "Planting Year"], dropna=False).size().reset_index()
plots.append(pd.DataFrame({
    "source": "KMR CAR", "installation": "KMR", "plot": cpl["Plot #"].astype(str), "measure_date": date(cpl["Date Measured"]),
    "measure_year": year(cpl["Date Measured"]), "meas_seq": pd.NA, "visit_number": pd.NA, "plot_design": "fixed area",
    "plot_area_ac": 0.1, "planting_year": cpl["Planting Year"].astype("Int64")}))
trees.append(pd.DataFrame({
    "source": "KMR CAR", "installation": "KMR", "plot": c["Plot #"].astype(str), "measure_date": date(c["Date Measured"]),
    "measure_year": year(c["Date Measured"]), "meas_seq": pd.NA, "tree_id": c["Tree #"].astype(str), "stem_id": pd.NA,
    "record_uid": pd.NA, "tree_uid": pd.NA, "species_recorded": c.SPS_Code, "dbh_cm": c.DBH_cm, "ht_m": c.HT_m,
    "dbh_recorded": c.DBH_cm, "dbh_unit_recorded": "cm", "ht_recorded": c.HT_m, "ht_unit_recorded": "m",
    "status_recorded": c["Tree health status (SL, DL, SD, DD)"], "comments": c.Comments,
    "expansion_recorded": np.nan, "expansion_unit": pd.NA}))

# ---- Kahikinui (1/50 ac fixed area, one installation per plot number) ----
h = tsv("KahikinuiInventory.csv")
hpl = h.groupby(["Plot number", "Measure Date", "Planting Date"], dropna=False).size().reset_index()
stands.append(pd.DataFrame({
    "source": "Kahikinui", "installation": "Kahikinui-" + hpl["Plot number"].astype(str).drop_duplicates(), "location": "Kahikinui",
    "island": "Maui", "origin_recorded": "Planted", "planting_date": pd.NA, "establishment_year": pd.NA, "elevation": np.nan,
    "elevation_unit": pd.NA, "block": pd.NA, "field": pd.NA, "site_prep_or_status": pd.NA, "planting_stock": pd.NA,
    "thin_year": pd.NA, "stand_uid": pd.NA, "field_area_ha": np.nan, "notes": "planting date by plot is on the plot table"}).dropna(subset=["installation"]))
plots.append(pd.DataFrame({
    "source": "Kahikinui", "installation": "Kahikinui-" + hpl["Plot number"].astype(str), "plot": hpl["Plot number"].astype(str),
    "measure_date": date(hpl["Measure Date"]), "measure_year": year(hpl["Measure Date"]), "meas_seq": pd.NA, "visit_number": pd.NA,
    "plot_design": "fixed area", "plot_area_ac": 0.02, "planting_date": date(hpl["Planting Date"])}))
trees.append(pd.DataFrame({
    "source": "Kahikinui", "installation": "Kahikinui-" + h["Plot number"].astype(str), "plot": h["Plot number"].astype(str),
    "measure_date": date(h["Measure Date"]), "measure_year": year(h["Measure Date"]), "meas_seq": pd.NA,
    "tree_id": h.TreeID.astype(str), "stem_id": h["Stem ID"].astype(str), "record_uid": h.StemUID.astype(str), "tree_uid": pd.NA,
    "species_recorded": h["Species code"], "dbh_cm": h["DBH_in "] * IN_CM, "ht_m": h["Total height (ft) "] * FT_M,
    "dbh_recorded": h["DBH_in "], "dbh_unit_recorded": "in", "ht_recorded": h["Total height (ft) "], "ht_unit_recorded": "ft",
    "status_recorded": h["Tree health status (SL, DL, SD, DD)"], "comments": pd.NA, "expansion_recorded": np.nan, "expansion_unit": pd.NA}))

# ---- Kualoa single-tree plots ----
q = tsv("KualoaSingleTreeMeasurements.csv")
qpl = q.groupby(["Valley", "Area", "Measure Date"], dropna=False).size().reset_index()
qs = q.groupby(["Valley"]).size().reset_index()
stands.append(pd.DataFrame({
    "source": "Kualoa", "installation": qs.Valley, "location": "Kualoa Ranch", "island": "Oahu", "origin_recorded": "Planted",
    "planting_date": pd.NA, "establishment_year": pd.NA, "elevation": np.nan, "elevation_unit": pd.NA, "block": pd.NA,
    "field": pd.NA, "site_prep_or_status": pd.NA, "planting_stock": pd.NA, "thin_year": pd.NA, "stand_uid": pd.NA,
    "field_area_ha": np.nan, "notes": "single-tree measurements; planting date by tree is on the tree table"}))
plots.append(pd.DataFrame({
    "source": "Kualoa", "installation": qpl.Valley, "plot": qpl.Area, "measure_date": date(qpl["Measure Date"]),
    "measure_year": year(qpl["Measure Date"]), "meas_seq": pd.NA, "visit_number": pd.NA, "plot_design": "single tree",
    "plot_area_ac": np.nan}))
trees.append(pd.DataFrame({
    "source": "Kualoa", "installation": q.Valley, "plot": q.Area, "measure_date": date(q["Measure Date"]),
    "measure_year": year(q["Measure Date"]), "meas_seq": pd.NA, "tree_id": q["Tree #"].astype(str), "stem_id": pd.NA,
    "record_uid": pd.NA, "tree_uid": pd.NA, "species_recorded": q.Species, "dbh_cm": q["DBH (CM)"], "ht_m": q["HT (M)"],
    "dbh_recorded": q["DBH (CM)"], "dbh_unit_recorded": "cm", "ht_recorded": q["HT (M)"], "ht_unit_recorded": "m",
    "status_recorded": q["Health: H,M, P"].astype(str).str.strip(), "comments": q.Comments,
    "planting_date": date(q["Planting Date"]), "expansion_recorded": np.nan, "expansion_unit": pd.NA}))

# ---- VBAR variable-radius plots (Kapapala, Kealia Mauka, Honaunau) ----
vt = pd.read_csv(DS / "Koa_VBAR_TREE.csv"); sources.append(("Koa_VBAR_TREE.csv", md5(DS / "Koa_VBAR_TREE.csv")))
vp = pd.read_csv(DS / "Koa_VBAR_PLT.csv"); sources.append(("Koa_VBAR_PLT.csv", md5(DS / "Koa_VBAR_PLT.csv")))
vp["Plot"] = vp.Plot.astype(str)
vt["Plot"] = vt.Plot.astype(str)
vt = vt.merge(vp[["Source", "Plot", "Install"]].drop_duplicates(["Source", "Plot"]), on=["Source", "Plot"], how="left")
inst_of = {(r.Source, r.Install) for r in vp.itertuples()}
is_inst = [(a, b) in inst_of for a, b in zip(vt.Source, vt.Plot)]
vt["Install"] = vt.Install.where(~pd.Series(is_inst, index=vt.index), vt.Plot).fillna(vt.Source)
vt["Plot"] = vt.Plot.where(~pd.Series(is_inst, index=vt.index), "not recorded")
vs = vp[["Source", "Install"]].drop_duplicates()
stands.append(pd.DataFrame({
    "source": "VBAR " + vs.Source, "installation": vs.Install, "location": vs.Source, "island": "Hawaii", "origin_recorded": pd.NA,
    "planting_date": pd.NA, "establishment_year": pd.NA, "elevation": np.nan, "elevation_unit": pd.NA, "block": pd.NA,
    "field": pd.NA, "site_prep_or_status": pd.NA, "planting_stock": pd.NA, "thin_year": pd.NA, "stand_uid": pd.NA,
    "field_area_ha": np.nan, "notes": "variable-radius plots"}))
vtk = vt.groupby(["Source", "Install", "Plot", "Date"], dropna=False).size().reset_index()[["Source", "Install", "Plot", "Date"]]
vpl = pd.concat([vtk, vp[["Source", "Install", "Plot"]].merge(vtk[["Source", "Plot"]], on=["Source", "Plot"], how="left", indicator=True)
                 .query("_merge == 'left_only'").drop(columns="_merge")], ignore_index=True)
plots.append(pd.DataFrame({
    "source": "VBAR " + vpl.Source, "installation": vpl.Install, "plot": vpl.Plot, "measure_date": date(vpl.Date),
    "measure_year": year(vpl.Date), "meas_seq": pd.NA, "visit_number": pd.NA, "plot_design": "variable radius",
    "plot_area_ac": np.nan}))
trees.append(pd.DataFrame({
    "source": "VBAR " + vt.Source, "installation": vt.Install, "plot": vt.Plot, "measure_date": date(vt.Date),
    "measure_year": year(vt.Date), "meas_seq": pd.NA, "tree_id": vt.Tree.astype("Int64").astype(str), "stem_id": pd.NA,
    "record_uid": pd.NA, "tree_uid": pd.NA, "species_recorded": vt.Species, "dbh_cm": vt.DBH_cm, "ht_m": vt.HT_m,
    "dbh_recorded": vt.DBH_cm, "dbh_unit_recorded": "cm", "ht_recorded": vt.HT_m, "ht_unit_recorded": "m",
    "status_recorded": pd.NA, "comments": pd.NA,
    "expansion_recorded": pd.to_numeric(vt.EXPF_ha, errors="coerce"), "expansion_unit": "trees per ha (as recorded)"}))

# ---- US Forest Service FIA: every tree on the remeasured Hawaii plots used for koa ----
old = sqlite3.connect(OLD)
fia_inst = pd.read_sql("select distinct Install from stand where Data='FIA'", old).Install
ft = pd.read_csv(KOA / "HI_TREE.csv", low_memory=False); sources.append(("HI_TREE.csv", md5(KOA / "HI_TREE.csv")))
fc = pd.read_csv(KOA / "HI_COND.csv", low_memory=False); sources.append(("HI_COND.csv", md5(KOA / "HI_COND.csv")))
fpl = pd.read_csv(KOA / "HI_PLOT.csv", low_memory=False); sources.append(("HI_PLOT.csv", md5(KOA / "HI_PLOT.csv")))
key = lambda d: d.STATECD.astype(str) + "-" + d.UNITCD.astype(str) + "-" + d.COUNTYCD.astype(str) + "-" + d.PLOT.astype(str)
ft["inst"], fc["inst"], fpl["inst"] = key(ft), key(fc), key(fpl)
ft, fc, fpl = ft[ft.inst.isin(fia_inst)], fc[fc.inst.isin(fia_inst)], fpl[fpl.inst.isin(fia_inst)]
fcs = fc.sort_values("INVYR").groupby("inst").agg(stdorg=("STDORGCD", lambda s: ";".join(sorted({str(int(x)) for x in s.dropna()}))),
                                                   fortyp=("FORTYPCD", lambda s: ";".join(sorted({str(int(x)) for x in s.dropna()})))).reset_index()
fe = fpl.sort_values("INVYR").groupby("inst").ELEV.last()
stands.append(pd.DataFrame({
    "source": "FIA", "installation": fcs.inst, "location": "US Forest Service FIA", "island": pd.NA,
    "origin_recorded": "STDORGCD " + fcs.stdorg, "planting_date": pd.NA, "establishment_year": pd.NA,
    "elevation": fcs.inst.map(fe), "elevation_unit": "ft", "block": pd.NA, "field": pd.NA, "site_prep_or_status": pd.NA,
    "planting_stock": pd.NA, "thin_year": pd.NA, "stand_uid": pd.NA, "field_area_ha": np.nan,
    "notes": "FORTYPCD " + fcs.fortyp}))
fsp = ft.groupby(["inst", "SUBP", "INVYR"]).size().reset_index()
plots.append(pd.DataFrame({
    "source": "FIA", "installation": fsp.inst, "plot": fsp.SUBP.astype(str), "measure_date": pd.NA,
    "measure_year": fsp.INVYR.astype("Int64"), "meas_seq": pd.NA, "visit_number": pd.NA,
    "plot_design": "FIA subplot (24 ft radius) with 6.8 ft microplot", "plot_area_ac": np.nan}))
trees.append(pd.DataFrame({
    "source": "FIA", "installation": ft.inst, "plot": ft.SUBP.astype(str), "measure_date": pd.NA,
    "measure_year": ft.INVYR.astype("Int64"), "meas_seq": pd.NA, "tree_id": ft.TREE.astype(str), "stem_id": pd.NA,
    "record_uid": pd.NA, "tree_uid": pd.NA, "species_recorded": "SPCD " + ft.SPCD.astype("Int64").astype(str),
    "dbh_cm": ft.DIA * IN_CM, "ht_m": ft.ACTUALHT * FT_M, "dbh_recorded": ft.DIA, "dbh_unit_recorded": "in",
    "ht_recorded": ft.ACTUALHT, "ht_unit_recorded": "ft (ACTUALHT)", "status_recorded": "STATUSCD " + ft.STATUSCD.astype("Int64").astype(str),
    "comments": pd.NA, "expansion_recorded": ft.TPA_UNADJ, "expansion_unit": "trees per acre (TPA_UNADJ)",
    "fia_ht_ft": ft.HT, "fia_htcd": ft.HTCD, "fia_cr": ft.CR, "fia_agentcd": ft.AGENTCD, "fia_statuscd": ft.STATUSCD,
    "fia_condid": ft.CONDID}))

stand = pd.concat(stands, ignore_index=True)
plot = pd.concat(plots, ignore_index=True)
tree = pd.concat(trees, ignore_index=True)

readme = pd.DataFrame([
    ("stand", "One row per installation (stand). For PSP this is the PSP installation (PSPcode)."),
    ("plot", "One row per plot measurement: installation, plot, measurement date or year, plot design and area."),
    ("tree", "One row per tree record exactly as it appears in each source: every species, every status, "
             "including dead, missing and not-planted records. dbh_cm and ht_m are unit conversions of the recorded "
             "values; dbh_recorded and ht_recorded keep the value and unit as entered."),
    ("not included", "No coordinates, no ages, no basal area, BAL, SDI, QMD, expansion factors computed by us, or other derived values. "
                     "expansion_recorded holds only an expansion entered in the source (VBAR) or the FIA design value TPA_UNADJ."),
    ("join keys", "source, installation, plot link the tables; tree and plot also share measure_date or measure_year."),
    ("note: PSP height", "PSP_TREE.csv labels height 'HT (cm)' but the values are metres (seedlings 0.5 to 0.8, maximum 28.4); ht_m takes them as metres."),
    ("note: DOFAW", "Five Laupahoehoe PSP 41 records carry a DBH_cm column equal to height in feet times 2.54; dbh_cm here is from the recorded DBH_in. Status is not recorded in the DOFAW files."),
    ("note: Kahikinui", "15 records repeat a TreeID and Stem ID within a visit with different diameters; kept as entered."),
    ("note: VBAR", "Kealia Mauka records (107) have no tree number and no date, and Honaunau records name the installation (H01) but not the plot; kept as entered. Status is not recorded."),
    ("note: large diameters", "Values are as recorded and unedited, including PSP DBH to 201 cm and VBAR DBH to 230 cm."),
    ("note: FIA", "Every tree on the 38 US Forest Service FIA plots (remeasured Hawaii plots used for koa), all subplots, visits, species and status codes. plot is the FIA subplot. fia_* columns are FIADB fields as published."),
], columns=["item", "description"])
src = pd.DataFrame(sources, columns=["file", "md5"]).drop_duplicates()

OUT.unlink(missing_ok=True)
con = sqlite3.connect(OUT)
for name, d in [("stand", stand), ("plot", plot), ("tree", tree), ("readme", readme), ("source_files", src)]:
    d.to_sql(name, con, index=False)
con.close()
print(stand.groupby("source").size().to_string(), "\n", plot.groupby("source").size().to_string(), "\n", tree.groupby("source").size().to_string())
