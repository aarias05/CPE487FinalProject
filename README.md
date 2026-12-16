# Star Swarm
**CPE 487 Final Project**

Amy Arias, Rakshita Singh, and Sankalp Khira

We pledge our honor that we have abided by the Stevens Honor System.

## Behavior Description
Star Swarm is our own version of the 1979 arcade game Galaxian, written in SystemVerilog for the Digilent Nexys A7-100T FPGA board. The game shows up on a VGA monitor at 800×600, 60 Hz.

You fly a rocket at the bottom of the screen. At the top there is a swarm of 40 ghosts (5 rows × 8 columns) that sways left and right. Every so often, a ghost breaks out of the swarm and dives at your rocket, steering toward you and dropping bombs. If a diving ghost misses, it wraps around to the top of the screen and flies back to its spot. Shoot every ghost to clear the wave. You have 3 lives, and later waves send more divers, faster, and more often.

The ghosts have eyes that follow you. While your missile is flying, the ghosts in the swarm watch the missile; otherwise, they watch your rocket. Diving ghosts always stare at the rocket, and every ghost blinks about every 4 seconds.

**Attachments needed:** a VGA monitor and VGA cable to show the game, and a Pmod I2S2 module with a speaker or headphones for sound (optional).

<p align="center">
    <img width="600" alt="Full Game" src="https://github.com/user-attachments/assets/70d5f235-82e8-49ef-8dcf-fddb2bfb5ff7" /><br>
    <b>Figure 1. </b>The game running: a ghost exploding, one diving, a missile in the air, and the rocket at the bottom.
</p>

### Game State Machine
The game is run by a finite state machine in `game_fsm.sv` with 5 states:

<p align="center">
<img width="600" alt="GameStateMachine" src="https://github.com/user-attachments/assets/a41f00a5-03ab-40cc-93fe-17f103395028" /><br>
    <b>Figure 2. </b>Game state machine.
</p>


- **Start screen** (`S_ATTRACT`): shows `PRESS FIRE`. Pressing the center button starts a game with 3 lives, score 0 and wave 1.
- **Playing** (`S_PLAYING`): the normal game. The rocket can move and shoot, and the ghosts can dive.
- **Ship hit** (`S_DYING`): the rocket explodes. After a short delay, the game goes back to Playing if you have lives left, or to Game over if that was your last life.
- **Wave clear** (`S_WAVE_CLEAR`): shows `WAVE CLEAR` when every ghost is gone. After a short delay, a new full swarm appears and the wave number goes up (up to wave 9).
- **Game over** (`S_GAME_OVER`): shows `GAME OVER`. After a short wait, pressing the center button starts a new game.

Pressing CPU RESET goes back to the start screen at any time.

<p align="center">
    <img width="600" alt="StartScreen" src="https://github.com/user-attachments/assets/d8394ab1-26cb-4500-923d-0a7d8eff1671" /><br>
    <b>Figure 3a. </b>The start screen. "PRESS FIRE" blinks until you press the center button to start.
</p>

<p align="center">
    <img width="600" alt="GameOver" src="https://github.com/user-attachments/assets/5fef8c10-58de-43b9-957d-c496b8325573" /><br>
    <b>Figure 3b. </b>The game over screen, shown after you lose all 3 lives.
</p>


### Controls
- `BTNL` / `BTNR` / `BTNU` / `BTND`: move the rocket left, right, up, and down
- `BTNC`: fire (only one missile on screen at a time); also starts a game
- `CPU RESET`: back to the start screen
- `SW0`: mute the sound

### Points
| Ghost | In the swarm | While diving |
|---|---|---|
| Gold (top row) | 60 | 150 |
| Violet (2nd row) | 50 | 100 |
| Green (rows 3–5) | 30 | 60 |

A ghost that crashes into the rocket also dies, but you don't get points for it.

## Required Hardware/Software
- Digilent Nexys A7-100T FPGA board
- Micro USB cable
- VGA monitor and VGA cable (or a VGA-to-HDMI adapter)
- Pmod I2S2 plugged into the top row of port JA, plus a speaker or headphones (optional, for sound)
- AMD Vivado Design Suite

<p align="center">
    <img width="600" alt="FullSetup" src="https://github.com/user-attachments/assets/6e020e86-442a-4e77-8838-81e7f3e1b114" /><br>
    <b>Figure 4. </b>Full setup: Nexys A7, VGA monitor, and the Pmod I2S2.
</p>


## System Architecture

