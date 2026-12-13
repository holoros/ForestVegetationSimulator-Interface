# 110b_build.py  FVS-HI input database and keyword file for the Bakuzis runs: 2 origins x 5 BYI levels x 4 starting densities,
# each a measured starting list scaled to the starting density, 40 five-year cycles (200 years). Internal test inputs, not a distributed database.
import csv, sqlite3, os
L = list(csv.DictReader(open('lists.csv'))); B = list(csv.DictReader(open('byi_levels.csv')))
DEN = {0: [500, 1000, 2000, 4000], 1: [300, 600, 1200, 2400]}
db = 'run/FVS_Data.db'
if os.path.exists(db): os.remove(db)
c = sqlite3.connect(db)
c.execute('create table FVS_StandInit (STAND_ID text, VARIANT text, INV_YEAR int, BASAL_AREA_FACTOR real, INV_PLOT_SIZE real, BRK_DBH real, NUM_PLOTS int, STDORGCD int, BYI real)')
c.execute('create table FVS_TreeInit (STAND_ID text, PLOT_ID int, TREE_ID int, TREE_COUNT real, HISTORY int, SPECIES text, DIAMETER real, HT real, CRRATIO real)')
key = []; stands = []
for p in (0, 1):
    trees = [r for r in L if int(r['planted']) == p]; tot = sum(float(r['EXPF']) for r in trees)
    lv = [b for b in B if int(b['planted']) == p][0]
    for q in ('p05', 'p10', 'p50', 'p90', 'p95'):
        byi = float(lv[q])
        for n0 in DEN[p]:
            sid = f"{'PL' if p else 'NA'}_{q}_{n0}"; stands.append((sid, p, q, byi, n0))
            c.execute('insert into FVS_StandInit values (?,?,?,?,?,?,?,?,?)', (sid, 'HI', 2000, -1.0, 1.0, 999.0, 1, p, byi))
            for i, r in enumerate(trees):
                tpa = float(r['EXPF']) * n0 / tot / 2.47105
                c.execute('insert into FVS_TreeInit values (?,?,?,?,?,?,?,?,?)', (sid, 1, i + 1, tpa, 1, 'AK', float(r['DBH']) / 2.54, float(r['HT']) / 0.3048, None))
            key += ['StdIdent', sid, 'Database', 'DSNIn', 'FVS_Data.db', 'StandSQL', "SELECT * FROM FVS_StandInit WHERE Stand_ID = '%StandID%'", 'EndSQL',
                    'TreeSQL', "SELECT * FROM FVS_TreeInit WHERE Stand_ID = '%StandID%'", 'EndSQL', 'DSNOut', 'FVSOut.db', 'Summary            2', 'TreeLiDB           2', 'End',
                    'TimeInt            0         5', 'NumCycle          40', 'NoTriple', 'TreeList           0', 'Compute            0', f'BYI = {byi:.6f}', f'STDORGCD = {p}', 'End', 'Process']
c.commit()
open('run/hi.key', 'w').write('\n'.join(key + ['Stop']) + '\n')
with open('stands.csv', 'w') as f:
    f.write('stand,planted,level,byi,n0\n'); [f.write(','.join(map(str, s)) + '\n') for s in stands]
print('stands', len(stands), 'trees', c.execute('select count(*) from FVS_TreeInit').fetchone()[0])
