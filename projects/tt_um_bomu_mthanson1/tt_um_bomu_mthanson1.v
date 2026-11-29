/*
 * Copyright (c) 2026 Mathew Hanson
 * SPDX-License-Identifier: Apache-2.0
 *
 * Analog project: behavioural black box for the TT harness.
 * The real circuit is the hardened macro in gds/ + lef/ (see info.yaml top_module).
 *
 * Analog pin map (ua[], met4, bottom edge of the 1x2 tile):
 *   ua[0] = voutn  amp inverting output
 *   ua[1] = voutp  amp non-inverting output
 *   ua[2] = i_trim  bias-current trim injection at the tail-mirror node (nbias)
 *   ua[3] = vinn   amp inverting input   (through 10k series isolation resistor)
 *   ua[4] = vinp   amp non-inverting input (through 10k series isolation resistor)
 *   ua[5] = (unused)
 *
 * Supply (arrangement-Y): VDPWR = 1.8 V, VGND = 0 V, no VAPWR. The amp's 1.2 V rail is
 * made by a series poly dropper R_B (~263 ohm) carrying the ~2.28 mA tail current
 * (VDD = 1.8 - Itail*R_B). The tail mirror is referenced from the stiff 1.8 V rail via
 * R_bias (~2.0k, decoupled from the dropped node), and ua[4]=i_trim nulls the residual
 * VDD spread (ratio of same-poly R_B/R_bias makes the 0.6 V drop tolerance-robust).
 * Real circuit = hardened macro in gds/ + lef/ (schematic: ../BoMu-tt-sky130a/ip/
 * tt_um_bomu_mthanson1.sch + bomu_tt.sch; golden netlist sim/tt_um_bomu_mthanson1.spice).
 */

`default_nettype none

module tt_um_bomu_mthanson1 (
    input  wire       VGND,
    input  wire       VDPWR,    // 1.8v power supply
//    input  wire       VAPWR,    // 3.3v power supply (unused)
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    inout  wire [7:0] ua,       // Analog pins, only ua[5:0] can be used
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);

    // Purely analog block: drive all digital outputs to a defined state.
    assign uo_out  = 8'b0;
    assign uio_out = 8'b0;
    assign uio_oe  = 8'b0;

    // Silence unused-input warnings in the harness build.
    wire _unused = &{ena, clk, rst_n, ui_in, uio_in, VGND, VDPWR, 1'b0};

endmodule
