<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works

Tiny Piano is an 8-key piano covering one octave of the C major scale, from C4 to C5.

Each input is one key. The chip plays the selected note as a square wave and shows its letter on a 7-segment display. It plays one note at a time: the first key pressed is held until it is released. If several keys are pressed at the same moment, the lowest note wins.

The design has three blocks:

- Key selection synchronises the inputs and picks the active note.
- Tone generation divides the 1 MHz clock to produce the note frequency.
- The display decoder drives the 7-segment display.

## How to test

Set the clock to 1 MHz and reset the design. Hold one of the inputs high:

| Input | Note | Frequency (Hz) | Display |
|-------|------|----------------|---------|
| ui[0] | C4 | 261.6 | C |
| ui[1] | D4 | 293.6 | d |
| ui[2] | E4 | 329.6 | E |
| ui[3] | F4 | 349.2 | F |
| ui[4] | G4 | 391.8 | G |
| ui[5] | A4 | 440.1 | A |
| ui[6] | B4 | 494.1 | b |
| ui[7] | C5 | 523.0 | c |

The note plays while the key is held. With no key held, the audio output is low and the display is blank.

## External hardware

- Tiny Tapeout Audio Pmod, or another audio circuit, connected to uo[7]
- 7-segment display on uo[0] (segment a) to uo[6] (segment g)
- 8 push buttons or switches on ui[0] to ui[7]
