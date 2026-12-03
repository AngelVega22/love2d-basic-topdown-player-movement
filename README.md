# love2d-basic-topdown-player-movement

A basic and extensible template for 2D top-down player movement using [LÖVE (Love2D)](https://love2d.org/), featuring smooth directional movement and animation control. This project is ideal for prototyping retro-style pixel games, RPGs, or learning how to manage animations and input handling in Love2D.

---

## 🚀 Features

- ✅ **Smooth top-down movement** using arrow keys or WASD.
- 🏃 **Running** with Shift key.
- 🦘 **Jump animation** with Spacebar — prevents animation spamming.
- 🎞️ **Idle, Walk, Run, and Jump animations** in 3 directions (up, down, side).
- 🎨 **Pixel-art friendly rendering** with nearest-neighbor filtering.
- 📦 Powered by **Anim8** for clean animation management.
- 🧩 Modular and clean code structure (Game loop + Player object).
- 🐛 Optional debug overlay to inspect runtime values.
- 📁 Organized project structure (separate sprites, libraries, and player logic).
- 🔁 Supports animation switching and frame tracking.

---

## 🎮 Controls

| Key        | Action              |
|------------|---------------------|
| W / Up     | Move Up             |
| S / Down   | Move Down           |
| A / Left   | Move Left           |
| D / Right  | Move Right          |
| Shift      | Run (faster speed)  |
| Spacebar   | Trigger Jump animation |

---

## 🧠 How It Works

### Game Flow

- `main.lua` loads the `Game` module.
- `Game.lua` handles loading assets, initializing the player, updating/drawing the scene.
- `Player.lua` handles input, movement, and animations.
- `Anim8` is used to define and play animations for each state and direction.

### Jump Logic

- Jump can only be triggered when the player is **not already jumping**.
- The animation is locked for the duration of the jump, avoiding spamming.
- Once the animation duration is completed, the player returns to idle or walk/run.

---

##  Run the project

`
 love .
`
 
---

## Survivors mode

The template now includes a survivors-like prototype (`src/World.lua`): auto-attacking weapons
(Magic Bolt, Orbiting Orbs, Nova), three enemy types, XP gems, level-up choices (keys 1-3 or click),
a dodge on Space with i-frames, and a persisted best time. Press R to retry after dying.
