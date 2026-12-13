"""Revise the koa remeasurement inventory SQLite (2026-11-22) per Ben Rice, 12 Dec 2026.

Removes all US Forest Service FIA records; adds plot coordinates as recorded in the source files,
the basal area factor (BAF) of the variable-radius plots, and a tree count per record (1, since no
source records a count). Recorded values are otherwise unchanged.

Usage: python3 -I this.py <old sqlite> <KoaDatasets_12152025 dir> <out sqlite>
"""
import sqlite3, sys, hashlib, shutil
from pathlib import Path
import numpy as np, pandas as pd

OLD, DS, OUT = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
src = []
def md5(p): return hashlib.md5(Path(p).read_bytes()).hexdigest()
def rd(name, sep=None):
    p = DS / name; src.append((name, md5(p)))
    for s in ([sep] if sep else ['\t', ',']):
        d = pd.read_csv(p, sep=s, encoding='latin-1', low_memory=False)
        if d.shape[1] > 4: return d

c = sqlite3.connect(OLD)
T = {t: pd.read_sql(f'select * from {t}', c) for t in ('stand', 'plot', 'tree', 'readme', 'source_files', 'site')}
c.close()

# 1. drop FIA
for t in ('stand', 'plot', 'tree', 'site'):
    T[t] = T[t][T[t].source != 'FIA'].copy()
T['tree'] = T['tree'].drop(columns=[x for x in T['tree'].columns if x.startswith('fia_')])
T['source_files'] = T['source_files'][~T['source_files'].file.str.startswith('HI_')]

# 2. plot coordinates (decimal degrees, as recorded)
co = []
p = rd('PSP_PLOT.csv'); co.append(pd.DataFrame({'source': 'PSP', 'installation': p.PSPcode.astype(str), 'plot': p.PSP.astype(str), 'latitude': p.Latitude, 'longitude': p.Longitude}))
d = rd('DOFAW_PlotData.csv'); d = d.dropna(subset=['PSP_UID'])
co.append(pd.DataFrame({'source': 'DOFAW', 'installation': d.Location.astype(str) + '-' + d.PSP_UID.astype(int).astype(str), 'plot': d.PSP_UID.astype(int).astype(str), 'latitude': d.Lat, 'longitude': d.Long}))
k = rd('KMR_PSP.csv').drop_duplicates('PSP_UID')
co.append(pd.DataFrame({'source': 'KMR PSP', 'installation': 'KMR', 'plot': k.PSP_UID.astype(str), 'latitude': k.Lat, 'longitude': k.Long}))
k = rd('KMR_Carbon.csv').drop_duplicates('Plot #')
co.append(pd.DataFrame({'source': 'KMR CAR', 'installation': 'KMR', 'plot': k['Plot #'].astype(str), 'latitude': k.Lat, 'longitude': k.Long}))
h = rd('KahikinuiInventory.csv').drop_duplicates('Plot number').dropna(subset=['Plot number'])
co.append(pd.DataFrame({'source': 'Kahikinui', 'installation': 'Kahikinui-' + h['Plot number'].astype(str), 'plot': h['Plot number'].astype(str), 'latitude': h.Lat, 'longitude': h.Long}))
v = rd('Koa_VBAR_PLT.csv', ','); v['Plot'] = v.Plot.astype(str)
co.append(pd.DataFrame({'source': 'VBAR ' + v.Source, 'installation': v.Install.astype(str), 'plot': v.Plot, 'latitude': v.Lat, 'longitude': v.Long}))
co = pd.concat(co).drop_duplicates(['source', 'installation', 'plot'])
n0 = len(T['plot'])
T['plot'] = T['plot'].merge(co, on=['source', 'installation', 'plot'], how='left'); assert len(T['plot']) == n0
# VBAR tree file labels Kealia Makai (K, O) and Waena (W) plots as Mauka; their plot names are unique in Koa_VBAR_PLT.csv
nm = v[~v.Plot.str[0].str.isdigit()].drop_duplicates('Plot', keep=False).set_index('Plot')
miss = (T['plot'].source == 'VBAR Mauka') & T['plot'].latitude.isna() & T['plot']['plot'].isin(nm.index)
T['plot'].loc[miss, 'latitude'] = T['plot'].loc[miss, 'plot'].map(nm.Lat).values
T['plot'].loc[miss, 'longitude'] = T['plot'].loc[miss, 'plot'].map(nm.Long).values
T['plot']['coordinate_note'] = pd.NA
T['plot'].loc[miss, 'coordinate_note'] = 'plot name matches a Kealia ' + T['plot'].loc[miss, 'plot'].map(nm.Source).values + ' plot in Koa_VBAR_PLT.csv; the tree file labels it Mauka'
print('Mauka-labelled plots given coordinates by plot name', int(miss.sum()))

