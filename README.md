# Whack-a-Snowman

A fast-paced, retro pixel-art arcade game built with **Processing**. Play on a snowy board with five holes, use the pixel hammer to hit rising snowmen, and clear each level's quota before the 30-second timer runs out.

Watch out for bombs in Levels 2 and 3, and avoid the dangerous red-eyed snowman in Level 3. Good luck!

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [How to Play](#how-to-play)
- [Levels and Objectives](#levels-and-objectives)
- [Game Elements](#game-elements)
- [Controls](#controls)
- [Installation and Setup](#installation-and-setup)
- [Screenshots](#screenshots)
- [Troubleshooting](#troubleshooting)
- [Technologies Used](#technologies-used)

## Overview

**Whack-a-Snowman** is a three-level arcade game inspired by classic whack-a-mole games. Snowmen appear from five holes on a winter-themed board. The player must click them with a pixel hammer to earn points and meet the required quota before time expires.

Each level introduces a greater challenge. Bombs appear starting in Level 2, while Level 3 adds a red-eyed snowman that triggers a game-ending attack when hit.

## Features

- Three progressively challenging levels.
- Five-hole staggered game board.
- 30-second timer for each level.
- Level-specific snowman quotas.
- Pixel-art snowmen, bombs, and hammer.
- Animated rising and sinking characters.
- Hammer movement with spring-bounce animation.
- Snow particle effects when a normal snowman is hit.
- Explosion effects and screen shake when a bomb is hit.
- Screen flash and special attack animation for the red-eyed snowman.
- Background music and sound effects.
- Full-screen display.
- Victory, level-complete, and game-over screens.

## How to Play

1. Launch the game and select **START LEVEL 1**.
2. Wait for the countdown to finish.
3. Watch the five holes for snowmen that pop up.
4. Click a normal snowman while it is visible to smash it and earn points.
5. Reach the level's snowman quota before the timer reaches zero.
6. Avoid bombs and the red-eyed snowman when they appear.
7. Clear all three levels to win the game.

A normal snowman is worth **10 points**. Hitting a bomb removes one from your snowman progress, if your current progress is above zero.

## Levels and Objectives

| Level | Snowman Quota | Hazards | Objective |
|---|---:|---|---|
| Level 1 | 27 | None | Smash 27 normal snowmen within 30 seconds. |
| Level 2 | 23 | Bombs | Smash 23 snowmen and avoid hitting 3 bombs. |
| Level 3 | 17 | Bombs and red-eyed snowmen | Smash 17 snowmen while avoiding both hazards. |

The spawn interval gradually decreases as the level progresses, making the game faster over time. The game allows a maximum of two active holes at once.

## Game Elements

### Normal Snowman
- The main target in every level.
- Click it while it is above the hole to smash it.
- Adds 10 points and increases the snowman progress by one.

### Bomb
- Appears in Levels 2 and 3.
- Hitting a bomb causes an explosion and screen shake.
- Removes one from the snowman progress when possible.
- Hitting three bombs results in Game Over.

### Red-Eyed Snowman
- Appears only in Level 3.
- Has glowing red eyes and a red scarf.
- Hitting it triggers its special attack and ends the game.

### Pixel Hammer
- Follows the mouse cursor.
- Click to swing the hammer.
- Uses a spring-bounce animation when pressed and released.

## Controls

| Action | Control |
|---|---|
| Swing the hammer / hit an object | Left mouse button |
| Select a menu button | Left mouse button |
| Move the hammer | Move the mouse |

## Installation and Setup

### Requirements

- [Processing](https://processing.org/download/) with the **Java Mode**.
- The **Processing Sound library**.
- The game's source code and audio files.

### Steps

1. Install and open Processing.
2. Make sure the Processing Sound library is installed. In Processing, open **Sketch → Import Library → Add Library**, search for **Sound**, and install it if it is not already available.
3. Create a sketch named `Whack-a-Snowman`.
4. Paste the game's Processing source code into the sketch.
5. Add a `data` folder inside the sketch folder.
6. Place the audio files listed below inside the `data` folder.
7. Run the sketch.

### Required Audio Files

The game attempts to load these files from the sketch's `data` folder:

| Filename | Purpose |
|---|---|
| `bgm.mp3` | Looping background music |
| `hit.mp3` | Sound played when a normal snowman is hit |
| `bomb.mp3` | Sound played when a bomb is hit |
| `angry.mp3` | Sound played when the red-eyed snowman is hit |
| `victory.mp3` | Sound played when a level quota is cleared |

If an audio file is missing or cannot be loaded, the game prints a message in the Processing console. The game is designed to continue without that sound 
## Screenshots
### Main Menu

![Whack-a-Snowman main menu](screenshots/main-menu.png)

### Gameplay

![Whack-a-Snowman gameplay](screenshots/gameplay.png)

### Level 3

![Whack-a-Snowman Level 3](screenshots/level-3.png)

## Troubleshooting

- **The Sound library cannot be found:** Install the Processing Sound library through the Contribution Manager.
- **A sound does not play:** Check that the audio file is inside the sketch's `data` folder and that its filename matches the name in the source code.
- **The game does not start:** Check the Processing console for compilation errors and confirm that the sketch is saved in the correct folder.
- **The game opens on the wrong display or resolution:** The sketch uses Processing's `fullScreen()` setting, so its window size follows the display where it launches.

## Technologies Used

- **Processing (Java Mode)** — game logic, rendering, animation, and input handling.
- **Processing Sound Library** — background music and sound effects.
- **Java-based Processing features** — arrays, classes, timers, vectors, and particle effects.

---

**Enjoy playing Whack-a-Snowman!**
