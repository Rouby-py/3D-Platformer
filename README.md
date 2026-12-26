# Skyfall Courier

A story-driven 3D platformer made with **Godot 4.5**.

High above the clouds float the Sky Isles, kept in the air by the light of the Great Beacon. A storm has shattered the Beacon, and its energy is scattered across the islands as glowing power coins. You play **Pip**, the last courier robot still on duty. Cross three islands, collect every coin and deliver the energy to each island's beacon before the isles sink into the clouds.

## Features

- **Three themed levels**, each with its own sky, lighting, weather and music:

  | # | Level | Atmosphere | New challenge |
  | - | ----- | ---------- | ------------- |
  | 1 | **Green Isles** | Sunny day sky | Moving platforms, an elevator, hidden side islands |
  | 2 | **Rust Works** | Sunset haze with floating embers | Crumbling platforms and jump pads |
  | 3 | **Storm Peak** | Rain, fog and lightning flashes | Rust Mite enemies, plus every earlier mechanic combined |

- **A story told in three ways**: an intro, a talking NPC on every island (Mayor Moss, Foreman Cog and Keeper Nova, with typewriter dialogue and voice blips) and an ending scene.
- **Platforming mechanics**:
  - Double jump with a flip.
  - Coyote time and jump buffering, so jumps feel fair.
  - Moving platforms and elevators that carry the player.
  - Falling platforms that shake, drop and come back.
  - Jump pads.
  - Spikes and bottomless pits.
  - Rust Mite enemies that you stomp to defeat. Touching one from the side hurts you.
  - Checkpoints that light up when you reach them.
- **Beacon goal**: each island's beacon stays locked until every coin on that island is found. The beacon shows how many coins are left.
- **Game feel**:
  - Squash and stretch, landing dust and screen shake.
  - A hurt-and-respawn effect.
  - Coin pickups that rise in pitch during a combo.
  - Confetti and a victory pose at the goal.
  - Fades between scenes.
  - Animated menus.
- **Procedural audio**: every sound effect and all five music tracks are synthesized in code at startup (`Scripts/AudioManager.gd`). The game needs no audio files apart from the starter kit's jump, coin and footstep sounds. To replace a generated track with a real one, drop `Assets/Audio/Music/<track>.ogg` into the project and it is used automatically.
- **Results screen**: per-level coins, time and deaths, totals that count up, and a courier rank from S to C based on deaths.

## Controls

| Action | Keys |
| :--- | :--- |
| Move | `W` `A` `S` `D` or arrow keys |
| Jump / double jump | `Space` |
| Talk / next line | `E` (or `Space`) |
| Camera | Mouse |
| Pause (resume, restart level, quit to menu) | `Esc` |

## How to run

1. Install [Godot 4.5](https://godotengine.org/download) (the standard build; no .NET needed).
2. Clone the repository:
   ```bash
   git clone https://github.com/Rouby-py/3D-Platformer.git
   ```
3. In the Godot Project Manager, click **Import** and select `project.godot`.
4. Press **F5** to play. The game starts at the main menu.

> The first time you open the project, Godot re-imports the assets and may add new `uid` lines to some scene files. This is normal; commit those changes.

### Exporting a build

`export_presets.cfg` includes presets for **Windows**, **macOS**, **Linux** and **Web**.

1. In Godot, open **Editor → Manage Export Templates** and download the templates for your version (you only need to do this once).
2. Open **Project → Export**, choose a preset and click **Export Project**. Builds go to `build/<platform>/`, which git ignores.

The Web build is single-threaded, so the music is generated on the main thread and the first loading screen takes a little longer.

## Project structure

```
Scenes/
  StartMenu, PauseMenu, EndMenu    menus
  UI/                              Intro / Outro story screens, dialogue box
  Levels/Level1-3.tscn             the three islands
  Mechanics/                       moving & falling platforms, jump pad, checkpoint, enemy
  player, Coin, Goal, NPC, Spike, PlatformRed, PlatformBlue
Scripts/
  GameManager.gd                   autoload: run state, level flow, scene fades, respawning
  AudioManager.gd                  autoload: synthesized SFX and music
  UI/DialogueBox.gd                autoload "Dialogue"
  Level.gd                         put on every level root (name, music)
  ...                              one script per scene above
Assets/UI/SkyfallTheme.tres        project-wide UI theme
```

**To add a level:**

1. Duplicate `Scenes/Levels/Level1.tscn`.
2. Set `level_name` and `music_track` on its root node.
3. Add the new scene's path to `LEVELS` in `Scripts/GameManager.gd`.

The coin count is detected automatically from the `Coins` node.

## Credits

**Team**
- Ahmed Mohamed
- Shehab Mohamed Gamal
- Abdallah Elrouby

**Based on** the **3D Platformer Starter Kit** by **Silver Demon Studios** (MIT License, see `LICENSE.md`). The kit provided the basic player controller, the camera, the Gobot character model and animations, the platform models, the coin model, and the jump, coin and footstep sounds.

Everything else was built for Skyfall Courier on top of the kit:
- the story, the NPCs and the dialogue system
- levels 2 and 3, and the redesigned level 1
- every mechanic beyond basic jumping and coins
- the goal beacon
- the weather effects
- all menus and the UI theme
- the procedural music and sound effects
- the results and ranking screen
- the game-feel effects

Made with [Godot Engine](https://godotengine.org/) (MIT License).

## License

The original starter kit code is © 2023 Silver Demon Studios under the MIT License (`LICENSE.md`). Our additions are released under the same license.
