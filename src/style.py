"""Shared chart style so every figure in the project looks the same."""
import matplotlib.pyplot as plt
import matplotlib as mpl

# Categorical slots, fixed order (validated for colour-blind separation on white)
SERIES = ["#257de0", "#f47230", "#00b894", "#f2a600", "#ee7fac", "#008a17", "#6a4ce2", "#ec4647"]
GREY = "#9c9c9c"
TEXT = "#191919"
TEXT2 = "#666666"
SEQ = "Blues"          # sequential (one hue, light -> dark)
DIV = "RdBu"           # diverging (red <-> blue, neutral middle)

# Colour follows the entity, never its rank
GROUP_COLOR = {"China": SERIES[0], "Advanced economy": SERIES[1],
               "Transshipment hub": SERIES[2], "China+1 alternative": SERIES[3]}


def apply():
    mpl.rcParams.update({
        "figure.dpi": 110, "savefig.dpi": 150, "savefig.bbox": "tight",
        "font.size": 10, "axes.titlesize": 12, "axes.titleweight": "bold", "axes.titlelocation": "left",
        "axes.edgecolor": "#cccccc", "axes.labelcolor": TEXT2, "axes.spines.top": False,
        "axes.spines.right": False, "axes.grid": True, "axes.axisbelow": True, "grid.color": "#ececec", "grid.linewidth": 0.8,
        "xtick.color": TEXT2, "ytick.color": TEXT2, "lines.linewidth": 2,
        "legend.frameon": False, "axes.prop_cycle": mpl.cycler(color=SERIES),
    })


def save(fig, name, folder):
    folder.mkdir(parents=True, exist_ok=True)
    fig.savefig(folder / f"{name}.png")