<p align="center">
    <img width="600" alt="MainModules" src="https://github.com/user-attachments/assets/6761f2a3-ef1f-419f-acb3-b01dc6704255" /><br>
    <b>Figure 5. </b>How the main modules connect.
</p>


The top-level module, `star_swarm.sv`, connects the board's inputs and outputs to the game. It also generates `frame_tick`, a one-clock pulse at the start of every video frame (60 times a second). All of the game logic only updates on `frame_tick`, so everything moves at a steady speed.

- `clk_wiz_0.sv` turns the 100 MHz board clock into the 40 MHz pixel clock. The whole design runs on this one clock.
- `btn_debounce.sv` cleans up each button so one press only counts once.
- `player.sv` moves the rocket and fires the missile.
- `alien_swarm.sv` handles the swarm moving side to side, diving, bombs, every collision check, and points.
- `game_fsm.sv` is the state machine above. It keeps track of lives, the wave number, and the score in BCD.
- `renderer.sv` decides the color of every pixel: stars, ghosts and their eyes, bombs, missile, rocket, explosions, spare rockets, and text. It uses `sprite_rom.sv` (16×12 pictures of the rocket, ghosts, and explosion) and `font_rom.sv` (5×7 letters).
- `vga_sync.sv` makes the VGA timing signals and tells the renderer which pixel is being drawn.
- `score_display.sv` drives the 8-digit 7-segment display.
- `sound_fx.sv` makes the sound effects and sends them to `dac_if.sv`, which shifts them out to the Pmod I2S2.


https://github.com/user-attachments/assets/0a46a175-37ba-44c9-89cf-61cfb3ad629f

<p align="center">
    <b>Video 1. </b>A short clip of the game being played.
</p>

**How the swarm works:** each ghost sits in a 64×32-pixel cell, and the sprite is drawn at 2× size (32×24). Because the cell sizes are powers of two, the row and column of any pixel (or of the missile tip) are just bit-slices of `x - swarm_x` and `y - swarm_y`. This makes drawing and hit checking cheap, with no division and no loop over all 40 ghosts.

**How diving works:** `alien_swarm.sv` has 3 diver slots. Every so often, a random ghost still in the swarm takes a free slot. It hops up and out, then dives, steering toward the rocket every 4 frames until it passes it. While diving it can drop a bomb (up to 4 bombs on screen).

## Setup and Run Instructions
1. Download or clone this repository.
2. Open Vivado and choose **Tools → Run Tcl Script…**, then pick `create_project.tcl`. This makes the project in a `vivado/` folder with all the source files, the constraints file, the Nexys A7-100T part, and `star_swarm` as the top module.
3. Connect the board to the computer with the micro USB cable, connect the monitor to the VGA port, and (optional) plug the Pmod I2S2 into the top row of port JA.
4. Click **Generate Bitstream**.
5. Open **Hardware Manager → Open Target → Auto Connect → Program Device**.
6. Press the center button to start playing!

When you run the script, Vivado creates a `vivado/` folder with all the project files. We didn't upload it because it's very large, and anyone can make it again by running `create_project.tcl`.

## Inputs and Outputs
These are the ports of the top-level module, `star_swarm.sv`:

```systemverilog
module star_swarm (
    input  logic        clk_in,       // 100 MHz board clock
    input  logic        cpu_resetn,   // CPU RESET button
    input  logic        btnc, btnu, btnd, btnl, btnr,
    input  logic        sw_mute,      // SW0
    output logic [3:0]  VGA_red, VGA_green, VGA_blue,
    output logic        VGA_hsync, VGA_vsync,
    output logic [7:0]  SEG7_anode,
    output logic [6:0]  SEG7_seg,
    output logic [15:0] LED,
    output logic        dac_MCLK, dac_LRCK, dac_SCLK, dac_SDIN
);
```

**Inputs**
- `clk_in`: the 100 MHz clock, turned into 40 MHz by `clk_wiz_0`
- `btnl`, `btnr`, `btnu`, `btnd`: move the rocket
- `btnc`: fire and start
- `cpu_resetn`: reset to the start screen
- `sw_mute` (SW0): mutes the sound

**Outputs**
- `VGA_red`, `VGA_green`, `VGA_blue`, `VGA_hsync`, `VGA_vsync`: the game picture
- `SEG7_anode`, `SEG7_seg`: the 7-segment display, which shows `[lives][wave][score]`
- `LED[15:11]`: light up while U, D, L, R or C is held
- `LED[2:0]`: one LED for each life left
- `dac_MCLK`, `dac_LRCK`, `dac_SCLK`, `dac_SDIN`: sound to the Pmod I2S2 (same wiring as Lab 5)


