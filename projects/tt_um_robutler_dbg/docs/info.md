## How it works

This tile holds test structures for the REDA chip design flow. Each structure is built by one step of the flow, so a measured
fault points at the step that made it. Everything is read through a small SPI register file clocked by `clk`.

- Ring oscillators: five rings of one cell type each (inv_1, inv_4, nand2_1, nor2_1, clkinv_4, 31 stages), four rings with
  60 um of wire per stage on met1, met2, met3 and met4 plus an unloaded reference, two rings that copy the two slowest
  register paths of a REDA-built digital design, a ring whose wires are forced through stacked vias on every metal, and a
  65-stage ring on the separate island supply. One ring at a time drives a divider (16 x 2^k) to `uo[1]` and to a counter
  that counts its edges over a window of `clk` cycles.
- A 16-bit LFSR and signature register (MISR) for an at-speed check of the synthesised logic.
- A scan chain through all of the control logic (`ui[3]`, `ui[4]`, `uo[2]`, with `ui[5]` high), on a REDA-built clock tree.
- Via chains of 200 cuts each (licon on poly with mcon, via) with digital continuity flags on `uio[0..1]` and four-wire
  (Kelvin) access through `ua[0]` and `ua[1]`.
- Two sheet resistors on the same four-wire paths (MODE 3 and 4, continuity flags on `uio[2..3]`): unsilicided n+ poly, three
  straight 1 x 45 um rows in series (135 squares), for the gate poly doping; and n-well, two straight 2 x 44.2 um rows in
  series (44.2 squares) with n+ taps at the ends, for the n-well dose under the floating gates and capacitors.
- A floating-gate nFET with a control gate, beside its reference: two identical nfets 1 / 0.15 um. A's gate has no contact
  to anything (a long met3 line close to the antenna limit, then a 3 / 1 um MOS capacitor to the control gate on `ua[3]`), so
  the charge the process leaves on it is the plasma-charging witness, read as a number; B's gate is driven from `ua[3]`.
- Two floating-gate pFETs for charge-injection and retention experiments, one in thin oxide (1.8 V devices, 4.23 nm) and one
  in thick oxide (5 V devices, 11.75 nm), built the same way: a 1 / 0.5 um pFET whose poly gate has no contact to anything,
  coupled to its drain by a MOS capacitor, with its source and well on `ua[2]` and its drain on the Kelvin pins (MODE 8 thin,
  MODE 7 thick). The same readout and programming for both, so the two oxides compare directly. Only the thin one can be
  erased electrically: its floating gate is also the gate of a minimum thin-oxide tunnelling capacitor (a 0.42 / 0.15 um pFET in its own n-well, source, drain and well joined), whose plate is driven by an
  on-chip charge pump.
- The erase charge pump: a 3-stage Dickson pump from the 1.8 V supply on 5 V (thick-oxide) devices, native nFET diodes and
  MOS capacitors of about 46 fF per stage, clocked by the modulator's comparator clock (1.024 MHz). It runs only while the
  modulator is powered up (CTRL2[5]) and then holds the plate at about 5.5 V (simulation: 5.24 / 5.48 / 5.69 V at the ss, tt
  and ff corners, settled within 0.1 ms); when the modulator is powered down a switch pulls the plate to about 0.1 V within
  2 us. With the plate high, electrons tunnel out of the floating gate through the thin oxide (Fowler-Nordheim), which
  raises its voltage: an electrical erase. Each erase stresses the 1.8 V oxide at 11 to 13 MV/cm, which limits the device to
  roughly 1e5 erase steps.
  If the tunnelling oxide breaks, the failure stays inside this tile. The pump plate connects only to the tunnelling
  capacitor, the gate of the output capacitor (whose channel is the 1.8 V supply), the last pump diode and the discharge
  switch; it reaches no pin. The pump can source at most about 0.1 uA (46 fF x 1.024 MHz x 1.8 V), so a broken tunnelling
  oxide ties the floating gate to the plate: about 5.5 V while the modulator runs, about 0.1 V once it is powered down. The
  thin floating-gate pFET then reads as an ordinary pFET with a fixed gate, and erase stops working (the thick one is not
  connected to the plate). The next oxides in line are
  that pFET's gate (to its source and well on `ua[2]`) and the coupling capacitor (to its drain on the Kelvin pins). Only if
  one of those breaks as well does `ua[2]` or the Kelvin node gain a path: to the pump (at most about 0.1 uA) while the
  modulator runs, or to ground through the discharge switch (two 0.42/0.5 um nFETs in series) while it is powered down. That
  offsets the island current rows and the Kelvin readings, which is why the island rows come before any erase. If the output
  capacitor's oxide breaks, it shorts the plate to the 1.8 V supply. The plate then cannot rise, and the pump's sub-microamp
  current flows back into the supply it came from. Neither case can reach the chip's supply rails beyond this tile's own
  microamps, or touch any other tile.
