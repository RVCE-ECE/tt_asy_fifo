## How it works

The ZN417Q is a tuned radio frequency (TRF) AM receiver after Ferranti's ZN414/ZN416, in SKY130, with a differential
tap before the detector for an external I/Q (quadrature) mixer. The tuned circuit (a ferrite-rod coil and a capacitor,
off chip) feeds three CMOS inverter gain stages: the first is biased through the coil by its own output, the other two
are AC coupled through 5 pF MiM capacitors, with their gain set by 200 k and 2 M polysilicon resistors. An NMOS source
follower detects the audio (OUT), and automatic gain control (AGC) damps the tuned circuit with a wide low-Vt PMOS as the
signal grows.

The third stage's output, the carrier before the detector, also goes to two inverting unity-gain drivers in series:
TAP is that output inverted (1 M in, 1 M feedback, so the stage it taps is hardly loaded), and TAPN is TAP inverted
again (50 k in, 60 k feedback, which makes up the second driver's loss). TAP and TAPN are in antiphase with matched
amplitude: a balanced pair for a double-balanced mixer, or use TAP alone. Mix it with a local oscillator at 0 and 90
degrees to get I and Q from the one chip. Supply current is about 0.85 mA at 1.8 V.

## How to test

Connect (off chip):

| Pin   | Name | Connect                                                                     |
|-------|------|-----------------------------------------------------------------------------|
| ua[0] | RF in | the top of the tuned circuit (200 uH and 120 pF for 1 MHz), 150 k across it |
| ua[1] | bias | the bottom of the coil, and 1 nF to 0 V                                     |
| ua[2] | detector out | 100 pF to 0 V; 10 k then 3.3 nF to 0 V gives the audio              |
| ua[3] | AGC  | 10 nF to 0 V                                                                |
| ua[4] | TAP  | the carrier before the detector, inverted (about 0.96 V DC: couple it through a capacitor) |
| ua[5] | TAPN | TAP inverted (about 0.76 V DC: couple it through a capacitor)              |

Tune to a medium-wave station, or couple a signal generator (1 MHz, 30 % AM at 1 kHz) loosely into the coil. In
simulation, 1 mV in the tuned circuit gives about 90 mV of audio after the 10 k / 3.3 nF filter, and the AGC holds the
carrier at TAP and TAPN at a few hundred millivolts. Look at TAP and TAPN together on a scope: the same carrier, upside
down from each other.

## External hardware

A ferrite-rod coil and tuning capacitor, the capacitors and resistors above, an audio amplifier for OUT, and an I/Q
mixer (or a scope) on TAP and TAPN.
