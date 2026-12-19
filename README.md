# Star Swarm
**CPE 487 Final Project**

Amy Arias, Rakshita Singh, and Sankalp Khira

We pledge our honor that we have abided by the Stevens Honor System.

## Behavior Description
Star Swarm is our own version of the 1979 arcade game Galaxian, written in SystemVerilog for the Digilent Nexys A7-100T FPGA board. The game shows up on a VGA monitor at 800×600, 60 Hz.

As the player, you move as a rocket at the bottom of the screen. At the top of the screen, there is a swarm of 40 ghosts (5 rows × 8 columns) that sway left and right. Every so often a ghost breaks out of the swarm and dives at your rocket, steering toward you and dropping bombs. If a diving ghost misses you, it wraps around to the top of the screen and flies back to its spot. If you shoot the ghost, it disappears. Shoot every ghost to clear the wave. If you are hit you lose a life, which you have 3 of. There are nine waves in total, and each is harder than the last, with faster and more frequent divers.

The ghosts have eyes that follow your player as you move across the screen. While one of your missiles is flying, the ghosts in the swarm watch that instead. Diving ghosts always stare at the rocket, and each ghost blinks about every 4 seconds.

**Attachments needed:** a VGA monitor and VGA cable to show the game, and a Pmod I2S2 module with a speaker or headphones for sound (optional).

<p align="center">
    <img width="600" alt="Full Game" src="https://github.com/user-attachments/assets/e759369e-1a6a-4e9d-b312-cc647c63765f" /><br>
    <b>Figure 1. </b>Displays the game when running. One ghost explodes, one is diving, a missile is in the air, and the rocket remains at the bottom.
</p>

### Game State Machine
The game is run by a finite state machine in `game_fsm.sv` with 5 states:

<p align="center">
<img width="600" alt="GameStateMachine" src="https://github.com/user-attachments/assets/a41f00a5-03ab-40cc-93fe-17f103395028" /><br>
    <b>Figure 2. </b>Game state machine.
</p>

- **Start screen** (`S_ATTRACT`) displays the PRESS FIRE message while waiting for the player to press the center button. Once pressed, a new game begins with 3 lives, a score of 0, and the first wave.
- **Playing** (`S_PLAYING`) represents the main gameplay state. The player can move the rocket and fire missiles while the ghosts move in formation, dive toward the player, and drop bombs. The game remains in this state until the player is hit or all ghosts in the current wave are eliminated.
- **Ship hit** (`S_DYING`) is entered when the player's rocket collides with a diving ghost or bomb. The rocket explosion is displayed, and the game pauses briefly before checking the remaining lives. If the player still has lives remaining, the game returns to the Playing state. Otherwise, it transitions to Game Over.
- **Wave clear** is entered when all 40 ghosts in the current wave have been eliminated. A WAVE CLEAR message appears briefly before the next wave begins. The wave counter increases, and a new full ghost formation is created. The game supports progression through a maximum of 9 waves.
- **Game over** (`S_GAME_OVER`) is entered when the player loses their final life. The GAME OVER message is displayed, and the game waits for the player to press the center button to restart with 3 lives, a score of 0, and wave 1.

State Transitions - The state machine responds to player inputs and game play events. Pressing the center button moves the game from the Start Screen to Playing. During game play a collision with a ghost or bomb triggers the Ship Hit state, while eliminating every ghost triggers Wave Clear. After the explosion delay, the game either returns to Playing if lives remain or enters Game Over if no lives are left. Wave Clear returns to Playing after the next wave is initialized. Game Over remains active until the player presses the center button to begin a new game.

Pressing CPU RESET goes back to the start screen at any time.

<p align="center">
    <img width="600" alt="StartScreen" src="https://github.com/user-attachments/assets/56e33f68-70fc-4905-94b8-112a95dd829d" /><br>
    <b>Figure 3a. </b>The start screen. "PRESS FIRE" blinks until you press the center button to start the game.
</p>

