# Configurable Exact and Approximate Multiplier with Multiply-Accumulate (MAC)

## **How it works**

This project implements an **8-bit configurable exact and approximate multiplier** with a **32-bit Multiply-Accumulate (MAC) unit**, designed for the Tiny Tapeout SKY-26e shuttle using SKY130 130nm technology.

The design accepts two 8-bit input operands, A and B, and supports two multiplication modes: exact multiplication and approximate multiplication.

In **exact multiplication mode**, the two 8-bit operands are multiplied to generate a mathematically correct 16-bit product.

In **approximate multiplication mode**, the exact multiplication result is rounded to the nearest multiple of 16. This produces a reduced-precision result and demonstrates approximate multiplication.

The mode selection logic selects either the exact or approximate multiplication result and provides it to the output and MAC unit.

The **MAC unit** adds the selected 16-bit multiplication result to a 32-bit accumulator whenever the accumulation enable signal is activated.

The accumulator can be reset independently using a dedicated control input. The design also provides output selection logic to observe either the multiplication product or the accumulated result.

Since the Tiny Tapeout output interface is 8 bits wide, byte selection is used to access the different portions of the 16-bit product and 32-bit accumulator.

The main blocks are:

- **8-bit exact multiplier**
- **8-bit approximate multiplier**
- **Exact and approximate mode selection logic**
- **16-bit product generation**
- **32-bit accumulation unit**
- **Accumulator reset logic**
- **Product and accumulator output selection logic**
- **Output byte selection logic**

The approximate multiplication is implemented using the following rounding operation:

`P = (A × B + 8) & 16'hFFF0`

The design is intended for applications involving configurable multiplication and multiply-accumulate operations, where exact and approximate arithmetic modes can be selected.

## **Input and output pin mapping**

| Signal | Function |
|---|---|
| `ui_in[7:0]` | 8-bit operand input data |
| `uio_in[0]` | Operand selection: 0 = A, 1 = B |
| `uio_in[1]` | Operand load enable |
| `uio_in[2]` | Multiplication mode: 0 = Exact, 1 = Approximate |
| `uio_in[3]` | MAC accumulation enable |
| `uio_in[4]` | Accumulator reset |
| `uio_in[5]` | Output selection: 0 = Product, 1 = Accumulator |
| `uio_in[7:6]` | Output byte selection |
| `uo_out[7:0]` | Selected 8-bit output |

The operand load and accumulation controls are intended to be asserted for one clock cycle at a time.

The external reset signal `rst_n` resets the operand registers and accumulator. The dedicated accumulator reset input resets the accumulator independently without clearing the stored operands.

## **How to test**

1. Apply reset by driving `rst_n` low.
2. Release reset by driving `rst_n` high.
3. Select operand A using `uio_in[0] = 0`.
4. Apply an 8-bit value through `ui_in`.
5. Assert `uio_in[1]` for one clock cycle to load operand A.
6. Select operand B using `uio_in[0] = 1`.
7. Apply the second 8-bit value through `ui_in`.
8. Assert `uio_in[1]` for one clock cycle to load operand B.
9. Select exact multiplication mode using `uio_in[2] = 0`.
10. Select product output using `uio_in[5] = 0`.
11. Verify the exact multiplication result.
12. Select approximate multiplication mode using `uio_in[2] = 1`.
13. Verify the rounded approximate multiplication result.
14. Reset the accumulator using `uio_in[4]`.
15. Assert `uio_in[3]` for one clock cycle to accumulate the multiplication result.
16. Repeat the accumulation operation and verify the accumulated result.
17. Repeat the MAC operation in approximate mode.
18. Select accumulator output using `uio_in[5] = 1`.
19. Use `uio_in[7:6]` to observe the different bytes of the 32-bit accumulator.
20. Verify that accumulator reset clears the accumulated result.

**Example test case:**

When A = 5 and B = 6:

- **Exact multiplication:** 30
- **Approximate multiplication:** 32
- **Two exact MAC operations:** 60
- **Two approximate MAC operations:** 64

The Cocotb testbench in `test/test.py` performs functional verification of the multiplier–MAC design, including exact multiplication, approximate multiplication, accumulation, output selection and accumulator reset.

## **Verification**

The design has been verified through the **Tiny Tapeout SKY-26e implementation flow**.

The verification includes:

- RTL functional simulation
- Exact multiplication verification
- Approximate multiplication verification
- MAC accumulation in exact mode
- MAC accumulation in approximate mode
- Accumulator reset verification
- Output and byte selection
- Gate-level simulation
- Physical-design precheck
- GDS generation
- Layout viewer generation

The RTL and gate-level tests completed successfully. The physical-design precheck also passed, and the final GDS layout was generated through the Tiny Tapeout SKY130 flow.

