## How it works

`tt_um_yangzhou08_mnist` is a complete MNIST handwritten-digit classifier. The host sends the 784 pixels of a
28x28 image, one bit per pixel, and the chip returns the digit (0-9). All neural-network inference, including the
final arg-max, runs on the chip. There are no memories or macros: every weight is constant logic.

**Interface**

| Pin | Name | Description |
|---|---|---|
| `ui_in[0]` | DATA | pixel bit, 1 = ink (`pixel >= 128`) |
| `ui_in[1]` | STROBE | pixel handshake request (4-phase, see below) |
| `ui_in[2]` | START | level; while high the chip aborts everything and prepares for a new image |
| `ui_in[5:3]` | DBG_SEL | bring-up readback: selects the status byte (see below) |
| `ui_in[6]` | DBG_STEP | bring-up readback: a rising edge while DONE = 1 rotates the ten class scores by one |
| `ui_in[7]` | DBG_EN | bring-up readback: 1 = drive `uio[7:0]` with the selected status byte |
| `uo_out[3:0]` | DIGIT | result, valid while DONE = 1 |
| `uo_out[4]` | DONE | the result is valid; held until START or reset |
| `uo_out[5]` | ACK | pixel handshake acknowledge |
| `uo_out[6]` | BUSY | the chip is computing |
| `uo_out[7]` | ERR | sticky: a STROBE edge arrived while the chip could not accept a pixel (busy, or after pixel 783) |
| `uio[7:0]` | DBG | readback byte: outputs only while DBG_EN = 1; otherwise inputs (`uio_oe = 0`, `uio_out = 0`) |
| `uio[0]` | SCAN_EN | input while DBG_EN = 0: scan chain enable (see below). Keep low or undriven for normal use |
| `uio[1]` | SCAN_IN | input while DBG_EN = 0: scan chain data in |
| `uio[2]` | SCAN_OUT | driven by the chip only while the scan chain shifts: scan chain data out |
| `clk` | | clock, any frequency up to 25 MHz (sign-off period 40 ns) |
| `rst_n` | | active-low reset, synchronised inside; hold low for at least 4 clock cycles. Reset also ends scan mode |
| `ena` | | ignored |

## How to test

1. Reset: `rst_n = 0` for >= 4 clock cycles with `ui_in = 0`, then `rst_n = 1`; wait >= 4 cycles. All outputs are 0.
2. New image: pulse START (high for >= 3 clock cycles, then low; wait >= 4 cycles). All outputs are 0. START may be
   used at any time, also in the middle of an image or a computation: it discards everything (recovery).
3. For each of the 784 pixels, row by row from the top-left pixel:
   a. put the pixel on DATA and raise STROBE (DATA must be stable from before STROBE rises until ACK = 1);
   b. wait for ACK = 1 (within 6 clock cycles);
   c. lower STROBE;
   d. wait for ACK = 0. ACK stays high while the chip is busy with this pixel (at most 2895 clock cycles).
4. After the last pixel wait for DONE = 1 (within 20 clock cycles after ACK fell), then read DIGIT. The result is
   held until START or reset.
5. Timeouts for the host: 1 ms for every wait at clock frequencies >= 5.8 MHz. On a timeout or ERR = 1,
   apply reset and repeat the image.

Supported idle gaps: the host may wait any time between any two steps. Keep STROBE low until START has fallen, and
send a START pulse before every image.

**Bring-up readback** (optional; the classification does not depend on it). Leave `ui_in[7:3] = 0` for normal use.
With DBG_EN = 1 the chip drives `uio[7:0]` with the byte selected by DBG_SEL, about 4 clock cycles after a change.
Nothing else may drive the `uio` pins while DBG_EN = 1.

| DBG_SEL | `uio[7:0]` |
|---|---|
| 0 | bits 7..0 of the class score at the head of the score ring (class 0 right after DONE) |
| 1 | `{state[2:0], sub[1:0], 0, score[9:8]}`; state: 0 idle, 2 layer 2, 5 classifier, 6 arg-max, 7 done |
| 2 | `{row[4:0], col[4:2]}` of the next pixel the chip expects |
| 3 | `{col[1:0], tap[3:0], pos[1:0]}` |
| 4 | `{channel[4:0], fpos[2:0]}` |
| 5 | `{fpos[4:3], m, DONE, ERR, BUSY, best[9:8]}` |
| 6 | bits 7..0 of the best score found by the arg-max |
| 7 | the constant `0xA5` (tests the readback path itself) |

Wait at least 4 clock cycles after DBG_EN went low before driving any `uio` pin from the board.

### Serial scan

The chain contains 493 bits. Step the project clock manually during scan.

1. Stop the clock. DBG_EN = 0 for at least 4 clocks, DBG_STEP = 0, nothing driving `uio[2]`.
2. Enter: drive SCAN_EN = 1 and DBG_SEL = 5, give 3 clocks; DBG_SEL = 4, give 3 clocks. The chip still runs
   normally during these 6 clocks; after them only `uio[2]` is driven by the chip and every further clock shifts
   the chain by one. Scan mode needs exactly this sequence (SCAN_EN = 1, DBG_EN = 0, DBG_STEP = 0, DBG_SEL = 5
   directly followed by 4): normal traffic (`ui_in[7:3] = 0`) and the readback (DBG_EN = 1) cannot start it,
   whatever level the `uio` pins have.
3. Shift: before each clock read SCAN_OUT and set SCAN_IN. 493 clocks pass the whole state. Feeding SCAN_OUT
   back into SCAN_IN leaves the state unchanged (dump); feeding other bits loads a new state.
4. Leave: set SCAN_EN = 0 three clocks before the last shift (the pin is synchronised: the chain still shifts
   on the three clocks after SCAN_EN fell). After the last shift the chip continues normally from the state in
   the registers. Release `uio[0]`, `uio[1]`, set DBG_SEL = 0, restart the clock.

## External hardware

None. Only the demo board's RP2040 (or any other host that can drive three inputs and read eight outputs).