<p align="center">
    <img width="600" alt="GameOver" src="https://github.com/user-attachments/assets/66d7fa0c-eee1-46c8-8b93-5ab7e76b016c" /><br>
    <b>Figure 3b. </b>The game over screen. Shown after you lose all 3 lives.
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
The top-level module, star_swarm.sv, connects the physical board inputs and outputs to the internal game modules.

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
- `clk_in` - Receives the 100 MHz clock from the Nexys A7 board. This clock is passed through the clk_wiz_0 clock wizard to generate the 40 MHz clock used for the VGA display and game logic.
- btnu, btnd, btnl, btnr - The four directional buttons control the player's rocket. BTNU and BTND move the rocket up and down, while BTNL and BTNR move it left and right.
- btnc - The center button is used to fire missiles during gameplay. It also starts the game from the initial start screen.
- `cpu_resetn` - The CPU RESET button resets the game and returns it to the initial start screen. This is an active-low reset input.
- `sw_mute` (SW0): Controls the game's audio. Turning this switch on mutes the sound effects, while turning it off allows them to play.

**Outputs**
- VGA display (`VGA_red`, `VGA_green`, `VGA_blue`, `VGA_hsync`, `VGA_vsync`) - These signals generate the game's graphics on an external monitor. The three 4-bit color outputs determine the red, green, and blue intensity of each pixel, while the horizontal and vertical synchronization signals control the display timing. The game uses an 800 × 600 resolution at approximately 60 Hz.
- Seven-segment display (`SEG7_anode`, `SEG7_seg`) - The eight-digit seven-segment display presents the player's remaining lives, current wave, and score. The display driver controls which digit is active through SEG7_anode and which segments illuminate through `SEG7_seg`.
- LEDs (LED[15:0]) - The board LEDs provide additional game feedback. LEDs 15–11 indicate when the corresponding directional or center button is being pressed (U, D, L, R, and C). LEDs 2–0 represent the player's remaining lives, with one LED illuminated for each remaining life.
- Pmod I2S2 audio (`dac_MCLK`, `dac_LRCK`, `dac_SCLK`, `dac_SDIN`) - These four signals transmit the generated sound effects to the Pmod I2S2 audio module. MCLK provides the master clock, LRCK controls the audio sample timing, SCLK provides the serial clock, and SDIN carries the digital audio data. The audio interface uses the same general connection and timing approach as Lab 5.

<p align="center">
    <img width="600" alt="board" src="https://github.com/user-attachments/assets/78fce42a-a8f9-474f-a0e7-1a37d080313b" /><br>
    <b>Figure 6. </b>The 7-segment display after a game over: lives 0, wave 1, score 300.
</p>

# Port and Constraint Modifications #

Our project was initially based on concepts and components from Lab 5 (Siren) and Lab 6 (Pong). We modified and expanded the top level module ports to support the additional controls and features required by Star Swarm. Compared with the Lab 6 VGA setup, we added the btnu, btnd, cpu_resetn, and sw_mute inputs. We also added the 16-bit LED output and four Pmod I2S2 audio outputs to provide button feedback, display remaining lives, and generate the sound effects.

In addition to modifying star_swarm.sv, we updated star_swarm.xdc, the constraints file that connects the logical input and output ports in the SystemVerilog design to the physical pins on the Nexys A7 board. 

Compared to Lab 6, we **added** these inputs: `btnu`, `btnd`, `cpu_resetn` and `sw_mute`. We **added** these outputs: the 16 LEDs and the 4 Pmod I2S2 sound pins. These lines were added to `star_swarm.xdc`:

```tcl
set_property -dict { PACKAGE_PIN M18 IOSTANDARD LVCMOS33 } [get_ports { btnu }];
set_property -dict { PACKAGE_PIN P18 IOSTANDARD LVCMOS33 } [get_ports { btnd }];
set_property -dict { PACKAGE_PIN J15 IOSTANDARD LVCMOS33 } [get_ports { sw_mute }];
set_property -dict { PACKAGE_PIN H17 IOSTANDARD LVCMOS33 } [get_ports { LED[0] }];
set_property -dict { PACKAGE_PIN C17 IOSTANDARD LVCMOS33 } [get_ports { dac_MCLK }];
```

