# SULAYMANIYAH: THE STREETS

Native Godot 4 open-world driving prototype. No browser or HTML.

## New gameplay
- Walk, sprint and look around in third person
- Approach one of the blue/red/green cars and press **E** to enter
- Drive with **W/S**, steer with **A/D**, brake with **Space**
- Press **E** again to exit
- Three gold checkpoint objectives provide a basic mission loop
- Ambient traffic vehicles continue moving around the prototype area

## Real-scale Sulaymaniyah map
The project includes an OpenStreetMap importer for a city-area map extract, approximately 7.5 km × 7.8 km around central Sulaymaniyah. It imports mapped road alignments, building footprints, estimated building heights and named mapped places.

1. Install Python 3.
2. Open PowerShell in the project folder.
3. Run:

```powershell
python tools/download_sulaymaniyah_map.py
```

4. Wait for it to create `data/sulaymaniyah_osm.json`.
5. Open `project.godot` in Godot 4.3+ and run the game.

The data download needs an internet connection once. The generated map is then stored locally. If the JSON file is absent, the game falls back to its smaller procedural prototype city.

**Important accuracy note:** this is a real-world-scale street/building-footprint base, not a complete photorealistic digital twin. OpenStreetMap coverage varies; building heights may be estimated, and many buildings have no interiors. The named mapped-place markers are location references, not scanned 3D landmark models. Distinctive, detailed landmark models and higher-quality vehicle/character assets are a separate production stage.

## OpenStreetMap attribution
Map data © OpenStreetMap contributors, available under the Open Database License (ODbL).
https://www.openstreetmap.org/copyright

## Run
Install Godot Engine 4.3 or newer, import `project.godot`, and run the project.

## Controls
- WASD: walk / drive
- Shift: sprint
- E: enter / exit nearby car
- Space: jump on foot / brake in car
- Mouse: look around
- Esc: release cursor

## Windows EXE
The GitHub Actions workflow exports a Windows build. Download the artifact from a successful run in the repository's Actions tab.
