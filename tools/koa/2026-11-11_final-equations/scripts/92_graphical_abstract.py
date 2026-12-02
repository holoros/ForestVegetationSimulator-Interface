"""Build the current koa graphical abstract from released aggregate tables.

Run from the final-equations folder. No plot locations or individual records enter
this figure. The DOI defaults to the concept DOI and may be set with --doi.
"""
import argparse
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--doi", default="10.5281/zenodo.21081014")
    parser.add_argument("--output", default="out/figs_v142/graphical_abstract_current.png")
    args = parser.parse_args()
    data = pd.read_csv("out/v142/scenarios_long_j1.csv")
    cv = pd.read_csv("out/v142/final_byi_cv_summary.csv")
    sel = data[(data.planted == 1) & (data.site_dev == False) &
               (data["var"] == "BA") & (data.year <= 40)].copy()
    assert set(sel.level) == {"lo", "md", "hi"}
    assert len(sel) == 123
    assert set(zip(cv.model, cv.train)) == {
        ("Kona", "with zeros"), ("Kona", "forest only"),
        ("statewide", "with zeros"), ("statewide", "forest only")}

    plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 10})
    fig = plt.figure(figsize=(9.2, 5.2), dpi=300, facecolor="#f9f8f4")
    gs = fig.add_gridspec(1, 2, left=.075, right=.965, bottom=.18, top=.75,
                          width_ratios=[1.18, 1], wspace=.32)
    ax = fig.add_subplot(gs[0, 0]); bx = fig.add_subplot(gs[0, 1])
    for a in (ax, bx):
        a.set_facecolor("#f9f8f4")
        a.spines[["top", "right"]].set_visible(False)
        a.grid(axis="y", color="#dddcd5", lw=.7, zorder=0)

    colors = {"lo": "#a56a32", "md": "#567d5b", "hi": "#174f46"}
    for lev in ("lo", "md", "hi"):
        z = sel[sel.level == lev].sort_values("year")
        byi = round(z.byi.iloc[0])
        ax.fill_between(z.year.to_numpy(), z.p05.to_numpy(), z.p95.to_numpy(),
                        color=colors[lev], alpha=.12, lw=0)
        ax.plot(z.year, z.point, color=colors[lev], lw=2.5,
                label=f"BYI {byi} Mg ha⁻¹")
    ax.set_xlim(0, 40); ax.set_ylim(0, 85)
    ax.set_xlabel("Years from starting tree list")
    ax.set_ylabel("Basal area (m² ha⁻¹)")
    ax.set_title("A  Planted-stand projections", loc="left", fontweight="bold", pad=12)
    ax.legend(frameon=False, fontsize=8.3, loc="upper left")
    ax.text(.02, .03, "Shading: 90% model intervals", transform=ax.transAxes,
            fontsize=8, color="#4b514f")

    order = [("Kona", "with zeros"), ("Kona", "forest only"),
             ("statewide", "with zeros"), ("statewide", "forest only")]
    ys = [3, 2, 1, 0]
    for y, (model, train) in zip(ys, order):
        z = cv[(cv.model == model) & (cv.train == train)].iloc[0]
        color = "#ad6a3f" if train == "with zeros" else "#3e756e"
        bx.barh(y, z.r2, height=.58, color=color, zorder=3)
        bx.text(z.r2 + (.035 if z.r2 >= 0 else -.035), y, f"{z.r2:.2f}",
                va="center", ha="left" if z.r2 >= 0 else "right", fontsize=9)
    bx.axvline(0, color="#4b514f", lw=.9)
    bx.set_xlim(-2.65, .5); bx.set_ylim(-.65, 3.7)
    bx.set_yticks(ys, ["Kona · deployed", "Kona · forest only",
                       "Statewide · deployed", "Statewide · forest only"], fontsize=8.5)
    bx.set_xlabel("Spatially blocked R² on forested plots")
    bx.set_title("B  Mapped BYI transfers weakly", loc="left", fontweight="bold", pad=12)
    bx.text(.02, .03, "20 km blocks · 10 repeat partitions", transform=bx.transAxes,
            fontsize=8, color="#4b514f")

    fig.text(.075, .94, "Koa growth and yield: site response and map validation",
             fontsize=16, fontweight="bold", color="#173e38", va="top")
    fig.text(.075, .875, "Equation system 1.15.1 · current BYI levels and final spatial validation",
             fontsize=10.5, color="#4b514f")
    fig.text(.075, .075, "A: illustrative point projections, not validation.  B: forest-only training is a sensitivity fit, not the deployed BYI map.",
             fontsize=8.4, color="#4b514f")
    fig.text(.075, .045, args.doi, fontsize=8.4, color="#4b514f")
    output = Path(args.output); output.parent.mkdir(parents=True, exist_ok=True)
    fig.savefig(output, dpi=300, facecolor=fig.get_facecolor())
    plt.close(fig)
    print(output)


if __name__ == "__main__":
    main()
