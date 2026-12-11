# Star Swarm

A Galaxian-style shooter for the Nexys A7-100T, built on Lab 6 (Pong) and Lab 5 (DAC Siren). We're building it in layers.

## Current version: Layer 1 (moving background + rocket)

A scrolling, twinkling starfield and a rocket you can fly in four directions and shoot with.

| Board input | Action |
|---|---|
| BTNL / BTNR / BTNU / BTND | move the rocket |
| BTNC | fire (one shot per press, one missile on screen at a time) |
| CPU RESET | put the rocket back at the start |
| LED15–LED11 | light up while U, D, L, R, C are held |
| LED0 | on while the missile is flying |

Output is VGA at 800×600, 60 Hz.

## Build it in Vivado

1. Open Vivado and choose **Tools → Run Tcl Script…**, then pick `create_project.tcl` from this folder. It creates the project in `vivado/` with every source, the constraints, the Nexys A7-100T part, and `star_swarm` as the top module.
2. Click **Generate Bitstream**, then **Open Hardware Manager → Open Target → Auto Connect → Program Device**.

The `vivado/` folder is generated and is not committed (see `.gitignore`), so every teammate makes their own.

## Files and owners

| File | Who | What it does |
|---|---|---|
| `src/star_swarm.sv` | Sankalp | top level; makes `frame_tick` (one pulse per video frame) |
| `src/renderer.sv` | Sankalp | pixel colours: stars, missile, ship |
| `src/sprite_rom.sv` | Sankalp | ship bitmap (alien sprites come in Layer 2) |
| `src/vga_sync.sv`, `src/clk_wiz_0.sv`, `src/clk_wiz_0_clk_wiz.sv` | Sankalp | from Lab 6 (40 MHz pixel clock, 800×600 timing) |
| `src/btn_debounce.sv` | Amy | button synchronizer + debouncer |
| `src/player.sv` | Amy | rocket movement and missile |
| `constraints/star_swarm.xdc` | Sankalp | clock, reset, buttons, VGA, LEDs |

Everything runs on one clock, the 40 MHz pixel clock. Anything that should happen once per frame checks `frame_tick`.

## Planned layers

1. **Layer 1:** moving background + rocket ✅
2. **Layer 2:** alien formation that sways across the top (Rakshita)
3. **Layer 3:** shooting aliens, collisions, score on the 7-segment display
4. **Layer 4:** diving aliens and bombs, lives, game state machine
5. **Layer 5:** sound effects through the Pmod I2S2, on-screen text
