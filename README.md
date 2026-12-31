# Sharp MZ-700 for MiST, SiDi, SiDi128 and Poseidon

[Versión en español](README_es.md)

The Sharp MZ-700 of 1982, European and Japanese, and the MZ-1500 of 1984, with 64 KB of RAM,
the tape recorder, the Quick Disk, two floppy drives, the MZ-1X03 joysticks and the PCG-700 character generator,
for the boards of the MiST family.

It is the Calypso core by Manuel Teira
([teiram/calypso-ports](https://github.com/teiram/calypso-ports/tree/master/sharpmz700),
version 0.4).

| | Poseidon | SiDi128 | MiST | SiDi |
|---|---|---|---|---|
| FPGA | EP4CGX150 | 10CL120 | EP3C25 | EP4CE22 |
| Video | VGA 6 bits | VGA 8 bits | VGA 6 bits | VGA 6 bits |
| Audio | I2S | I2S | sigma-delta | sigma-delta |
| HDMI | – | yes, with sound | – | – |

The video is 15 kHz, PAL at 50 Hz in the European model and NTSC at 60 Hz in the Japanese
ones, and goes through the scandoubler (31 kHz) unless it is disabled
in the firmware settings.

## HDMI (SiDi128)

The SiDi128 build also drives the HDMI connector (ITE IT6613 transmitter), with the
sound. The picture is always doubled, with the scanlines of the OSD, and its pixel clock is always
the 35.45 MHz of the core: 1136 clocks by 624 lines at 50 Hz in the European model, and 1129
by 524 at 60 Hz in the Japanese ones, where a dot is 2 or 3 clocks wide by turns.

- The ARM of the board configures the transmitter over I2C 1 to 2 s after loading the
  core. The core waits in reset 2.5 s at power-on (not after the OSD reset), so that its
  first screen shows up on the TV.
- The HDMI output has a video pipeline of its own (`rtl/hdmi_sidi128.sv`): it is always
  31 kHz whatever the 15/31 kHz option of the VGA output is, its pixel clock is a fixed
  PLL output, and the video timing of the core keeps running through the resets, so
  the TV does not lose sync when the core is reset or the OSD changes. Only *Model* makes it
  sync again, once, when it goes between 50 and 60 Hz. The FPGA never
  resets the transmitter, which would undo the configuration of the ARM.

## Status

Compiles and meets timing on the four boards (MiST with Quartus 13.1, the others with 17.0):

| | MiST | SiDi | SiDi128 | Poseidon |
|---|---|---|---|---|
| Logic elements | 12,316 (50 %) | 12,177 (55 %) | 13,493 (11 %) | 12,254 (8 %) |
| M9K memory blocks | 65 of 66 | 65 of 66 | 70 of 432 | 65 of 720 |
| Worst setup / hold | 2.62 / 0.12 ns | 2.21 / 0.14 ns | 1.93 / 0.11 ns | 2.46 / 0.08 ns |

In simulation the three models start, BASIC runs from the Quick Disk and the MZ-700 loads a
program from a floppy disk. Not tested on the boards yet: reports are welcome.

## How to run

No ROM file is needed. Choose the computer with *Model*, which restarts it:

- **MZ-700**: the European model. It starts in its monitor, 1Z-013A. Programs and languages,
  also BASIC, are loaded from tape or from the Quick Disk.
- **MZ-700 Japan**: the monitor 1Z-009B, the Japanese characters and keyboard, and a picture
  of 60 Hz, for the Japanese programs.
- **MZ-1500**: its successor, sold in Japan. It adds 1024 characters of 8 colors, a palette,
  two sound chips in stereo and the Quick Disk inside. It runs most programs of the MZ-700.

The MZ-1500 starts the Quick Disk. Without a disk it shows a menu: Q for the Quick Disk, C
for the tape and M for the monitor (F, the floppy disk, isn't in the core). Its BASIC is
another version, MZ-5Z001, in `BASIC1500.QD`.

### Tapes

Choose a MZF, M12 or MZT file with *Load Tape* and type `L` and Enter in the monitor.
Programs load at the original speed, about 1200 baud, and most of them start by
themselves. The computer starts and stops the tape. Use *Rewind Tape* to go back to the
start. With *Tape Audio* in On, the sound of the tape is heard.

The Calypso core can also take the tape from the audio input of the board; these boards
have none, so the tape always comes from the file.

### Quick Disk

The MZ-1F11 drive with its interface, the MZ-1E14. Turn it on with *Quick Disk*, which
restarts the computer (the MZ-1500 always has it), and choose a QD file with *Mount Quick Disk*. The first program of
the disk starts by itself. Without a disk, or keeping M pressed after the reset, the
monitor of the interface appears, 9Z-503M: `QD` lists the disk and `QL` and the name loads a
program. It has the commands of the tape too.

A disk has up to 64 KB and is read at the original speed, 8 seconds at most. These are in
`releases/`:

- `BASIC.QD`: BASIC MZ-5Z008, the one for the Quick Disk, with room for programs:
  `SAVE "NAME"`, `LOAD "NAME"` and `DIR`. At the start BASIC runs the program `AUTO RUN`,
  which here defines the function keys and shows some help. Without an `AUTO RUN`, BASIC
  starts with `File not found error`, which is normal.
- `BASIC1500.QD`: BASIC MZ-5Z001, the one of the MZ-1500, with the commands for its
  characters, the palette and the sound chips.
- `GAMES.QD`: a menu with some games.
- `TOOLS.QD`: the utilities of Sharp: `DELETE` removes files, `QDCOPY` formats and copies
  disks and `TRANS` converts files.
- `EMPTY.QD`: a disk with no programs.

BASIC cannot delete or replace files on a Quick Disk; `DELETE` does it. Start it from
`TOOLS.QD`, mount the disk with the files with *Mount Quick Disk* and press Space. In the
list, Y marks a file to delete and N keeps it. F1 loads the files to keep, and F1 again,
when it asks for the destination disk, writes the disk without the marked ones.

`quickdisk/mkqd.py` makes disks from MZF files, with a menu if wanted, extracts them, and
converts the QDF files of the emulators.

### Floppy disks

Two drives with their interface, the MZ-1E05, for the two models of the MZ-700. The interface is
connected while there is a disk in any of the drives. Choose a DSK, D88 or D77 file with *Floppy
Drive 1* and type `F` and Enter in the monitor: the disk starts. With the Quick Disk connected
too, it starts by itself after a reset. Programs can write to the disks, but not format them.

## Keyboard

The letters are capitals without Shift. The symbols are in the places of a US keyboard.

| Key | MZ-700 |
|---|---|
| Enter | CR |
| Esc | BREAK, with Shift to stop programs |
| Tab, F6 | ALPHA |
| Left Alt, F7 | GRAPH |
| Backspace, Delete | DEL, with Shift HOME |
| Insert | INST, with Shift CLR |
| End | Pound |
| F1 to F5 | F1 to F5 |
| Caps Lock | Inverts Shift |

The Japanese models have some differences:

| Key | MZ-700 Japan, MZ-1500 |
|---|---|
| Tab, F6 | Letters |
| Left Alt, F7 | Katakana |
| F8 | Graphics |
| Backslash | Yen |
| ~ | Down arrow |

There the European programs, also `BASIC.QD`, show katakana in the place of the small letters
and have some symbols in other keys: use `BASIC1500.QD` in the MZ-1500.

## OSD

| Option | Notes |
|---|---|
| Load Tape | the tape file (`.MZF`, `.M12`, `.MZT`) |
| Rewind Tape | back to the start of the file |
| Tape Audio | plays the sound of the tape |
| Model | MZ-700, MZ-700 Japan or MZ-1500 (restarts the computer) |
| Quick Disk | connects the interface and the drive (restarts the computer) |
| Mount Quick Disk | the disk (`.QD`) |
| Floppy Drive 1, 2 | the floppy disks (`.DSK`, `.D88`, `.D77`), only in the MZ-700 |
| Floppy Speed | the original one, or 8 times faster |
| Scanlines | darkens alternate lines of the picture |
| PCG-700 | connects the programmable character generator (only in the MZ-700 models) |
| Joystick | MZ-1X03, or Cursor Keys (with the button as Space) for the programs that do not use the joysticks |
| Reset | restarts the computer and rewinds the tape |

The LED lights while a file loads or the motor of the recorder or of the floppy drives runs. `MZ700.info` (in
`releases/`) is the information file for the firmware.

## Changes from the Calypso core

- Safe writes to the SD card (`rtl/user_io_sd.v`): no write goes to a drive without an image, and one that was waiting when
  you change the disk is not done in the new one.
- HDMI output on the SiDi128 (`rtl/hdmi_sidi128.sv`, see above).
- Board top (`rtl/sharpmz700_mist_top.sv`) for the four boards, chosen with a macro in each
  `.qsf`: 27 or 50 MHz clock, 6 or 8 bit VGA, I2S or sigma-delta audio. The PLL gives
  35.45 MHz as on Calypso from 50 MHz, and 35.44 MHz from 27 MHz (MiST, SiDi).
- No *Tape Input* option: these boards have no audio input.
- `SDRAM_CLK` is the memory clock inverted in the DDIO register of the pin; the SDRAM
  controller (`rtl/sdram.sv`) takes the read data on the falling edge and registers it on the next rising one, where
  the Calypso core took the pins (no extra latency).
  `sim/run.sh` tests it against a model of the chip (Icarus Verilog).

## Building

```
git clone --recursive https://github.com/rwmist-devel/SharpMZ700_MiST.git
```

Each board has its project in `boards/<board>/` (`sharpmz700_<board>.qpf`):

- Poseidon, SiDi128, SiDi: Quartus Prime Lite 17.0.
- MiST: Quartus II 13.1 (the last one with Cyclone III).

The PLLs (`pll.v` of each board: 35.45 MHz for the core, 70.91 MHz for the SDRAM) and the
`.qsf` files are generated by `tools/mkboards.py`. The timing constraints are common to
every board (`boards/sharpmz700.sdc`).

GitHub Actions (`.github/workflows/build.yml`) compiles the four boards and keeps the
`.rbf` files as an artifact; a `v*` tag also creates a release.

## Credits

- **Manuel Teira (teiram)**: the Sharp MZ-700 core.
- **Daniel Wallner and others**: the T80.
- **mist-devel**: mist-modules and the MiST firmware.

## Thanks

- To the **[Retro-Wiki](https://www.retrowiki.es) FPGA-dev Team**.
- To **Ron (RetroCripta)**, for his ideas and for testing the builds.

## AI assistance and resources

Parts of this port were developed with the assistance of Claude (Anthropic): code,
simulation and documentation. Access was provided by
[Advanced Computer Trading, S.L.](https://www.actsl.com), which authorised its publication.
Design decisions, integration, hardware testing and the final review were done by the author.

## License

This program is free software: you can redistribute it and/or modify it under the terms of
the GNU General Public License as published by the Free Software Foundation, either version
3 of the License, or (at your option) any later version. See [LICENSE](LICENSE).

Version 3 is needed because the mist-modules files are GPL v3 or later. The top of the Calypso
core is GPL v2 or later; its other files have no notice (calypso-ports has no LICENSE
file), and third-party files keep their own notices. The ROMs of the computers, in
`rom/`, belong to their owners.

## Disclaimer

This project is provided "as is", without warranty of any kind. In no event shall the
authors be liable for any damage arising from its use; use it at your own risk.

---

Port by Shaeon (Carlos Palmero).