## Modifications to Existing Lab Code
Our project was developed primarily using original code written by our group. We did not incorporate any complete game implementations or external code from third party online sources. Instead, we used selected components from Lab 5 (Siren) and Lab 6 (Pong), as a foundation.
The components we reused or adapted included

- Lab 6 - Pong: We incorporated the clock wizard and `vga_sync.sv` to establish VGA timing and generate the pixel coordinates required for the display. We retained the original VGA synchronization functionality but developed an entirely new rendering system to display the game's graphics and moving objects.

- Lab 5 - Siren: We included the audio timing approach and `dac_if.sv` to communicate with the Pmod I2S2 audio module. We used these components for developing our own sound effects rather than retaining the original siren functionality.

- Seven-Segment Display: We used the seven-segment display driver concept from Labs 5 and 6 and extended it through `score_display.sv` to display the player's remaining lives, current wave, and six-digit score across all eight digits.

## Original Code Development | Five Layers
We built the game in 5 layers, testing each on the board before adding the next. That way 
something always worked, and a bug was always in the newest layer.

## Layer 1: Moving Background and Player Controls
We started off by incorporating the clock wizard and `vga_sync.sv` from Lab 6 to establish VGA synchronization. We then created our own renderer.sv module to work out what colors should be displayed at each pixel. We programmed a scrolling and twinkling starfield background for the game. Each pixel's position is processed through a hash calculation to determine whether it should display a star. We also used the frame counter `frame_cnt` to make the stars slowly move downward by subtracting the frame count from their vertical positions.

Next, we developed `btn_debounce.sv` and player.sv to implement the player's controls. The button debouncing module synchronizes the physical button inputs using two flip-flops and requires each input to remain stable for around 13 milliseconds before registering a press. This prevents button pressing fluctuations from causing unintended repeated inputs.

Within player.sv, we programmed the spaceship's movement in four directions and restricted it to a designated area near the bottom of the screen. The spaceship moves four pixels per frame horizontally and three pixels per frame vertically. We also implemented the missile firing function where players can shoot one missile at a time at 12 pixels per frame using the center button.

In Lab 6, the original Pong game updated its game logic using `v_sync`. We modified this approach by keeping the entire design on one 40 MHz clock and generating a one clock pulse called `frame_tick` at the beginning of each frame. All game objects update only when this signal is high. This provides consistent movement speeds while avoiding potential clock-domain synchronization problems caused by using multiple clocks.

## Layer 2: Ghost Formation and Custom Graphics
We created the enemy formation at the top of the screen with 40 ghosts arranged in five rows and eight columns. The formation is controlled by `alien_swarm.sv`, which maintains the positions and alive status of individual enemies. The ghosts move horizontally together, shifting one pixel per frame between x-coordinates 32 and 288. When the formation reaches either boundary, its direction reverses. This does not include ghosts currently moving away from the cluster to attack the player.

To manage the enemies efficiently, we divided the formation into cells of 64 × 32 pixels. Using the pixel's position relative to the formation's upper-left corner, we programmed coordinate calculations that determine which row and column contain a particular pixel. This allows the system to identify each ghost without requiring separate collision checks against all 40 of them.

`Sprite_rom.sv`, contains the bitmap data for the spaceship, ghosts, and explosions. Each sprite is represented by a 16 × 12 bitmap, where a value of 1 represents a visible pixel and a value of 0 represents a transparent pixel. We programmed the rendering logic to enlarge the sprites by a factor of two when displaying them on the screen. The ghost sprites contain two animation frames, alternating every 16 frames, with their arms positioned differently to simulate movement.

Initially, we implemented generic alien graphics, but later changed the designs into ghosts. We programmed the ghosts' eyes to follow the player's missile when one is active, and follow the spaceship when no missiles are fired. Their pupils can move between different horizontal and vertical positions depending on the location of their target. We also implemented blinking animations, with individual ghosts blinking at slightly different times so that the entire formation does not blink simultaneously.

