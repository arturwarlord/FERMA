# Farm building prototype

This prototype keeps the existing meadow map and camera rig. All buildings use a fixed, authored orientation; the player cannot rotate them.

## Building placement

- Select **Сарай**, **Дом**, or **Грядка** in the bottom build panel.
- Move the translucent preview over the map.
- Green preview: the footprint fits inside the map and does not overlap another building.
- Red preview: placement is blocked.
- Press **Построить** to place the building.
- Press **Отмена** to leave placement mode.

## Building visuals

- The starter barn, farmhouse, and garden bed use separate transparent SVG illustrations in `game/assets/buildings/`.
- The SVGs are drawn as horizontal world sprites so they sit on the existing farm field.
- Procedural 3D models remain as a fallback if an illustration cannot be loaded.
- The build panel uses a dark green and warm gold visual theme.

## Building management

- Tap/click an already placed building to open its management panel.
- The panel displays its name and current level.
- **Улучшить** increases its level immediately, visibly scales up the building, and updates the saved level.
- The current prototype supports levels 1–5. Full production/capacity bonuses and the final illustrated upgrade-result window are still to be implemented.

## Input behavior

- Desktop: move the mouse over the map while a building is selected.
- Android: drag one finger over the map while a building is selected.
- Camera pan and zoom gestures are paused during placement and building management so they do not compete with those actions.
- Outside those modes, camera pan and zoom remain enabled.

## Persistence

Building type, position, and level are saved locally to `user://farm_buildings.json` and restored on the next launch. Rotation is not supported. Older save entries containing a rotation field are loaded at the same fixed orientation. Cloud synchronization is not part of this stage.

## Remaining prototype work

- Reposition and remove already placed buildings.
- Add the final upgrade-result window with building art, description, unlocked functions, and changed characteristics.
- Replace local-only persistence with the planned online save flow after the local gameplay loop is stable.

## Android test build

A debug APK is built by the dedicated GitHub Actions workflow. Download the `FARM-ONLINE-Android-test` artifact from the latest successful Android workflow run. The APK is signed with an ephemeral CI debug key and is intended only for installation/testing, not store distribution.
