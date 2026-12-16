"""Titulaires contre non-titulaires sur SoccerMon (exploratoire, règle validée par Julie le 15/12/2026).
Jour de match : au moins 8 joueuses d'une équipe à plus de 7 km. Rôle : titulaire = 11 plus grandes distances
de l'équipe ce jour-là ; non-titulaire = moins de 5 km ; le reste est écarté. Cycle = jour de match + jours
jusqu'au match suivant de l'équipe (6 au plus). Même joueuse dans les deux rôles (au moins 3 cycles de chaque).
Entrée : data/processed/gps_daily.csv. Sorties : outputs/tables/non_titulaires_*.csv
"""
from pathlib import Path
import numpy as np, pandas as pd
ROOT = Path(__file__).resolve().parents[1]
M = ["total_km", "hi_w_m", "sprint_w_m", "n_acc_high_w", "n_dec_high_w"]
g = pd.read_csv(ROOT / "data/processed/gps_daily.csv", parse_dates=["date"]); g["team"] = g.player.str[:5]
md = g.groupby(["team", "date"]).total_km.apply(lambda s: (s > 7).sum()).reset_index(name="n7")
mdays = md[md.n7 >= 8][["team", "date"]]
m = g.merge(mdays, on=["team", "date"]); m["rk"] = m.groupby(["team", "date"]).total_km.rank(ascending=False)
m["role"] = np.where(m.rk <= 11, "starter", np.where(m.total_km < 5, "non", "mid")); m = m[m.role != "mid"]
nxt = {t: sorted(d.date) for t, d in mdays.groupby("team")}
rows = []
for r in m.itertuples():
    later = [x for x in nxt[r.team] if x > r.date]
    end = min(later[0] if later else r.date + pd.Timedelta(days=7), r.date + pd.Timedelta(days=7))
    w = g[(g.player == r.player) & (g.date > r.date) & (g.date < end)]
    row = {"player": r.player, "role": r.role}
    for k in M:
        row["md_" + k] = getattr(r, k); row["wk_" + k] = w[k].sum(); row["cy_" + k] = row["md_" + k] + row["wk_" + k]
    rows.append(row)
d = pd.DataFrame(rows)
cnt = d.groupby(["player", "role"]).size().unstack(fill_value=0)
keep = cnt[(cnt.starter >= 3) & (cnt.non >= 3)].index
pm = d[d.player.isin(keep)].groupby(["player", "role"]).mean(numeric_only=True)
rng = np.random.default_rng(1); out = []
for c in pm.columns:
    s, n = pm.xs("starter", level="role")[c], pm.xs("non", level="role")[c]
    bs = [n.loc[i].sum() / max(s.loc[i].sum(), 1e-9) for i in (rng.choice(keep, len(keep)) for _ in range(2000))]
    out.append(dict(metric=c, starter=s.mean(), non=n.mean(), ratio=n.sum() / s.sum(),
                    lo=np.percentile(bs, 2.5), hi=np.percentile(bs, 97.5)))
(ROOT / "outputs/tables").mkdir(parents=True, exist_ok=True)
pd.DataFrame(out).round(3).to_csv(ROOT / "outputs/tables/non_titulaires_ratios.csv", index=False)
print(len(keep), "joueuses"); print(pd.DataFrame(out).round(2).to_string(index=False))