## Layer 3: Missile Firing, Collision Detection, and Scoring
We programmed the collision detection logic to determine whether the tip of the player's missile overlaps a moving ghost. We calculated the missile's position relative to the enemy formation at the top of the screen, and used its coordinate bits to identify the corresponding row and column. If the missile is within a ghost's 32 × 24 pixel area and that ghost is still alive, a collision is registered. When a collision occurs, the ghost is removed from the formation. An explosion animation also occurs after the ghost disappears. We also developed the logic to prevent destroyed ghosts from being hit more than once and boosting player points inaccurately.

A `score_keeper` module was made to manage the score and wave count. We programmed different point values depending on the enemy's position within the beginning formation. The ghosts in the top row are worth 60 points, the ghosts in the second row are worth 50, and the remaining teal ghosts are worth 30 points. We also developed the initial function for displaying the score through the Nexys A7's seven-segment display. The score is stored using binary-coded decimal (BCD), where each four bit group represents an individual decimal digit. We implemented digit by digit addition, including the addition of 6 when a digit exceeds 9, to maintain valid BCD values.

## Layer 4: Game State Management of Moving Parts and Board Data
Within `alien_swarm.sv`, we programmed three available diving enemy slots, each controlled by its own state machine. These state machines manage the movement of ghosts as they do one of three actions. These actions are leaving the top formation (Peel), diving toward the spaceship (Dive), or returning to the formation if they both fail to hit the player and have not been hit themselves (Return). While the ghosts remain in the formation they are considered in the state Free.

We implemented a 16-bit linear feedback shift register (LFSR) to generate somewhat random selections for which ghosts leave the formation and when they begin diving. A randomly selected ghost first moves upward and outward during the Peel state for around 20 frames. It then enters the Dive state, moving down toward the spaceship at around 3-5 pixels per frame. Its horizontal movement adjusts toward the player's position every four frames. If it misses the spaceship, it enters the Return state and moves toward its original formation position.

Additionally, the enemy bomb system we created allows diving ghosts to release projectiles at the player while descending. They travel downward at five pixels per frame and up to four bombs can be active simultaneously. A diving enemy can release a bomb while between vertical positions 150 and 400, with a 24 frame delay between bomb drops. Before Wave 3, a maximum of two enemies can dive simultaneously. At Wave 3 and after, three enemies may dive. Diving speed also increases at Waves 3 and 6, while the time between enemy attacks decreases as the wave number increases. We then expanded collision detection within `alien_swarm.sv` to account for the new enemy behaviors. The module checks collisions between player missiles and diving enemies, player missiles and the remaining formation, diving enemies and the spaceship, and enemy bombs and the spaceship. It generates signals such as `missile_hit`, `kill_pulse`, `kill_points`, `ship_hit`, and `wave_clear` to communicate these events to the other game modules. 

We replaced the smaller `score_keeper` module with a more comprehensive five-state finite state machine (`game_fsm.sv`) responsible for managing the entire game. Its states include Start, Playing, Ship Hit, Wave Clear, and Game Over. We programmed the transitions between these states based on button inputs by the player, in-game collisions, remaining number of lives, and the number of surviving enemies. If the spaceship is hit by an enemy or bomb, the game transitions to the Ship Hit state and displays an explosion animation. If the player has lives remaining the game continues. Otherwise, the game transitions to Game Over. When all 40 ghosts are eliminated, the game enters the Wave Clear state before moving to the next wave. Finally, we extended the seven-segment display function through `score_display.sv` to use all eight digits of the Nexys A7 display. The display shows the player's remaining lives, current wave, and six-digit score.

## Layer 5: Sound Effects and On-Screen Messages
We developed `sound_fx.sv` to generate four different sound effects, including a triangle wave laser sound that sweeps downward when the player fires, a fading white noise burst when a ghost is destroyed, a falling whistle that repeats while an enemy dives, and a low rumbling noise when the spaceship explodes. We programmed separate timers for each effect, allowing the sounds to play for different durations. We also incorporated an LFSR to generate the noise used in the explosion effects. The audio signals are combined and limited to a 16-bit output range. They are transmitted through `dac_if.sv` to the Pmod I2S2 audio module. The DAC interface was adapted from Lab 5. A mute function was also implemented, controlled by switch 0 on the Nexys A7 board.