# Kualoa: single-tree plots, coordinates recorded per tree
q = rd('KualoaSingleTreeMeasurements.csv')
qq = pd.DataFrame({'source': 'Kualoa', 'installation': q.Valley.astype(str), 'plot': q.Area.astype(str), 'tree_id': q['Tree #'].astype(str), 'tree_latitude': q.Latitude, 'tree_longitude': q.Longitude}).drop_duplicates(['source', 'installation', 'plot', 'tree_id'])

# 3. BAF (m2 ha-1) of variable-radius plots, from the source documentation
#    Kapapala: 9 m2/ha for basal area tally, 16 m2/ha big BAF; per-tree BAF recorded in Kap_treedata
#    Honaunau: koa measured with 16 m2/ha big BAF (Hon_TreeData), 9 m2/ha basal area tally
#    Kealia Mauka, Kealia Makai, Waena: koa 2 m2/ha, other species 4 m2/ha (Kealia_BA; Waena report 3.2.1)
src.append(('KoaVariableArea_InventoryDatasets_v2_01192026.xlsx', md5(DS / 'KoaVariableArea_InventoryDatasets_v2_01192026.xlsx')))
src.append(('WaenaInventoryReport_09272022_v2.pdf', md5(DS / 'WaenaInventoryReport_09272022_v2.pdf')))
baf_plot = {'VBAR Kap': (16.0, 9.0, '9 m2/ha basal area tally; 16 m2/ha big BAF for measured trees (per-tree BAF on tree table)'),
            'VBAR Honaunau': (16.0, 9.0, '16 m2/ha big BAF for measured koa; 9 m2/ha basal area tally'),
            'VBAR Mauka': (2.0, 4.0, 'koa 2 m2/ha; other species 4 m2/ha'),
            'VBAR Makai': (2.0, 4.0, 'koa 2 m2/ha; other species 4 m2/ha'),
            'VBAR Waena': (2.0, 4.0, 'koa 2 m2/ha; other species 4 m2/ha')}
T['plot']['baf_koa_m2_ha'] = T['plot'].source.map({k: v[0] for k, v in baf_plot.items()})
T['plot']['baf_other_m2_ha'] = T['plot'].source.map({k: v[1] for k, v in baf_plot.items()})
T['plot']['baf_note'] = T['plot'].source.map({k: v[2] for k, v in baf_plot.items()})

