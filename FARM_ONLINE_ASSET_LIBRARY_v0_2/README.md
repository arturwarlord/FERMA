# FARM ONLINE Asset Library v0.2 — first isolated sprites

This package contains three standalone RGBA PNG assets:
- `01_buildings/barn_A/level_1/barn_A_lvl1.png`
- `01_buildings/house_A/level_1/house_A_lvl1.png`
- `02_farming/plots/garden_bed_with_seedlings.png`

All files use a 1024×1024 transparent canvas and a shared bottom ground anchor.
The PNG transparency is real alpha, not a checkerboard baked into the image.

These are first-pass isolated sprites. Review their visual quality and in-game scale before
treating them as final art. The asset pack does not modify the Godot project; it is intended
to be uploaded alongside the v0.1 reference library, then imported in a separate code change.