Finally, we developed `font_rom.sv` to display messages on the VGA screen. It uses a message number and character position to determine which letter to display and then retrieves the corresponding bitmap row. We included the messages "PRESS FIRE," "WAVE CLEAR," and "GAME OVER." The text is enlarged by a factor of four to make it visible on the screen, and the starting message blinks to indicate that the player can begin playing the game.

### Sprites

We drew the sprites in Piskel, a free online pixel-art editor, on a 16×12 canvas, and then copied each row of pixels into `sprite_rom.sv`. Every sprite in the game is a 16×12 grid of on/off pixels. Each row of the grid is one 16-bit binary number (1 = pixel on, 0 = off), and the renderer draws each pixel at 2× size, so a sprite is 32×24 on screen. The colors are not stored in the sprite: `renderer.sv` picks them by row, which is how one ghost drawing becomes the gold, violet and green ghosts. The eyes are not part of the bitmap either. The renderer draws two 4×4 white eyes on top of the body with a 2×2 pupil that moves toward the rocket (or the missile), and swaps them for a thin line to blink.

<p align="center">
    <img width="600" alt="SpriteSheet" src="images/sprites/sprite_sheet.svg" /><br>
    <b>Figure 7. </b>All of the sprites in the game (ghosts, rocket, and explosion). Ghost can be one of three different colors. Shown above with their different animation frames (the eyes looking left, right, down, or blinking).
</p>

<p align="center">
    <img width="400" alt="GhostEyes" src="images/sprites/ghost_eyes.gif" /><br>
    <b>Figure 8. </b>The ghost's eyes moving. The pupil can be in 3 positions across and 3 positions up or down. Each ghost blinks about every 4 seconds.
</p>

## Individual Contributions

**Sankalp Khira - Graphics and System Architecture**

- Developed the top-level module. It manages board inputs and outputs, and generates the `frame_tick` signal (`star_swarm.sv`).
- Developed the rendering logic responsible for determining the color of each pixel displayed on the VGA monitor (`renderer.sv`).
- Created the sprite lookup table containing bitmap images for the spaceship, animated ghosts, and explosions (`sprite_rom.sv`).
- Developed the character lookup table used to display messages such as "PRESS FIRE," "WAVE CLEAR," and "GAME OVER” (`font_rom.sv`).
- Configured the Nexys A7 board's pin assignments and created a Tcl script to automate Vivado project setup. Also incorporated the clock wizard and `vga_sync.sv` from Lab 6 (`star_swarm.xdc` and `create_project.tcl`).

**Amy - Player Controls and Game Management**

- Developed the button debouncing logic to prevent button pressing from registering as multiple inputs (`btn_debounce.sv`).
- Developed the spaceship movement and missile firing functionality, including movement restrictions and missile positioning (player.sv).
- Developed the five-state finite state machine responsible for managing player lives, scoring, wave progression, and game over screen conditions (`game_fsm.sv`). Includes 5 states (Start screen ( `S_ATTRACT` ), Playing, Ship hit ( `S_DYING` ), Wave clear, Game over). Start → Playing on the centre button (3 lives, score 0, wave 1). A hit → Ship hit for 120 frames (2s long, the explosion shows for the first 48), then back to Playing with one fewer life, or Game over at the last life. All ghosts gone → Wave clear for 150 frames (2.5 s), then the next wave, up to 9. In Game over the button is ignored for 60 frames (1 s) so a held fire button doesn't restart by accident. It pulses `new_wave` (rebuild the swarm) and respawn (re-centre the rocket), and outputs a message for the text.
- Extended the seven-segment display to 8 digits to show the player's lives (digit 7), current wave (digit 6), and score (digits 5 to 0) (`score_display.sv`).