tr = T['tree']
tr['baf_m2_ha'] = tr.source.map({'VBAR Honaunau': 16.0, 'VBAR Mauka': 2.0})
kt = pd.read_excel(DS / 'KoaVariableArea_InventoryDatasets_v2_01192026.xlsx', 'Kap_treedata')
kt['BAF'] = pd.to_numeric(kt.BAF, errors='coerce'); kt['Tree #'] = pd.to_numeric(kt['Tree #'], errors='coerce'); kt['DBH (cm)'] = pd.to_numeric(kt['DBH (cm)'], errors='coerce')
kt = kt.dropna(subset=['BAF', 'Tree #', 'DBH (cm)'])
kt['baf_m2_ha'] = (kt.BAF / 4.356).round(1)   # ft2/ac to m2/ha (39.204 -> 9, 69.696 -> 16)
kt['key'] = kt['Plot'].astype(str) + '|' + kt['Tree #'].astype('Int64').astype(str) + '|' + kt['DBH (cm)'].round(1).astype(str)
kap = tr.source == 'VBAR Kap'
key = tr.loc[kap, 'plot'].astype(str) + '|' + tr.loc[kap, 'tree_id'].astype(str) + '|' + tr.loc[kap, 'dbh_cm'].round(1).astype(str)
m = dict(zip(kt.key, kt.baf_m2_ha))
tr.loc[kap, 'baf_m2_ha'] = key.map(m).values
# check against expansion recorded: BAF = EXPF_ha x tree basal area
vb = tr.source.str.startswith('VBAR')
impl = tr.loc[vb, 'expansion_recorded'] * np.pi * (tr.loc[vb, 'dbh_cm'] / 200) ** 2
rel = (impl / tr.loc[vb, 'baf_m2_ha'] - 1).abs()
print('VBAR trees', vb.sum(), 'BAF assigned', tr.loc[vb, 'baf_m2_ha'].notna().sum(), 'max rel diff to EXPF-implied', round(rel.max(), 4))
tr['tree_count'] = 1
n0 = len(tr)
tr = tr.merge(qq, on=['source', 'installation', 'plot', 'tree_id'], how='left'); assert len(tr) == n0
T['tree'] = tr

# 4. readme
rm = T['readme'].set_index('item').description.to_dict()
rm['not included'] = ('No ages, no basal area, BAL, SDI, QMD, expansion factors computed by us, or other derived values. '
    'expansion_recorded holds only an expansion entered in the source (VBAR, trees per ha). US Forest Service FIA records are not included.')
rm['coordinates'] = ('plot.latitude and plot.longitude are plot centers in decimal degrees as recorded in each source file (PSP_PLOT.csv, DOFAW_PlotData.csv, '
    'KMR_PSP.csv, KMR_Carbon.csv, KahikinuiInventory.csv, Koa_VBAR_PLT.csv); the datum is not stated in the sources. Kualoa plots are single-tree plots, '
    'so their coordinates are per tree (tree.tree_latitude, tree.tree_longitude).')
rm['BAF'] = ('Variable-radius plots: plot.baf_koa_m2_ha and plot.baf_other_m2_ha give the basal area factors (m2 per ha) from the source documentation '
    '(KoaVariableArea_InventoryDatasets_v2_01192026.xlsx sheets Kap_Plot Info, Hon_BA, Hon_TreeData, Kealia_BA; WaenaInventoryReport_09272022_v2.pdf section 3.2.1). '
    'tree.baf_m2_ha is the BAF under which each measured tree was tallied (Kapapala per tree as recorded in Kap_treedata, 9 or 16; Honaunau 16; Kealia Mauka 2). '
    'Each equals expansion_recorded times the tree basal area to within rounding (0.7% at most).')
rm['note: VBAR Mauka'] = ('Koa_VBAR_TREE.csv labels the trees of 59 Kealia Makai (K, O) and Waena (W) plots as Mauka; source is kept as recorded, and plot.coordinate_note marks the plots whose coordinates were taken from the Makai or Waena row of the same plot name. Kealia Mauka, Makai and Waena share the 2 m2/ha koa BAF.')
rm['tree_count'] = 'tree.tree_count is the number of trees a record represents; no source records a count, so every record is 1.'
rm.pop('note: FIA', None)
rm['site'] = rm['site'].replace('(310 plots)', '(the 241 non-FIA plots of the 310)')
T['readme'] = pd.DataFrame({'item': list(rm), 'description': list(rm.values())})
T['source_files'] = pd.concat([T['source_files'], pd.DataFrame(src, columns=['file', 'md5'])]).drop_duplicates('file')

if OUT.exists(): OUT.unlink()
o = sqlite3.connect(OUT)
for t, df in T.items(): df.to_sql(t, o, index=False)
o.close()
for t, df in T.items(): print(t, len(df))
