## How it works

**BoMu** is a single-stage differential amplifier: a resistively-loaded NMOS
source-coupled pair (`vinp`/`vinn` into the gates of M1/M2, an 8:1 NMOS tail
current mirror below, poly resistor loads `R_D` to the amp rail, differential
output taken across the drains at `voutp`/`voutn`). Devices are sized by a
$g_m/I_D$ methodology on sky130A with $L = 0.15\,\mu m$. Signed-off operating
point:

| Parameter | Target | Signed-off |
|-----------|--------|-----------|
| Differential DC gain $A_{v0}$ | 10 dB | ~10.1 dB |
| Small-signal bandwidth $f_{-3\mathrm{dB}}$ | 150 MHz | ~155 MHz |
| Differential output swing | 400 mV$_{pp}$ | met |
| Core rail $V_{DD}$ | 1.2 V | 1.2 V @ tt/27 °C |
| Tail current $I_{tail}$ | — | 2.28 mA |

The amplifier core runs at a **1.2 V** rail, but Tiny Tapeout supplies only
`VGND` (0 V) and `VDPWR` (1.8 V). This design makes the 1.2 V rail **on-chip**
(no LDO, no VAPWR): a series poly **dropper `R_B`** (~263 Ω, carrying the full
~2.28 mA tail current) drops 1.8 V → 1.2 V, and the tail mirror is re-referenced
to the stiff 1.8 V rail through **`R_bias`** (~2.0 kΩ) so the bias is decoupled
from the dropped node. Because the 0.6 V drop is set by the *ratio* of two
same-material poly resistors, it tracks well over process.

An **`i_trim`** pin (`ua[2]`) injects a bias-current trim at the tail-mirror node
(`nbias`) to null the residual $V_{DD}$ spread across PVT (authority
≈ 0.7 mV/µA on $V_{DD}$; ≈ ±150 µA covers the ss/ff corner spread). Each input
has a **10 kΩ series poly resistor** (`vinp`/`vinn`) for bench-probe isolation;
the gates draw no DC current, so these do not affect the operating point.

Full schematic, PVT/Monte-Carlo analysis, and DRC/LVS sign-off are in the source
design repository: <https://github.com/Mthanson1/bomu-ieee-sscs/tree/main>.

## How to test

Purely analog block — the digital interface (`ui_in`, `uo_out`, `uio_*`, `clk`,
`rst_n`) is unused and driven to a defined state. Use the analog pins:

| Pin | Signal | Role |
|-----|--------|------|
| `ua[0]` | `voutn` | differential output (inverting) |
| `ua[1]` | `voutp` | differential output (non-inverting) |
| `ua[2]` | `i_trim` | bias-current trim injected at the tail mirror (`nbias`) |
| `ua[3]` | `vinn` | inverting input (through 10 kΩ series resistor) |
| `ua[4]` | `vinp` | non-inverting input (through 10 kΩ series resistor) |

1. Power the tile from the 1.8 V `VDPWR` / `VGND` supply. The on-chip dropper
   sets the amp's 1.2 V rail automatically — no external 1.2 V needed.
2. *(Optional trim)* source/sink current into `ua[2]` to tune $V_{DD}$ to 1.2 V
   across PVT (≈ 0.7 mV/µA; ≈ ±150 µA full range). Leave open for the nominal
   (tt) operating point.
3. Apply a differential small-signal input across `ua[4]` (`vinp`) / `ua[3]`
   (`vinn`) at a valid input common-mode (set externally; gates draw no DC).
4. Measure the differential output across `ua[0]` (`voutn`) / `ua[1]` (`voutp`);
   sweep frequency to observe the ~10 dB gain and ~155 MHz bandwidth.

**Pad bandwidth caveat:** each analog pad has a series analog switch (<500 Ω)
plus ~5 pF, giving a ~64 MHz pole *at the external pin*. The 150 MHz bandwidth is
present on-die but band-limited when observed off-chip through the pad.

## External hardware

None required. Bench setup only: a DC supply for `VDPWR`, a signal/function
generator (or network analyzer) for the differential input, an oscilloscope or
network analyzer on the differential output, and (optionally) a current source
for `ua[2]` trim.
