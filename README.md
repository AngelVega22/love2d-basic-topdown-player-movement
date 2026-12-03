# HORDEBOUND

A survivors-like built with LÖVE2D. Survive the horde, level up, unlock heroes and permanent upgrades, and last 15 minutes to win.

## Features
- 5 heroes (3 free, 2 unlockable) with different starting weapons
- 5 weapons with evolutions: Bolt, Orbit, Nova, Lightning, Boomerang
- 5 enemy types (slime, bat, archer, boar, brute), elites and a boss every 2:30
- Time-based difficulty scaling, victory at 15:00, then endless mode
- Permanent upgrade shop and coins saved between runs
- Procedural pixel art and synthesized sound/music

## Controls
| Key | Action |
|-----|--------|
| WASD / Arrows | Move |
| Space | Dodge (invulnerable while dashing) |
| 1-3 / A D + Enter / click | Pick a level-up card |
| Esc | Pause |
| M | Mute |
| F / F11 | Fullscreen |

## Run
```
love .
```

## Build
```
python3 tools/build.py      # creates dist/hordebound.love
love dist/hordebound.love
```
See https://love2d.org/wiki/Game_Distribution to make Windows/macOS/Linux executables.

## Regenerate assets
```
pip install pillow numpy
python3 tools/gen_assets.py
```
Run `python3 tools/gen_art.py` afterwards: it redraws enemies, trees and ground from hand-authored pixel maps (edit the character maps in that file to change any sprite). `gen_assets.py` makes the rest and the audio; `gen_player.py` the heroes.
