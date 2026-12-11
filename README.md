# Star Swarm

A Galaxian-style shooter for the Nexys A7-100T, built on Lab 6 (Pong) and Lab 5 (DAC Siren). A swarm of ghosts with eyes that follow you sways across the top of the screen, peels off to dive at your rocket, and drops bombs. Shoot them all to clear the wave.

![Gameplay](screenshots/action.png)

| Title screen | Wave clear | Game over |
|---|---|---|
| ![Title](screenshots/attract.png) | ![Wave clear](screenshots/waveclear.png) | ![Game over](screenshots/gameover.png) |

## How it was built: 5 layers (all done)

1. **Layer 1:** a scrolling, twinkling starfield, and a rocket you can fly in four directions and shoot with. ✅
2. **Layer 2:** a 5×8 formation of ghosts that sways back and forth across the top. Their eyes follow the missile while it flies, otherwise they watch the rocket, and every so often they blink. ✅
3. **Layer 3:** missiles destroy ghosts (with a small explosion), and the score shows on the 7-segment display. ✅
4. **Layer 4:** ghosts peel out of the formation and dive at the rocket, steering toward it and dropping bombs. If they miss, they wrap around from the top and fly home. You get 3 lives, with spare rockets shown at the bottom of the screen. A state machine handles the title screen, dying, wave clear and game over. Later waves send more divers, faster, and more often. ✅
5. **Layer 5:** sound effects through the Pmod I2S2 (laser "pew", ghost explosion, diving whistle, rocket explosion rumble) and on-screen text: `PRESS FIRE`, `WAVE CLEAR`, `GAME OVER`. ✅

## Controls

| Board input | Action |
|---|---|
| BTNL / BTNR / BTNU / BTND | move the rocket |
| BTNC | fire (one missile on screen at a time); also starts a game |
| CPU RESET | back to the title screen |
| SW0 | mute the sound |

| Output | Shows |
|---|---|
| VGA | the game at 800×600, 60 Hz |
| 7-segment | `[lives][wave][  score  ]` |
| Pmod I2S2 on JA (top row) | sound, same wiring as Lab 5 |
| LED15–LED11 | light up while U, D, L, R, C are held |
| LED2–LED0 | lives left |

**Points**

| Ghost | In formation | While diving |
|---|---|---|
| gold (top row) | 60 | 150 |
| violet (2nd row) | 50 | 100 |
| green (rows 3–5) | 30 | 60 |

A ghost that crashes into the rocket dies too, but it scores no points.

## Build it in Vivado

1. Open Vivado and choose **Tools → Run Tcl Script…**, then pick `create_project.tcl` from this folder. It creates the project in `vivado/` with every source, the constraints, the testbench, the Nexys A7-100T part, and `star_swarm` as the top module.
2. Click **Generate Bitstream**, then **Open Hardware Manager → Open Target → Auto Connect → Program Device**.

The `vivado/` folder is generated and is not committed (see `.gitignore`), so every teammate makes their own.

## Simulation

`sim/tb_game.sv` plays a whole game on autopilot (sweep left and right, fire whenever the missile is free) and checks:

* the title screen shows `PRESS FIRE` with a full formation,
* BTNC starts a game with 3 lives, and all four direction buttons move the rocket,
* missiles kill ghosts and the BCD score goes up,
* ghosts dive,
* a cleared formation gives `WAVE CLEAR`, then wave 2 with a full formation,
* losing all 3 lives gives `GAME OVER`,
* BTNC starts a fresh game.

It also saves the four screenshots in `screenshots/` (as `.ppm` files in `sim/out/`). To run it, use *Run Behavioral Simulation* in Vivado (`tb_game` is already the simulation top; then type `run all`), or run `.\sim\run_sim.ps1` from PowerShell.

## Files and owners

| File | Who | What it does |
|---|---|---|
| `src/star_swarm.sv` | Sankalp | top level; makes `frame_tick` (one pulse per video frame) |
| `src/renderer.sv` | Sankalp | pixel colours: stars, ghosts and their eyes, divers, bombs, missile, rocket, explosions, HUD, text |
| `src/sprite_rom.sv` | Sankalp | 16×12 bitmaps: rocket, ghost × 2 animation frames, explosion |
| `src/font_rom.sv` | Sankalp | 5×7 letters and the three on-screen messages |
| `src/vga_sync.sv`, `src/clk_wiz_0.sv`, `src/clk_wiz_0_clk_wiz.sv` | Sankalp | from Lab 6 (40 MHz pixel clock, 800×600 timing) |
| `constraints/star_swarm.xdc` | Sankalp | clock, reset, buttons, SW0, VGA, 7-segment, LEDs, Pmod I2S2 |
| `src/btn_debounce.sv` | Amy | button synchronizer + debouncer |
| `src/player.sv` | Amy | rocket movement and missile |
| `src/game_fsm.sv` | Amy | title / playing / dying / wave clear / game over; lives, wave, BCD score |
| `src/score_display.sv` | Amy | 8-digit 7-segment driver (extended Lab 5/6 `leddec16`) |
| `src/alien_swarm.sv` | Rakshita | formation sway, diving, bombs, every collision, points |
| `src/sound_fx.sv` | Rakshita | sound effects (Lab 5 timing and triangle wave, plus noise) |
| `src/dac_if.sv` | Rakshita | from Lab 5: shifts samples out to the Pmod I2S2 |

Everything runs on one clock, the 40 MHz pixel clock. Anything that should happen once per frame checks `frame_tick`.

### How the formation works

Each ghost sits in a 64×32-pixel cell, and the sprite is 32×24 (a 16×12 bitmap drawn at 2×). Because the cell sizes are powers of two, the column and row of any pixel (or of the missile tip) are just bit-slices of `x - swarm_x` and `y - swarm_y`. That makes both the drawing and the collision check cheap, with no division and no loop over 40 ghosts.

### How the eyes work

The eyes aren't in the bitmap. `renderer.sv` paints two 4×4 eyes on every ghost, each with a 2×2 pupil. For each axis it compares the ghost's centre with its target and puts the pupil left, centre or right (and up, middle or down). Formation ghosts look at the missile while it's flying, otherwise at the rocket. Diving ghosts always stare at the rocket. Each formation ghost blinks for 8 frames about every 4 seconds, offset by its position so they don't all blink at once.

### How diving works

`alien_swarm.sv` has 3 diver slots. Every so often a random ghost still in formation takes a free slot. It hops up and out, then dives, steering its horizontal speed toward the rocket every 4 frames until it passes it. While diving it may drop a bomb (up to 4 on screen). A diver that falls off the bottom comes back in from the top and glides home to its empty spot in the formation.