- A supply island on `ua[2]` with a 64-flop chain and an inverter chain at full placement density.
- Supply taps at the tile centre and edge, and a 4-step load bank, for IR drop through the probe pin `ua[5]`.
- A first-order delta-sigma modulator built from copies of the blocks of the modulator in tt_um_robutler_dsm on this
  shuttle (clock generator, bias, references, decoder, comparator, input selector) and an integrator replica.
  The integrator replica uses the same circuit, capacitor ratios, layout generator, device cells, router and extraction as
  the modulator in tt_um_robutler_dsm on this shuttle, so it shares their systematic errors; it is a separate layout with
  half-size capacitors.
  Its bitstream is on `uo[3]`, its sampling phase on `uo[4]` and the comparator's latch output on `uo[5]`.
- `uo[7]` toggles at `clk` / 256 with no other dependency, and `uo[6]` echoes `ui[7]` through one buffer.

SPI: mode 0, 24-bit frames (write bit, 7 address bits, 16 data bits), SCK at most `clk` / 8, reply in the next frame.
The first read after reset returns the ID 0xDB01.

Expected values for the test structures: expected.json, sha256 `527fc5deae4dab6550b1041ae0687444a1804d48538d8bb63ee182c7c1d9a7c6`.

## How to test

The bring-up programs in `test/bringup/` do every step below on Tiny Tapeout's demo board (`board.py`, MicroPython), and
the same programs run in simulation on the gate-level netlist (`test/bringup/twin/`). This section is what they do.

**Clock, reset and SPI.** Drive `clk` at 1.024 MHz and hold `rst_n` low for at least 3 cycles. SPI is mode 0 on `ui[0]`
SCK, `ui[1]` SDI, `ui[2]` CS_N and `uo[0]` SDO, MSB first, 24-bit frames: a write bit, 7 address bits, 16 data bits. SCK at
most `clk` / 8, CS_N high for at least 4 clocks between frames. The reply to a frame comes out during the next frame: the
address byte it answers (with the write bit for a write), then the register's 16 bits. So a read is two frames of the same
read address, and a write followed by one read frame returns the value as written. The first reply after reset is the ID.

| Addr | Register | Bits |
|---|---|---|
| 0x00 | ID (read) | 0xDB01 |
| 0x01 | CTRL | [4:0] ring select (0 = none), [11:8] divider k, [12] count start, [13] count clear, [14] island enable, [15] signature run |
| 0x02 | GATE | count window in clock cycles (counts down; write it before every count) |
| 0x03 | COUNT (read) | rising edges of the divided ring in the window |
| 0x04 | MISR_SEED | the LFSR: write the seed; reads its state |
| 0x05 | MISR_LEN | run length in clock cycles (counts down) |
| 0x06 | MISR_SIG (read) | the signature |
| 0x07 | PROBE | [3:0] node on `ua[5]`: 1 O1P, 2 O1N, 3 VCM, 4 VBN, 5 VBP, 6 VCN, 7 VCP, 8 VDHI, 9 VDLO, 10 to 13 supply taps (VPWR centre, VPWR edge, VGND centre, VGND edge), 14 Kelvin low node, 15 path from `ua[0]`; 0 off |
| 0x08 | MODE | [3:0] Kelvin structure (1, 2 via chains licon+mcon, via; 3 poly resistor; 4 n-well resistor; 5 floating-gate nFET A, 6 reference nFET B; 7 thick-oxide floating-gate pFET; 8 thin-oxide floating-gate pFET), [4] `ua[3]` on the antenna gates, [5] keepers, [6] chain driver on, [7] driven level |
| 0x09 | STATUS (read) | [3:0] via chain far ends, [4] thick floating-gate pFET drain, [5] thin floating-gate pFET drain (each 1 when it conducts), [7] island chain output, [8] island active, [9] `ui[6]`, [10] `ui[5]`, [11] count overflow, [12] signature busy, [13] signature done, [14] count busy, [15] count done |
| 0x0A | SCRATCH | [7:0] |
| 0x0B | CTRL2 | [3:0] load steps, [4] dither, [5] modulator power up (also runs the erase pump), [6] modulator input to VCM, [7] routing-stress ring to `uio[7]`, [9:8] island chain input (0, 1, clk/16, LFSR), [10] island chain into the signature |

