# First building placement prototype

This prototype keeps the existing meadow map and camera rig.

## Current controls

- Select **Сарай**, **Дом**, or **Грядка** in the bottom build panel.
- Move the translucent preview over the map.
- Green preview: the footprint fits inside the map and does not overlap another building.
- Red preview: placement is blocked.
- Press **Повернуть** to rotate the preview by 90 degrees.
- Press **Построить** to place the building.
- Press **Отмена** to leave placement mode.

## Input behavior

- Desktop: move the mouse over the map while a building is selected.
- Android: drag one finger over the map while a building is selected.
- Camera pan and zoom gestures are paused during placement so they do not compete with building positioning.
- Outside placement mode, the existing camera pan and zoom behavior remains enabled.

## Persistence

Placed building type, position, and rotation are saved locally to `user://farm_buildings.json` and restored on the next launch. This is a local prototype save; cloud synchronization is not part of this stage.

## Known prototype scope

Buildings are temporary primitive 3D blockouts. The next visual pass will replace them with the approved building assets, then add selection and repositioning of already placed buildings.
