# FARM ONLINE — Asset Library v0.1 (Reference Pack)

This is the first handoff archive for the FARM ONLINE art library.

## Important status
This archive contains:
- One generated visual reference sheet for the 12 approved resource/product concepts.
- The approved art-direction decisions and asset folder structure.
- Empty destination folders for the next production batches.

It does NOT yet contain individual production-ready game sprites for all approved objects.
The reference sheet is a single RGB image; its checkerboard appearance is part of the image,
not real alpha transparency. Do not import it as 12 separate game icons.

## Approved art direction
- Style: A — colorful, polished, dimensional/isometric cartoon 3D game art.
- Barn: variant A — red barn, dark roof, white trim, wooden doors.
- Barn upgrades: levels 1–5 approved.
- House: variant A — light walls, terracotta-red roof, timber details and flowers.
- House upgrades: levels 1–5 approved.
- Production buildings approved: windmill, dairy farm, bakery, cheese factory, water tower.
- Animals approved: chickens, ducks, cows, pigs, sheep, goats; adult and young forms.
- Crops approved: wheat, carrot, potato, cabbage, strawberry, corn.
- Crop growth: three stages; individual plant assets placed on in-game beds.
- Resources/products approved: eggs, milk, wool, cheese, butter, wood, stone, iron, water, grain, feed, coins.
- Resource icon count: one primary visual per resource/product.
- Decorations planned: trees, bushes, flowers, rocks, fences, wells, lamps, carts, hay bales and related props.
- Maps planned: Italian, desert, mountain, snow, forest.

## Production requirements for final game assets
Each object must be delivered as a separate PNG or WebP with:
- genuine transparent background (alpha channel) where appropriate;
- consistent isometric camera angle, lighting, scale and ground contact point;
- no catalog labels, frames, titles or neighboring objects;
- clear filenames and documented dimensions;
- reviewed visual consistency before import into Godot.

Buildings need separate level 1–5 images. Crops need seed/stage 1/stage 2/stage 3/harvest files.
Animals need separate adult and young assets. Resource icons need one separate image each.

## Reference sheet
`00_reference_sheets/resources_products_concept_sheet.png`

This is a visual guide only. The checkerboard is baked into the image and does not indicate transparency.

## Suggested next steps
1. Produce isolated transparent building assets for barn A levels 1–5 and house A levels 1–5.
2. Produce the five approved production buildings, each with levels 1–5.
3. Produce animal, crop, resource and decoration assets as separate files.
4. Validate dimensions, alpha channel and naming before importing into Godot.
5. Keep the existing game map and working building placement logic unchanged during art integration.