Other pins: `ui[3]` scan enable, `ui[4]` scan in, `ui[5]` test mode (hold low in use), `ui[6]` island I/O enable, `ui[7]`
echo in; `uo[1]` selected ring divided, `uo[2]` scan out, `uo[3]` modulator bit, `uo[4]` its sampling phase, `uo[5]` the
comparator, `uo[6]` echo, `uo[7]` `clk` / 256; `uio[0..3]` via chain ends, `uio[4]` STATUS[5] or STATUS[4], `uio[5]` signature done,
`uio[6]` island chain output, `uio[7]` routing-stress ring / 4096.

**The programs, in order:**

1. `p1_registers`: the first frame after reset returns 0xDB01; every register reads its reset value (0 except the ID);
   SCRATCH, GATE, MISR_SEED, MISR_LEN, PROBE, MODE, CTRL2 and CTRL read back written patterns; writes to ID, COUNT,
   MISR_SIG and unused addresses change nothing; a 23-bit frame is ignored and the next reply starts with 0xEE; `uo[6]`
   follows `ui[7]`; with the clock single-stepped, `uo[7]` rises every 256 clocks.
2. `p2_rings`: for each ring 1 to 16, write CTRL with the ring and its divider k (`expected_values.json`), GATE, wait 40
   clocks, set count start, wait GATE + 8 clocks, read STATUS and COUNT. f = COUNT x 16 x 2^k x 1.024 MHz / GATE. Ring 16
   is on the island: source 1.8 V on `ua[2]` (4 mA limit) and set `ui[6]` first. With no ring selected COUNT stays 0.
3. `p3_signature`: for each (seed, length) of `expected_values.json`: write CTRL2 = 0, MISR_SEED, MISR_LEN, set the run
   bit, wait the length + 8 clocks; STATUS shows done, `uio[5]` is high, MISR_SIG and MISR_SEED equal the model.
4. `p4_scan`: stop the free-running clock, set `ui[5]` and `ui[3]`, shift 192 known bits in on `ui[4]` with one clock step
   each, then shift 200 more steps reading `uo[2]`: the 192 bits come out in order, then zeros. Clear `ui[3]` and `ui[5]`,
   restart the clock, reset, and read the ID.
5. `p5_chains_combs_antenna`: MODE = keepers + chain driver at level 1, then 0: STATUS[3:0] and `uio[3:0]` read 0xF,
   then 0x0. STATUS[5:4] and `uio[4]` follow the floating-gate pFETs (step 9) and are recorded, not judged. MODE = 0x15 and 0x16 put nFET A (floating gate) and B
   on the Kelvin pins with `ua[3]` on the control gate and the gate: sweep `ua[3]` from 0 to 1.8 V (modulator off) and read the
   drain current on `ua[0]` (procedure below).
6. `p6_island`: source `ua[2]` first. CTRL2 chain input = 1 and the island enable bit: STATUS[8] stays 0 until `ui[6]` is
   set. Then after 148 clocks STATUS[7] and `uio[6]` read 1; with input 0 they read 0; with input 1 folded into the
   signature (CTRL2 = 0x0500), seed 0x5EED and length 500 give the model's signature.
