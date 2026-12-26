# Accuracy rules for temples and religious structures

The owner's rule:

> For example, when using a template, the entrance design, number of pillars, and available deities (Lords) must match the reference template exactly. Do not add, remove, or modify any structural or religious elements. Maintain 100% accuracy to the original reference.

It applies to every temple and religious structure, of any faith.

- Model a structure only from a reference supplied or approved for it, with the right to use it.
- Never invent or approximate entrances, gateways, tiers, pillars, sanctums, carvings, symbols or deities. Do not use a generic temple asset.
- Until a reference exists, show a plain, uniform block on the mapped footprint, labelled "awaiting reference", with no windows, doors, shopfronts or ornament.
- Where a reference does not show something, leave it out and record the gap. Do not fill it in.
- Before publishing a model, check it against the reference element by element, including counts, and record who checked it.

## Verified only

The owner's second rule:

> No artifical buildings or trees. It should be only vertifed only

- Nothing generated or guessed stands in the 3D view: no trees, lamps, invented fronts or satellite-detected buildings.
- A mapped OpenStreetMap building is a flat outline on the ground, meaning "mapped, not verified".
- To raise one, add it to `game/data/verified.json` with its height and a source. It appears as a plain block.
- Religious structures are never raised this way.

## Current state
The temple, its arch and the tank pavilion use openly licensed photographs; see [temple-reference.md](temple-reference.md). Their sizes, depths and positions, the compound wall height, the tank wall and sides, and all road widths are still estimates, and the owner has not checked any of it.
