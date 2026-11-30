<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works

An 8-bit wide, 32-entry synchronous FIFO with four status flags: full, empty, almost-full and almost-empty.

- Write: when `WR_EN` (uio[0]) is high on a rising clock edge and the FIFO is not full, the byte on `ui[7:0]` is stored.
- Read: when `RD_EN` (uio[1]) is high on a rising clock edge and the FIFO is not empty, the oldest byte appears on `uo[7:0]` just after that edge. `uo[7:0]` holds its value until the next read.
- A write when full or a read when empty is ignored. If the FIFO is empty and both enables are high, only the write happens. If it is full and both are high, only the read happens.

| Flag | Pin | High when (count = bytes stored) |
|---|---|---|
| `FULL` | uio[2] | count = 32 |
| `EMPTY` | uio[3] | count = 0 |
| `ALMOST_FULL` | uio[4] | count >= 28 (4 or fewer free slots) |
| `ALMOST_EMPTY` | uio[5] | count <= 4 |

All four flags come from flip-flops and change on the same clock edge as the write or read that changes the count. `ALMOST_FULL` stays high while `FULL` is high, and `ALMOST_EMPTY` stays high while `EMPTY` is high.

`rst_n` passes through a 2-flop synchronizer. Hold it low for at least 3 clock cycles. After reset, `EMPTY` = 1, `ALMOST_EMPTY` = 1, `FULL` = 0, `ALMOST_FULL` = 0 and `uo[7:0]` = 0.

Inside, it uses one-hot read and write pointers and a 32-bit thermometer-coded occupancy register (bit k is 1 when more than k bytes are stored). Each flag is one bit of that register, so there is no counter or comparator. The storage is 256 plain flip-flops.

## How to test

Use the demo board and step the clock manually from the RP2350, so that each write or read happens exactly once. Holding `WR_EN` high for N clock cycles writes N times.

1. Hold `rst_n` low for a few clocks, then release it and give 2 more clocks. `EMPTY` = 1, `ALMOST_EMPTY` = 1, `FULL` = 0, `ALMOST_FULL` = 0.
2. Write: set `ui[7:0]` to a byte, set `WR_EN` = 1, give one clock pulse, then set `WR_EN` = 0. Repeat for more bytes.
   - After the 1st write, `EMPTY` goes to 0.
   - After the 5th write, `ALMOST_EMPTY` goes to 0.
   - After the 28th write, `ALMOST_FULL` goes to 1.
   - After the 32nd write, `FULL` goes to 1.
3. Read: set `RD_EN` = 1, give one clock pulse, then set `RD_EN` = 0. Read the byte on `uo[7:0]`. Bytes come out in the order they were written. The flags go back in the reverse order: `FULL` clears at 31 bytes, `ALMOST_FULL` at 27, `ALMOST_EMPTY` sets at 4, and `EMPTY` sets at 0.

## External hardware

None. The demo board's DIP switches / RP2350 can drive the inputs, and the outputs can be read by the RP2350 or on the 7-segment display.