7. `p7_load_probe`: PROBE 0 to 15 read back; for PROBE 10 to 13, CTRL2 load = 0, 1, 3, 7, 15 (0 to 4 steps): read `ua[5]`
   at each point. The voltage change per step over the step current is the supply grid resistance to that tap.
8. `p8_modulator`: set `ua[3]` (for example 1.05 V or 0.75 V, DC through at most 500 ohm), write CTRL2 = 0x0020 (power up,
   dither off, input not shorted), capture `uo[3]` on 4,096 rising edges of `uo[4]` after 12 clocks: the density of ones
   is inside 0.617 to 0.717 at 1.05 V and 0.283 to 0.383 at 0.75 V.
9. `p9_floating_gate`: MODE = 8 (thin) or 7 (thick), keepers off, puts one floating-gate pFET on the Kelvin pins. Keep CTRL2[5] (modulator
   power up) at 0 for every read and injection pulse: while the modulator runs, the erase pump is on and raises the gate. With `ua[2]` at 1.8 V, sweep
   `ua[0]` from 0 to 1.8 V with `ua[1]` as the remote sense and read the current: the first curve gives the gate charge the
   process left on it, which is not known in advance. Inject with short pulses at a raised `ua[2]` (at most 3.3 V) with
   `ua[0]` at 0 V, and read the curve after each pulse; then repeat the read over hours and days for retention.
   Erase (thin device only; the thick one has no tunnelling capacitor and keeps its charge): MODE = 0 (the drain floats), `ua[2]` at 1.8 V, keepers off, then power the modulator up (CTRL2[5] = 1) for a
   timed pulse and back down; the pump needs about 0.1 ms to reach its level, then the gate rises by about 0.1 V per 10 ms
   at 5.0 V on the plate and about 0.4 V per 10 ms at 5.5 V (device simulation of the tunnelling, from a gate at -0.5 V;
   the rate falls as the gate rises, so erase is self-limiting). Start with 1 ms pulses, read the curve after each, and
   lengthen them while the step stays below 0.1 V: the `ua[0]` voltage where the current falls to 1 nA moves by
   about -0.13 V per +0.1 V of gate. The plate level depends on the corner (5.2 to 5.7 V), so the step size is measured, not
   assumed. Running the modulator (`p8`) erases the gate in the same way: run `p8` before the floating-gate program or read
   the curve again after it. `ua[2]` is also the island supply: keep `ui[6]` low and the island enable bit clear while it is above
   1.8 V. Both devices share `ua[2]`, so a pulse programs the one whose drain is held at 0 V through its switch (MODE 7 or 8)
   and only stresses the other, whose drain floats. Pulses above 1.8 V are a deliberate stress of 1.8 V devices, and they also
   reach the island's cells: run the island
   rows (`p2` ring 16, `p6`, island current) before any programming. Device simulation of this hookup predicts about 0.1 V per
   1.6 s and 0.3 V in 25 s at 3.3 V (0.16 to 0.22 mA through the switch and pad, whose drop lowers the real voltage), and hours
   to weeks per 0.1 V at 1.8 V for the thin device: use pulses of 1 to 10 s at the highest allowed voltage. The thick device
   programs about 1000 times more slowly at pin voltages (about 5 mV in 10 min at 3.3 V, so hours per 0.1 V) and the model
   predicts no retention loss through thick oxide (the thin device drifts about 10 to 35 mV per day), so the pair separates
   program speed from retention. Both read the same way: the `ua[0]` voltage where the current falls to 1 nA is about
   1.09 - 1.11 x the gate voltage at 0 V, readable for gate voltages of about -0.65 to +0.97 V.

**Floating-gate nFET A against reference B (MODE 0x15, 0x16).** Write CTRL2 power_up = 0 first (`ua[3]` is also the
modulator input) and keep `ua[3]` within 0 to 1.8 V. Hold the drain at 0.1 V (`ua[0]` force, `ua[1]` sense), sweep `ua[3]`
from 0 to 1.8 V and read the current, for A then B. B reaches 1 uA at about 0.71 V (tt). A's gate sits on its charge, coupled
to `ua[3]` by about 0.5 to 0.75 (device simulation, bias dependent), so read A in subthreshold: the `ua[3]` voltage where A
carries 10 nA is about 1.70 / 1.47 / 0.99 / 0.28 V for a starting gate voltage of -0.6 / -0.3 / 0 / +0.3 V (tt; at +0.6 V
and above A already carries 10 nA at 0 V), which covers -0.6 to +0.6 V at every corner. Programming within these pin limits
is channel hot-electron injection with the drain at 1.8 V: about 10 minutes or more per 0.1 V, and no electrical erase.

