# SULAYMANIYAH: THE STREETS

A native 3D open-world prototype made with **Godot 4**. This is an early playable foundation, not a finished GTA-scale game.

## Current prototype
- Third-person character controller with mouse-look, walking and sprinting
- Procedurally generated city blockout, roads, buildings and distant mountain silhouettes
- Landmark-inspired focal structure and city signage
- Moving ambient traffic
- Cinematic title/loading screen and in-game HUD
- Native Godot project; no browser or HTML

## Requirements
- Godot Engine 4.3 or newer
- Windows 10/11, Linux or macOS for editor testing

## Run
1. Install Godot from https://godotengine.org/download/
2. Clone or download this repository.
3. Open Godot Project Manager → Import.
4. Select `project.godot`.
5. Press F6/F5 or click Run Project.

## Controls
- WASD: move
- Shift: sprint
- Mouse: look around
- Esc: release mouse; click the game window to recapture

## Windows build
A GitHub Actions workflow is included. It exports a Windows executable and publishes it as a workflow artifact when the workflow succeeds. Open the repository's **Actions** tab, select **Build Windows game**, and download the artifact from a successful run.

You can also export from Godot: install matching export templates, then use Project → Export → Windows Desktop.

## Roadmap
1. Replace blockout buildings with optimized, licensed Sulaymaniyah-specific 3D assets and photography.
2. Add enterable vehicles, vehicle physics, traffic lights and pedestrians.
3. Add mission system, save/load, map and minimap.
4. Add weather, day/night cycle, ambient audio and radio.
5. Expand the city with recognizable real-world districts and landmarks.

## Asset note
The current build uses original procedural geometry and generated materials. It does not contain photogrammetry or accurate scans of real Sulaymaniyah buildings. External models, textures, photos and audio must be checked for licensing and attribution before distribution.