**Rakshita - Enemy Behavior, Collision Detection, and Sound**
- Developed the main enemy-control module responsible for managing the formation and movement of all 40 ghosts, as well as their individual alive/dead states. Implemented the horizontal side-to-side movement of the ghost formation and the randomized selection of enemies that leave the formation to dive toward the player (`alien_swarm.sv`).
- Developed the diving enemy state machines, including the peeling, diving, and returning behaviors, with movement adjustments based on the player's rocket position (`alien_swarm.sv`).
- Added wave-based difficulty adjustments such as increasing the number of simultaneous diving enemies and their movement speed (`alien_swarm.sv`).
- Developed collision detection between missiles, ghosts, diving enemies, bombs, and the player's rocket. Generated the corresponding hit signals, scoring events, and wave completion signal (`alien_swarm.sv`).
- Developed the sound-effects module to generate and mix the audio effects for missile firing, ghost explosions, rocket explosions, and diving enemy sounds. Used an LFSR for noise generation and implemented audio timing and 16-bit output clipping (`sound_fx.sv`). Incorporated the dac_if.sv module from Lab 5 to transmit the generated audio samples to the Pmod I2S2 and added the SW0 mute control.

## Timeline

**Week 1 (November 16–22)**

During this time, we decided on what game we were going to recreate in Vivado and made the initial GitHub repository where each of us could start making contributions. We then divided the project into three sections, including the VGA display and graphics, the player controls and game mechanics, and the ghost enemies and their behavior. This gave each team member a clear starting point while allowing us to integrate our work as the project progressed.

**Week 2 (November 30–December 6)**

We set up the Vivado project and began implementing the first layer of the game. This included configuring the clock and VGA display and creating a scrolling starfield background. We also developed the player's rocket sprite and implemented button controls so the player could move the rocket around the screen. By the end of the week, we had established the basic visual environment and confirmed that the player could move in it using the Nexys A7 board.

**Week 3 (December 7–13)**

We focused on completing the main gameplay features and combining everyone's work into a functioning game. We created the ghost sprites with two animation frames for their moving eyes and arms and the animation for the explosion. We then implemented the side-to-side movement of the ghost formation and missile collisions. Additional gameplay mechanics included diving ghosts and falling bombs. Here, we created a state machine to manage player lives, wave progression, and screen transitions (start, wave clear, and game over). We also added the seven-segment display to show the current score, lives remaining, and current wave, along with sound effects through the DAC interface adapted from Lab 5. The sound and scoring system were simultaneously worked on so that they worked in sync with in game events. Finally, we integrated the different modules and tested the complete game on the Nexys A7 board so that we could know where to make final adjustments to the code.

## Difficulties Encountered

**Synchronizing the Entire Game**

One of our main challenges was ensuring that the player movement and collision detection operated at consistent speeds. We addressed this by implementing a single 40 MHz clock and introducing `frame_tick`, which allows the game logic to update once per frame while maintaining consistent movement.

**Implementing Accurate Collision Detection**

Another challenge was determining when different objects (player missiles, enemy bombs, diving ghosts, and the spaceship) overlapped. We addressed this by implementing collision checks within `alien_swarm.sv`, using object positions and dimensions to determine whether two objects intersected.

**Testing and Integration**

Considering that our project contained multiple interconnected modules, integrating everyone's work did cause some errors at first. We addressed this by developing the game in stages and testing each new layer before moving on to the next. After each development stage, we generated a bitstream, programmed the Nexys A7 board, and tested the functionality.

## Final Remarks

Our completed game, inspired by Galaxian, incorporates a simple shoot and avoid getting hit mechanic with ghosts and the player being able to move freely across the screen. The player gets three lives and as they play through the game, the waves get progressively more difficult. It also incorporates custom graphics and multiple sound effects through the Pmod I2S2. Our project demonstrates how selected hardware functions that we've learned from previous lab assignments were able to serve as the foundation for a much larger digital system.

## Future Improvements
Listed below are some modifications we would add, given everything we learned, to further improve upon this project
- A high score that saves after the game ends.
- Ghosts that dive together in groups, like the original Galaxian video game.
- A better designed start screen and auto play option.
- Different game modes such as an easier level where shooting is automatic.

## AI Assistance
We used Claude to help plan how to split the workload, troubleshoot errors when they appeared, and assist with converting a few code lines (very minimal) into SystemVerilog (since are group is much more familiar with traditional programming languages like C++).