<p align="center">
    <img width="600" alt="board" src="https://github.com/user-attachments/assets/78fce42a-a8f9-474f-a0e7-1a37d080313b" /><br>
    <b>Figure 6. </b>The 7-segment display after a game over: lives 0, wave 1, score 300.
</p>


Compared to Lab 6, we **added** these inputs: `btnu`, `btnd`, `cpu_resetn` and `sw_mute`. We **added** these outputs: the 16 LEDs and the 4 Pmod I2S2 sound pins. For example, these lines were added to `star_swarm.xdc`:

```tcl
set_property -dict { PACKAGE_PIN M18 IOSTANDARD LVCMOS33 } [get_ports { btnu }];
set_property -dict { PACKAGE_PIN P18 IOSTANDARD LVCMOS33 } [get_ports { btnd }];
set_property -dict { PACKAGE_PIN J15 IOSTANDARD LVCMOS33 } [get_ports { sw_mute }];
set_property -dict { PACKAGE_PIN H17 IOSTANDARD LVCMOS33 } [get_ports { LED[0] }];
set_property -dict { PACKAGE_PIN C17 IOSTANDARD LVCMOS33 } [get_ports { dac_MCLK }];
```

## Modifications
This project was built from two of the course labs:

- **Lab 6 (Pong):** we used `vga_sync`, `clk_wiz_0` and `clk_wiz_0_clk_wiz` (40 MHz pixel clock, 800×600 timing) and the idea of the top-level file.
- **Lab 5 (DAC Siren):** we used `dac_if` (sends samples to the Pmod I2S2) and the timing and triangle wave idea for our sounds. Our `score_display.sv` is based on the Lab 5/6 `leddec16` 7-segment driver, extended to 8 digits.

Everything else is new:
- The ghost swarm, its side-to-side movement, and the eyes that follow you
- Diving ghosts that steer toward you, and bombs
- All collision checks (missile vs. ghost, bomb vs. rocket, ghost vs. rocket)
- The 5-state game FSM with lives, waves and harder levels
- A BCD score with different points for each ghost type
- The 16×12 sprites, the 5×7 font and on-screen messages
- The scrolling, twinkling starfield
- Sound effects: laser "pew", ghost explosion, diving whistle and rocket explosion rumble
- Rocket movement in 4 directions (Pong's bat only moved left and right)

## Development Process and Challenges

### Team Contributions
**Sankalp Khira:** project setup, the top-level file, everything you see on the screen (`renderer`, `sprite_rom`, `font_rom`, starfield, text messages), the VGA and clock files from Lab 6, and the constraints file.

**Amy Arias:** button debouncing, rocket movement and missile (`player`), the game state machine with lives, waves and score (`game_fsm`), and the 7-segment display (`score_display`).

**Rakshita Singh:** the ghost swarm (`alien_swarm`): sway, missile hits, diving, bombs and points, plus the sound effects (`sound_fx`) and the Lab 5 DAC interface (`dac_if`).

### Timeline
- **Week 1 (November 16–22):** Chose to make Galaxian, made the GitHub repo, and split the work into three parts: the screen, the player and game rules, and the ghosts.
- **Week 2 (November 30–December 6):** Set up the project and added the first layer: the scrolling starfield and a rocket we could move with the buttons.
- **Week 3 (December 7–13):**
  - Drew the ghosts with moving eyes, two animation frames, and an explosion.
  - Added the 7-segment display.
  - Made the swarm sway side to side and added missile hits, points, and the score.
  - Added diving ghosts and bombs.
  - Added the game state machine with lives, waves, and the start, wave clear, and game over screens.
  - Added the sound effects using the DAC interface from Lab 5.
  - Tested the full game on the board and cleaned up the code.

### Challenges
**Experimenting with detailed graphics.** Getting the ghosts and explosions to look the way we wanted took a lot of trial and error. We kept tweaking the pictures and colors until they looked right on the screen.
**Trying to match the effects and sounds.** It was hard to get the sounds to feel like an arcade game and play at the right time. We kept adjusting each one until it matched what was happening in the game.

## Bugs and Future Improvements
- Sometimes several sounds play at the same time
- Pressing fire while a missile is still on the screen doesn't work.
- The score is only 24 bits (6 digits), so it starts over at 0 after 999,999.

Ideas for later:
- A high score that stays after the game ends
- Ghosts that dive in groups, like the original Galaxian
- Different levels
- Improve start screen

## AI Assistance
We used Claude to help plan how to split the work, find example projects, troubleshoot problems, convert from VHDL to SystemVerilog, and help implement some features.