**Sheet resistors (MODE 3 poly, MODE 4 n-well).** Keepers off. Force a current into `ua[0]` and read `ua[1]` against PROBE 14
on `ua[5]` (the bottom end through the low-side switch): R = (V(`ua[1]`) - V(PROBE 14)) / I. Poly: 100 uA, nominal 6.86 kOhm
(50.8 ohm per square, the corners of the serpentine and the contacts included). N-well: 1 uA, nominal 75 kOhm (1,700 ohm per
square; the kit's low and high corners give 55 to 96 kOhm, the taps add about 0.3 kOhm); then step 0.1 to 10 uA: the
n-well/substrate junction under the bar is reverse biased along it, so R rises with the voltage (an estimated 10 to 30 % by
1.5 V), which gives the doping near the junction.

**Island supply sweep (`p11_island_sweep`), before any floating-gate programming or erase.** MODE 0 with the keepers off
(MODE 7 and 8 add a floating-gate pFET whose source and well are `ua[2]`), CTRL2 = 0 (modulator and erase pump off), `ui[6]`
high. Step `ua[2]` down from 1.8 V in 50 mV steps. The island has no level shifters, so the 1.8 V core reads it only while the
island chain passes a 1 and a 0 (STATUS[7]) and ring 16 is counted: the prediction is down to 0.90 V at every corner (0.85 V
optimistic), set by the core receivers' input threshold. At every step, read the island current with ring 16 on and off with
the board clock stopped (the island's clock, `clk` / 2, would swamp the ring's current below about 0.9 V), averaging the two
clock phases, then with the clock running and with the island off. Where f is still counted, C_eff = (I_on - I_off) / (f x V):
321 fF at 1.8 V (simulation). Below the read limit only the currents remain, and f = (I_on - I_off) / (C_eff(1.8 V) x V). C_eff
falls to about 250 fF at low voltage, so that f reads 13 % low at 0.9 V and 20 to 23 % low below 0.6 V. The inference stops
where the ring's current falls under 5 % of the leakage: about 0.45 / 0.35 / 0.25 V at ss / tt / ff. REDA SPICE of the
layout's island netlist predicts, at tt: ring 16 at 211 MHz (1.8 V), 7.5 MHz (0.9 V), 102 kHz (0.6 V), 620 Hz (0.35 V); island
leakage 3.0 nA at 1.8 V falling to 0.46 nA at 0.35 V. The full table per corner is `island_sweep` in expected_values.json.

**Floating-gate pFETs, expected curves (thin-oxide device, MODE 8, first).** SPICE (ngspice 45, sky130 corner models, 25 C) of the Kelvin switch and the
device on the tile's LVS netlist, `ua[2]` = 1.8 V, `ua[0]` ramped 0 to 1.8 V in 1 ms, the stored charge set as the gate
voltage with `ua[0]` at 0 V. The coupling of the drain to the gate is about 0.5 at a high gate voltage and about 0.9 at a
low one. Injection adds electrons to the gate, which lowers its voltage and raises the current at the same drain voltage.

| Gate at `ua[0]` = 0 V | Current out of `ua[0]` at 0 V, tt / ss / ff | at 0.3 V, tt | `ua[0]` where the current falls to 100 nA, tt |
|---|---|---|---|
| 0.0 V | 48.8 / 39.6 / 57.9 uA | 32.5 uA | 1.68 V |
| 0.3 V | 22.5 / 17.5 / 28.2 uA | 9.3 uA | 0.91 V |
| 0.6 V | 5.8 / 4.0 / 8.2 uA | 0.52 uA | 0.42 V |
| 0.9 V | 0.20 / 0.10 / 0.40 uA | 2 nA | 0.05 V |
| 1.2 V | 1 / 0.4 / 3 nA | off | below 0 V |

Thick-oxide device (MODE 7), same conditions:

| Gate at `ua[0]` = 0 V | Current out of `ua[0]` at 0 V, tt / ss / ff | at 0.3 V, tt | `ua[0]` where the current falls to 100 nA, tt |
|---|---|---|---|
| -0.6 V | 75.3 / 59.9 / 92.0 uA | 59.1 uA | 1.78 V |
| -0.3 V | 54.2 / 41.6 / 68.1 uA | 40.2 uA | 1.74 V |
| 0.0 V | 35.0 / 25.6 / 46.0 uA | 22.9 uA | 1.41 V |
| 0.3 V | 18.8 / 12.5 / 26.7 uA | 9.0 uA | 0.91 V |
| 0.6 V | 6.7 / 3.5 / 11.3 uA | 1.0 uA | 0.47 V |

There is no floating-gate model in the process kit: the curves are a plain pFET at an assumed charge, without gate leakage
or injection, and without the tunnelling capacitor's added load on the gate (about 1 to 2 fF of a gate total near 17 fF), which lowers
the drain coupling slightly. The measurement is the point of the structure (calibration of device simulation).

## External hardware

A source-measure unit with two channels (Kelvin force and sense, and the island supply, which is also the floating-gate
pFET's source), and the demo board's
microcontroller for SPI and the counters.

## Results

Designed with REDA on Robutler (https://robutler.ai). Layout, routing, extraction and sign-off below are REDA's, on sky130A,
except the Tiny Tapeout precheck, which is Tiny Tapeout's own.

| Check | Result |
|---|---|
| Tiny Tapeout precheck (tt-support-tools 41dbb514 and the shuttle's 7d2d2ef5, and the GitHub action) | pass: 17 checks, 0 failures, 0 errors; Magic full DRC count 0; Magic GDS read of the tile with no errors |
| DRC | 0 findings, with certificate replay accepted (445 of 456 rules judged) |
| LVS | match, certificate accepted: 18,819 layout devices, 9,628 nets, including the island supply, the three floating gates and the erase pump |
| Antenna | 0 violations; the floating gate of nFET A carries a met3 line at about 92 % of the antenna limit by design |
| Static timing of the two digital blocks (core and supply island), with signal integrity | met at ss, tt and ff; worst hold +16.3 ps (core) and +12.1 ps (island), both at ff |
| Gate-level simulation of the digital blocks with extracted delays (SDF) | cocotb 8 of 8 tests pass at tt, ss and ff |
| RTL simulation | cocotb 9 of 9 tests pass |
| Delta-sigma modulator, post-layout (tt, capacitance extraction) | bit density 0.660 at 1.05 V and 0.340 at 0.75 V input, equal to the schematic; clean start on the supply ramp |

The analog top is checked by LVS and the post-layout modulator simulation, not by gate-level simulation. Extraction is
capacitance only, so timing and modulator results do not include wire resistance. The ss side of the probe-voltage bands is
not judged, and the supply taps (PROBE 10 to 13) have no expected value. The expected values for the other structures are in
expected.json (sha256 above). Its comb 7 and comb 8 rows describe the two combs that the erase pump and the floating-gate pFETs replaced and do not apply.

### Bring-up programs in simulation

The programs of "How to test", run in the simulation twin: the gate-level netlists of the two digital blocks with the
SDF of each corner (with wire delays; each ring's arcs as the ring prediction takes them), Icarus Verilog, clk 1.024 MHz, analog blocks as behavioural stand-ins. See
`docs/bringup-results.md` for every number.

| Program | tt 25 C 1.80 V | ss 100 C 1.60 V | ff -40 C 1.95 V |
|---|---|---|---|
| `p1_registers` | PASS (49 of 49 checks) | PASS (49 of 49 checks) | PASS (49 of 49 checks) |
| `p2_rings` | PASS (17 of 17 checks) | PASS (17 of 17 checks) | PASS (17 of 17 checks) |
| `p3_signature` | PASS (7 of 7 checks) | PASS (7 of 7 checks) | PASS (7 of 7 checks) |
| `p4_scan` | PASS (3 of 3 checks) | PASS (3 of 3 checks) | PASS (3 of 3 checks) |
| `p5_chains_combs_antenna` | PASS (5 of 5 checks, 2 recorded) | PASS (5 of 5 checks, 2 recorded) | PASS (5 of 5 checks, 2 recorded) |
| `p6_island` | PASS (5 of 5 checks) | PASS (5 of 5 checks) | PASS (5 of 5 checks) |
| `p7_load_probe` | PASS (37 of 37 checks) | PASS (37 of 37 checks) | PASS (37 of 37 checks) |
| `p8_modulator_1.05V` | PASS (2 of 2 checks) | PASS (2 of 2 checks) | PASS (2 of 2 checks) |
| `p8_modulator_0.75V` | PASS (2 of 2 checks) | PASS (2 of 2 checks) | PASS (2 of 2 checks) |
| `p9_floating_gate` | PASS (5 of 5 checks) | PASS (5 of 5 checks) | PASS (5 of 5 checks) |
| `p10_charplan` | PASS (94 of 94 checks, 31 recorded) | PASS (85 of 85 checks, 40 recorded) | PASS (94 of 94 checks, 31 recorded) |
| `p11_island_sweep` | PASS (37 of 37 checks, 89 recorded) | PASS (34 of 34 checks, 92 recorded) | PASS (39 of 39 checks, 87 recorded) |

The twin uses the sign-off SDF with its wire delays and with each ring's arcs as the ring prediction takes them (two cut timing runs; the plain SDF lacks the ring enable gate's feedback arc, which the timing constraints disable to break the loop). Every ring then runs within 1.3 % of its static-timing value at tt, and at ss and ff on that corner's band edge within two counts of the 1,024-clock window, so the twin judges each ring against its own corner's static-timing value within two count steps; on the board, with no corner, the band is the verdict. Every ring oscillates at every corner, and with no ring selected COUNT stays 0.


## Figures

![block diagram](images/block-diagram.svg)

*Block diagram of the tile, drawn from this datasheet.*

![modulator loop](images/modulator-loop.svg)

*The first-order delta-sigma modulator as wired on the tile: comparator input INP on O1N and INN on O1P.*

![sch integrator](images/sch-integrator.svg)

*Switched-capacitor integrator, positive half, drawn from the integrator's SPICE netlist (device sizes and capacitor units as in the netlist).*

![sch kelvin](images/sch-kelvin.svg)

*One Kelvin-switched structure (a 200-cut via chain), drawn from the Kelvin switch netlist. The two nFETs, the sheet resistors and the two floating-gate pFETs use the same switch cell.*

![sch probe mux](images/sch-probe-mux.svg)

*One channel of the 15-channel probe multiplexer, from its netlist.*

![sch load bank](images/sch-load-bank.svg)

*Load bank for the IR-drop probes, from its netlist.*

![island](images/island.svg)

*Supply island: a digital block on its own supply, ua[2].*

![modulator bitstreams](images/modulator-bitstreams.svg)

*Modulator bitstreams from SPICE (ngspice 45), sky130 tt models, 27 C, 1.8 V, 1.024 MHz clock. Post-layout runs use the extracted netlist (capacitance only, no wire resistance); schematic runs are shown for comparison. Bit density from clock 12: 0.660 at 1.05 V and 0.340 at 0.75 V in both; 0.655 with the supply ramp at start-up.*

![modulator density](images/modulator-density.svg)

*Bit density against the ua[3] input, same runs and conditions, with the first-order line for a full scale of plus or minus VDD/4 around VCM = 0.9 V.*

![layout](images/layout.png)

*Layout of the 2x2 tile (334.88 x 225.76 um), all layers, rendered with KLayout from gds/tt_um_robutler_dbg.gds.*

## Simulation (REDA)

Every plot in this section is simulation, not silicon. Each one is drawn from the output of a REDA run: REDA SPICE (reda-spice b9 driving ngspice-45 with the sky130A kit) for the analog parts, and REDA COCO1 (Icarus Verilog and cocotb, run by REDA) for the gate-level digital. "Layout reference netlist" means the netlist the tile's layout is LVS-matched against; "schematic" means a netlist without layout parasitics.

![floating-gate read family](images/sim-fg-read.svg)

*Simulation, not silicon. Thin floating-gate pFET read (MODE 8, keepers off, `ua[2]` = 1.8 V, `ua[0]` ramped 0 to 1.8 V): current out of `ua[0]` at stored gate voltages 0, 0.3, 0.6, 0.9 and 1.2 V. REDA SPICE, sky130A ss / tt / ff, 25 C, layout reference netlist (Kelvin switch, comb 8 and the erase pump with the pump off). The kit has no injection model: a programmed gate is set as its voltage. The table in the floating-gate section comes from the same runs.*

![erase pump](images/sim-erase-pump.svg)

*Simulation, not silicon. Erase pump: CCLK at 1.024 MHz with PD low for 150 us, then CCLK stopped and PD high; `ua[2]` = 0 V, thin floating gate starting at 1.0 V. REDA SPICE, sky130A ss / tt / ff, 27 C, layout reference netlist (erase pump and comb 8). The tunnelling plate settles at 5.21 / 5.45 / 5.67 V and discharges to about 0.12 V. The gate follows the plate by coupling only (+0.12 V while pumped, 0.96 V after): the kit has no tunnelling current, so the charge an erase removes is not in this run.*

![n-well resistor](images/sim-nwell-resistor.svg)

*Simulation, not silicon. N-well resistor through the Kelvin switch (MODE 4): current forced into `ua[0]`, `ua[1]` and the low side (PROBE 14) read at high impedance. REDA SPICE, 27 C, layout reference netlist (Kelvin switch and sheet-resistor cell), kit sections ll / tt / hh (low, typical and high resistor cards with typical transistors): 59.2 / 74.8 / 91.2 kOhm. The card has no voltage coefficient, so the rise with voltage described in the sheet-resistor section is what the measurement adds. The force path drops at most 19 mV at 16 uA and is not in the Kelvin reading.*

![island supply sweep](images/sim-island-sweep.svg)

*Simulation, not silicon. Island supply sweep (`p11_island_sweep` conditions): ring 16 frequency (left) and island leakage with the ring off and the clock stopped (right) against `ua[2]`; the dotted line is the core read limit. REDA SPICE, sky130A ss / tt / ff, 27 C, the layout's gate-level island netlist with the standard-cell transistor netlists; ring nets carry 1.06 fF of wire each and other wires are not modelled.*

![probe multiplexer](images/sim-probe-mux.svg)

*Simulation, not silicon. Probe multiplexer channel 1 on, 1 uA drawn out of PROBE, input swept 0 to 1.8 V. REDA SPICE, sky130A ss / tt / ff, 27 C, layout reference netlist (probe multiplexer cell). On-resistance is 0.3 kOhm at 0 V and 0.7 to 0.9 kOhm at 1.8 V, with a peak near 1 V where both halves of the switch are weak: 2.5 / 5.7 / 17 kOhm at ff / tt / ss. Read the probes with a high-impedance meter.*

![modulator loop and bitstreams](images/sim-modulator.svg)

*Simulation, not silicon. Delta-sigma modulator at `ua[3]` = 0.75 V and 1.05 V, clk 1.024 MHz. Top and middle: integrator output and bits, REDA SPICE, sky130A tt, 27 C, 1.8 V, schematic netlist. Bottom: the density of ones from clock 12, the count `p8_modulator` makes, for the schematic run (grey) and for the post-layout bitstream (extracted capacitance only) as the gate-level netlist of the layout delivers it on `uo[3]` (green; REDA COCO1 with the ss, tt and ff SDF, the same bits at every corner). Shaded: the expected bands.*

![control sequencer](images/sim-sequencer.svg)

*Simulation, not silicon. One counted window: the SPI write of CTRL (ring 2, divider k = 2, count start) after GATE = 24, then the window and the count. REDA COCO1, gate-level netlist of the layout with the tt SDF (cell delays; interconnect delays of at most 23 ps left out), clk 1.024 MHz, SPI at clk / 8. The window lasts 24 clocks, COUNT reaches 7 and STATUS reads count done. The ring itself on `uo[1]` toggles faster than this plot resolves and is not drawn.*
