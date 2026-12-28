# PUGGSIE Great Adventure

Godot 4.8 • Android arm64 • v0.17

## Work on another computer

Clone this repository, open **game/project.godot** in Godot 4.8, wait for the first import to finish and press F5. The models, textures, dialogue and music are included. Use the repository root as the working directory for terminal commands.

Before switching computers, commit and push your changes. On the next computer run `git pull --ff-only` before opening the editor.

## Android

Install the matching Godot export templates and configure the Android SDK and JDK in the editor. The Android preset uses package `net.kaminofilms.puggsiepath`. Signing keys are excluded. Installing over an existing build requires the same signing certificate.

## Playing

The opening tracks PUGGSIE along the forest road, then the spirit arrives, speaks and reveals the title. The jade and gold title appears over the live forest. Gameplay starts on the western road facing east at X -63.628, Z 0.
Tap or press a key to skip the opening. From Zone 4 travel east to the central portal. Defeat all three guardians in any order and walk into the ring to visit Starfalls. Collect the three stars across the bridges and use the ring to return. Progress lasts for the current session.
Tap the minimap to pause and view your location. Tap anywhere to resume. Tap the gold gear below the map to cycle Performance, Balanced, High and Ultra. The default is Balanced. Performance disables shadow maps and screen distortion. High and Ultra enable glow. All presets include three dash echoes. Tap the music note beside the gear or press B to mute or resume the adventure theme. Target cap 60 FPS. Day lasts four minutes and night four minutes including twilight.
Drag the joystick to move, swipe open space to orbit and pinch to zoom. Tap the runner to dash or hold to sprint. Tap the fist repeatedly to chain attacks. The lotus consumes three energy segments to heal and strike nearby enemies.
Desktop keys WASD, Shift, J, K, L, Space. 

## Smoke test

```sh
    godot --headless --path game --import
    godot --headless --path game --script ../smoke.gd
```

The test cycles graphics presets and returns to Balanced. Use matching Android export templates and your own signing key for new builds.

The north, south and east roads lead to Raikon, Kuma and Goro. Each hall spans 62 units and has a 36-unit center ring. The western road leads to the starting gate. Kuma (pair 1), Raikon (pair 2) and Goro (pair 3) use the supplied Tripo rigs. The lion uses its walk animation with procedural leaping and bone motion. Run ../routes.gd like smoke.gd to test the three roads and walls. make_map.gd generates the large terrain chart. For the mini chart run bash mini.sh with ImageMagick.

Run nature.gd using the same test command to check texture bindings, fog, plant counts and gate colors.

## Rendering in 0.17
All presets use the original 0.15 ground and bark shaders. High adds additive shafts between trees and brighter HDR highlights with glow. Ultra adds 2x MSAA and a 256-pixel-high reflected scenery view near water. The reflection camera renders layer 4 (instanced scenery and shrine lamps), one water level at a time. Characters and terrain are excluded. The shafts are translucent meshes, not volumetric fog. Contrast and saturation change with daylight. The default remains Balanced.
Run graphics.gd to exercise the presets and reflection selection. The experimental detail maps are disabled.
