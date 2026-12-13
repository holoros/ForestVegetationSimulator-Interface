"""Update the site table of the koa remeasurement inventory SQLite to koa 1.15.1 BYI (copy of the 2026-11-21 file).

Only site.byi_mg_ha and site.byi_basis change, from site_byi_142.csv (310 plots): BYI recomputed with out-of-bag
predictions at the FIA plots that trained the BYI forests and without 474 duplicate rows of the Eq. 1 frame.
Every other table and column is unchanged. Usage: python3 -I this.py <inventory 2026-11-21 sqlite> <site_byi_142.csv> <out sqlite>
"""
import sqlite3, shutil, sys
import pandas as pd
INV, SITE, OUT = sys.argv[1:4]
shutil.copyfile(INV, OUT)
s = pd.read_csv(SITE, dtype=str); s['BYI'] = s.BYI.astype(float).round(3)
con = sqlite3.connect(OUT)
site = pd.read_sql('select * from site', con)
k = s.set_index(['Data', 'Install', 'Plot']).BYI
key = list(zip(site.model_source, site.model_installation, site.model_plot))
assert all(x in k.index for x in key) and len(site) == len(s) == 310
new = [k[x] for x in key]
old = site.byi_mg_ha.tolist()
for (src, inst, pl), v in zip(key, new):
    basis = 'modeled: statewide or Kona C2 spatial random forest at the plot (koa 1.15.1)'
    if src == 'FIA': basis = 'modeled: out-of-bag prediction of the C2 spatial random forest at a forest training plot (koa 1.15.1)'
    if src == 'Kap': basis = 'modeled: statewide C2 spatial random forest, predicted from plot climate and soils (koa 1.15.1)'
    con.execute('update site set byi_mg_ha = ?, byi_basis = ? where model_source = ? and model_installation = ? and model_plot = ?', (float(v), basis, src, inst, pl))
con.execute("update readme set description = replace(description, '(koa 1.15.0)', '(koa 1.15.1; FIA training plots carry out-of-bag predictions and 474 duplicate rows of the biomass frame were removed)') where item = 'site'")
con.commit()
chk = pd.read_sql('select model_source, byi_mg_ha from site', con)
print('rows', len(chk), '; median ratio new/old', round(float(pd.Series(new).div(pd.Series(old)).median()), 3)); print(chk.groupby('model_source').byi_mg_ha.median().round(1).to_dict())
