# Spirit Wars — The Moonwell

The first battlefield is a moonlit sanctuary landscape inspired by
`references/sw_concept_1.png`: cool stone and jade, warm lanterns, pink blossoms,
lotus water, bamboo, swept roofs, and cyan spirit inscriptions.

Open `project.godot` in Godot 4.7 and press **F6** on
`scenes/battlefields/moonwell_courtyard.tscn`, or **F5** to run the project.
The scene is the project's main scene and uses the configured Compatibility renderer.

## Editing the battlefield

Everything in the environment is saved in the scene, so it is visible without
running the game or an editor tool. Generated meshes and materials are saved as
external resources and referenced from the scene, so geometry is not inlined as
base64 text. `BattlefieldGrid` contains exactly 400 individually
editable ground hexes in a 20×20 layout, named `Hex_row_column` with one-based
display names. Their
`row` and `column` metadata are zero-based; `axial_q` / `axial_r` provide axial
coordinates for future tactics logic. The pointy-top hexes use an odd-row offset
layout with a 0.94-unit grid radius, gapless faces, and level walking surfaces at
world y = 0. Each tile includes a matching convex collision shape. Tile roots sit
at y = −0.35; their `surface_height` metadata is the local walking height (0.35),
used by unit placement and movement highlights. Moving a tile node also moves its
mesh, collision, and destination. `terrain` metadata identifies approximate authored terrain zones; the shared ground
shader determines the blended appearance. Surface types have equal movement cost.

The landscape footprint is approximately **52.9 × 51.2 units**, enlarged together
with the field so the gardens keep their margins. The playable field now spans
approximately 33.4 × 28.7 units inside it,
using the original hex radius. The grid has no slab sides, bevels, raised board foundation, or outer border.
A shared world-space material blends irregular weathered flagstones, earth, and moss
across the full ground, including the surrounding landscape. Faint, interrupted
etchings mark internal hex boundaries; selection still reveals gold destination rings.
Low grass, fallen petals, and buried rubble blend the field into the gardens. All 400 cells are walkable;
water, cliffs, trees, and structures sit outside the playable footprint.

The surrounding groups are scaled about the field center, so their margins and
silhouettes stay proportional. Named groups organize the surroundings:

- `HighlandTerraces`: five individually editable moss-capped landforms, eroded rock buttresses, hanging vines, and a rear mountain ridge.
- `HighlandShrines`: hilltop temple, tea pavilion, pilgrim staircase, prayer silks, and offering braziers. Roofs have overlapping curved ceramic tiles, timber brackets, and lattice screens.
- `SanctuaryDetails`: two carved cloud-lion guardians, meadow shoots, windblown petals, buried stones, and feathered ferns.
- `EasternWetlands`: irregular lake and stream, two waterfall stages, lotus clusters, stepping stones, and an arched crossing.
- `OuterGardens`: cherry groves, bamboo thickets, ferns, mossy outcrops, and fallen blossoms.
- `WesternRuins`: broken paving, carved pillars, vines, and an inscribed spirit monolith.
- `PilgrimApproach`: weathered flagstones, lanterns, and prayer banners.
- `NorthernSanctuary`, `GroundMargins`, `LotusPools`, `GardenBridge`, and `IslandFoundation`: the gate approach, low ground cover, western pond, connecting path, and continuous island ground.

Terrace crowns, rock strata, shore water, and roofs are saved native meshes;
they can be moved, scaled, duplicated, or given different materials in the
inspector. Blossom crowns use 15,360 triangles for close views and a native
7,680-triangle mesh LOD for distant views (formerly 69,120 triangles per crown).
The ten battlefield crowns therefore use at most 153,600 triangles, or 76,800
when all use the distant LOD. Both levels retain the blossom centers and colors;
Godot selects the level by screen size, including orthographic zoom, viewport
resolution, and instance scale. Lanterns have window lattice and carved bases.
Stone and cliffs use procedural mineral grain,
strata, and moss weathering. Pool surfaces have gentle animated ripples.
The lake outline and terrace profiles live in
`tools/battlefield/level_plan.tres` and are consumed by `tools/battlefield/landscape.gd`.
Scenery is decorative; movement and picking use the ground hexes. Waterfall ribbons
and ripples are static editable meshes.

Reusable lantern, blossom tree, bamboo grove, lotus, and spirit gate scenes live
in `scenes/props/`. Their static parts are combined by material and shadow mode.
Lanterns and the gate remain scene instances with individually editable lights;
use Godot's **Editable Children** for local changes.

Trees, bamboo, lotus, and ferns are saved as `MultiMeshInstance3D` scenery.
Nonuniformly scaled rocks are merged into static surfaces to preserve their lighting.
Batches stay within their named landscape group and an eight-unit local X/Z cell,
so distant regions can still be culled separately. Batch `instance_names` metadata
maps each instance index to its authored placement name; transforms live in the
MultiMesh resource. To change repeated scenery geometry or placements, edit the
matching authoring module and rebuild. Batches contain baked mesh resources rather than
live prop scene instances. The blossom crown is authored as one surface with LOD
indices before batching, so its lower-detail mesh survives in both the reusable
prop and the saved battlefield. The `lod_error` value in the level plan's
`prop_templates.blossom_tree.crown` section tunes the screen-size transition; there
is no runtime mesh generation or swap script.
All 400 tile roots, metadata, collisions, and gameplay nodes remain
independent. Tile seals and static lines are combined meshes, with no segment nodes.
Meshes and materials are native Godot resources saved under
`generated/meshes/` (binary `.res`) and `generated/materials/` (text `.tres`);
repeated props and scenery batches reference the same files instead of embedding
copies. Identical mesh geometry and material settings are written once, so shared
hex surfaces, grid etchings, pavilion roofs and unit shaders reference a single
file. No external asset tools are required.

`MoonlitAtmosphere`, `Moonlight`, and `SoftDuskFill` control the lighting.
`CameraRig/Camera3D` gives the angled orthographic opening view. Runtime controls:

- **WASD / arrow keys** pan relative to the current camera heading; hold **Shift** for faster movement.
- **Middle-mouse drag** grabs and pans the battlefield.
- **Right-mouse drag** rotates and tilts around the current focus; **Q / E** rotate horizontally.
- **Mouse wheel** zooms in and out.
- **R** restores the opening position, angle, and zoom.
- **Left click** a unit from either team to select or inspect it. Click empty space or press **Esc** to clear selection.
- During the active team's turn, **click a gold-ringed hex** to move the selected unit up to its movement range in one move. Gold rings mark every empty destination reachable within that range; units cannot move through occupied hexes or off the field.
- **Basic** and **Special** enter targeting mode. Click a red-ringed enemy, or a cyan-ringed ally for Lotus Ward. Click the same button again to cancel, switch to the other action, or press **Esc** to clear the selection. Invalid targets spend no action.
- **End Turn** hands local control to the other team, even if actions remain. Jade starts.
- Defeating a team's last surviving unit ends the battle and displays the winner. Choose **Restart Encounter** (or press Enter with the button focused) to restore both rosters at full health, Jade's first turn, and the opening camera.

Each team fields a Lantern Spirit, a Celestial Kitsune, a Lotus Guardian, a
Shadow Naga, a Talisman Exorcist, and a Storm Dragon Wisp across three starting ranks. Overhead badges show remaining health and identify Jade with a cyan diamond and Ember with an orange triangle. Units start at their maximum health, which persists between turns. Their roles determine health and movement: Lantern Spirit **4 HP / 3 hexes**, Celestial Kitsune **3 HP / 4 hexes**, Lotus Guardian **5 HP / 2 hexes**, Shadow Naga **6 HP / 3 hexes**, Talisman Exorcist **4 HP / 3 hexes**, and Storm Dragon Wisp **3 HP / 4 hexes**. The selected-unit panel shows current and maximum health and movement range. A unit at zero health is removed and its hex becomes available. Selection adds a gold ground
ring and overhead pointer, while the top-right panel names the selected unit.
Only one unit is selected at a time; both teams can be inspected. Only the active
team can act. Each unit can move once and use either a basic attack or a special,
in either order, per team turn. Selecting another unit does not reset those allowances. Ending the
turn clears selection and refreshes only the incoming team's actions. The panel
shows the turn, active team, and selected unit's remaining actions. Both teams
are controlled locally; there is no AI or networking.

`scenes/units/skirmish.tscn` holds the shared roster. Register each new reusable
unit scene there once. The encounter spawns one of each unit type on free hexes
for both Jade and Ember. Selection uses 3D collision picking on physics layer 2,
with hex ground picking on layer 1.

Panning stays within 25.5 world units of the opening focus on each ground axis.
The opening orthographic size is 55 units; zoom spans 14–82 units so you can
inspect the field closely or see the whole expanded landscape.
Zoom and tilt are limited to keep the view usable and above the battlefield.
Speeds, pan limits, and zoom limits are adjustable on `CameraRig` in the inspector;
keyboard bindings live in Project Settings → Input Map. The small title and
control legend appear only at runtime. Actions use axial hex distance (at most three),
including adjacent targets, and can pass over occupied hexes; no line-of-sight
restriction is applied. The battle ends as soon as either team has no surviving units. Turn, victory, combat, and movement rules live in `scripts/unit_selection.gd`;
pawns store their own action allowances in `scripts/placeholder_unit.gd`.

## Rebuilding the initial layout

`tools/build_battlefield.gd` is the deterministic authoring entry point. It creates
`tools/battlefield/authoring_context.gd`, which holds the shared palette, packed prop
cache, RNG and primitive mesh helpers, then runs the modules in order:

- `materials.gd` authors the palette and weathering shaders.
- `props.gd` builds the reusable lantern, blossom tree, bamboo, lotus and gate scenes from `level_plan.tres` prop templates.
- `ground_zones.gd` defines the path, plaza and meadow zones shared by the field, shader and vegetation clearing.
- `field.gd` builds tile contents from the shared grid coordinates and ground zones.
- `level_plan.tres` stores the authored placements, counts, reusable prop templates, ruin details, Moonwell cell, terraces, wetlands and lighting tuning; its exported fields are editable in the inspector. `level_plan.gd` validates it against `level_plan_schema.json`, which is generated by `tools/build_level_plan_schema.gd`.
- `landscape.gd` consumes the level plan to build the terraces, wetlands, gardens and ruins. `sanctuary_details.gd` builds the cloud guardians and ground cover.
- `scene_assembly.gd` reads the same plan for the foundation, gate approach, margins, atmosphere and lighting, then adds the camera and starting units.

`tools/static_geometry.gd` merges static surfaces and
batches repeated scenery during authoring; `tools/generated_resources.gd` saves the
resulting meshes and materials as shared external resources. Mesh resources are saved
with Godot compression. The Web preset excludes authoring tools and concept references.
Combat ability rules and descriptions live in `scripts/combat_rules.gd`;
`scripts/skirmish_grid.gd` calculates deployment and movement routes. The
controller retains turn flow, selection, and encounter state. Edit
`scenes/units/skirmish_tuning.tres` to tune attack range, damage, mark bonus,
and opening formation spacing; the Skirmish node can also use a different resource.
The Guardian and Naga generators share geometry helpers in
`tools/organic_unit_builder.gd`. Run the encounter checks with
`godot --headless --path . --script tools/tests/check_unit_profiles.gd` and
`godot --headless --path . --script tools/tests/check_tuning.gd`. Resource paths are
refreshed during authoring so stored paths always match their actual folders. Normal
game/editor use does no conversion.
Grid dimensions, `grid_position()`, axial coordinates and neighbors live in
`scripts/hex_grid.gd`, shared by `tools/battlefield/field.gd` and the runtime movement
controller. `ground_material()` reads `ground_zones.gd`, whose parameters are applied
to the shader as uniforms. `hex_grid.gd` also derives the environment scale from the
field size and its authored reference size; scene assembly applies it to the landscape
groups, and the ground shader uses it to grow the paths and plaza with the field. Team,
highlight and effect colors live in
`scripts/spirit_palette.gd`.
`materials/sanctuary_ground.gdshader` defines continuous paths, stone joints, and
moss coverage in world coordinates. `materials/weathered_surface.gdshader` controls
scenery grain and weathering, and `materials/lotus_water.gdshader` controls pool ripples.
These procedural textures work in the configured Compatibility renderer and require
no image imports or external packages. The scene root groups and grid cells remain editable directly
in Godot without running the generator. The HUD layout and presentation tuning live in
`scripts/hud_style.gd`; the HUD reads the saved grid dimensions and cell count, and the
movement controller discovers all cells in `BattlefieldGrid`.
To regenerate them:

```sh
godot --path . --rendering-method gl_compatibility --script tools/build_battlefield.gd
```

After intentionally changing the level-plan structure, regenerate its schema:

```sh
godot --headless --path . --script tools/build_level_plan_schema.gd
```

Regeneration requires a working graphics display and the Compatibility renderer.
The generator rejects `--headless` before changing files because Godot's dummy
renderer does not serialize MultiMesh transform buffers. On a machine with Xvfb
installed, prefix the command with `xvfb-run -a` for an unattended rebuild.

Regeneration **overwrites the battlefield and prop scene files and their generated
mesh/material files**, including any manual scene edits. Normal game/editor use does
not run this script. Temporary validation scripts and preview renders belong in the
ignored `tmp/` directory.

## Lantern Spirit

The encounter includes the Lantern Spirit from the unit sheet in
`references/sw_concept_2.png`, with materials that match the sanctuary palette in
`references/sw_concept_1.png`. Its glowing amber paper body, gold ribs, blue swept
pagoda roof, hanging hook, prayer seals, red tassel, streaming silks, and two flame
wisps are native editable Godot meshes referenced from `scenes/units/lantern_visual.tscn`.
The generated meshes and materials live in the shared external resource folders.
The spirit sways at rest, rises and banks with trailing silk in motion, and leans
into its attacks. **Ember Bolt** is its basic attack. **Spirit Pulse** fires a
larger firebolt that deals one damage and pushes a surviving enemy one hex away
when the destination is free.

`lantern_spirit.tscn` inherits the shared pawn scene and replaces its visible body,
head, pick shape, and label heights. `scripts/lantern_spirit.gd` extends the shared
unit behavior with character motion and fire effects. To rebuild the visual mesh
scene after editing its authoring source:

```sh
godot --headless --path . --script tools/build_lantern_spirit.gd
```

This overwrites only `scenes/units/lantern_visual.tscn` and its generated external
resources. No rebuild is needed to play.


## Celestial Kitsune

The Celestial Kitsune follows the upper-right concept in `references/sw_concept_2.png`:
an ivory fox with pointed rose ears, crimson brows and cheek seals, a layered chest
ruff, vermilion collar, gilded bells, amethyst mirror, and nine curling spirit tails.
Each plume blends from ivory into pink, violet, or blue and carries pale sacred-light
veins. The fox breathes, its tails sway independently, and small light motes hover
around the fan. All geometry is referenced from `scenes/units/kitsune_visual.tscn`
and is visible in the editor; the body, each tail and the motes merge their parts by
material so each animated group is a few saved meshes. No external textures or
runtime mesh generation are needed.
`materials/kitsune_spirit.gdshader` supplies the tail colors and gentle emission in
the project's Compatibility renderer. Attack effects share the projectile and ring
helpers and named tuning in `scripts/combat_effects.gd`.

The Kitsune bounds with diagonal leg strides and crouches before releasing
**Foxfire**, its basic attack. **Mirage Rush** fans the tails and sends three
violet-blue fox silhouettes to mark an enemy. The next allied basic attack against
that enemy deals one extra damage. The mark expires at the end of the turn.
All three echoes share the saved `generated/meshes/kitsune_mirage_echo.res`.

`celestial_kitsune.tscn` inherits the shared pawn scene with its own picking volume,
label heights, and visual. `scripts/celestial_kitsune.gd` adds animation and effects;
the common controller still validates all movement, targeting, turns, and damage.
To regenerate just the editable visual after changing its authoring source:

```sh
godot --headless --path . --script tools/build_celestial_kitsune.gd
```

This overwrites only `scenes/units/kitsune_visual.tscn` and its generated external
resources. The small Mirage Rush silhouette is a separate saved mesh:

```sh
godot --headless --path . --script tools/build_kitsune_echo.gd
```

No rebuild is needed to play.

## Lotus Guardian

The Lotus Guardian follows the middle-right concept in `references/sw_concept_2.png`:
a serene robed protector rising from a giant pink lotus on a lily pad.
Layered white, cyan, and teal robes flow from a gold sash, with wide draped sleeves,
a lotus-crowned headdress, gold hairpins, long dark hair, and small blossoms drifting
around her. The lily pad, layered petals, trailing sashes,
and floating flowers are native editable meshes referenced from
`scenes/units/lotus_guardian_visual.tscn`; parts merge by material and each animated
group stays a few saved meshes. The body breathes, the hair and ribbons sway, the
blossoms orbit, and the guardian's light pulses. No imported textures or runtime mesh
generation are needed.

The Guardian glides with her lotus and raises a sleeve to fire **Petal Dart**, her
basic attack. **Lotus Ward** raises both sleeves and sends petals to an ally or
herself. The teal ward dome signals a shield that absorbs one damage and expires
at the start of the Guardian's team's next turn.
`materials/lotus_ward.gdshader` supplies the rim-lit dome in the project's
Compatibility renderer.

`lotus_guardian.tscn` inherits the shared pawn scene with its own picking volume,
label heights, and visual. `scripts/lotus_guardian.gd` adds animation and the ward
effect; the common controller still validates all movement, targeting, turns, and
damage. To regenerate only the editable visual after changing its authoring source:

```sh
godot --headless --path . --script tools/build_lotus_guardian.gd
```

This overwrites only `scenes/units/lotus_guardian_visual.tscn` and its generated
external resources. No rebuild is needed to play.

## Shadow Naga

The Shadow Naga follows the lower-left concept in `references/sw_concept_2.png`:
a serpentine jungle spirit steeped in miasma. A deep indigo and violet scaled coil
rises into an ivory-bellied dragon neck and horned head with glowing gold eyes, a
swept purple mane, a gold collar and a crimson throat tassel. Pink lotus blossoms
drift near the neck, while translucent violet
miasma trails curl around the coil. All geometry is native editable meshes referenced
from `scenes/units/shadow_naga_visual.tscn`; the body, head, mane, blossoms and miasma
merge by material so each animated group stays a few saved meshes. The body breathes
and sways, the head and mane move independently, the miasma drifts, the blossoms bob
and the light pulses. No imported textures or runtime mesh generation are needed.

The Naga slithers with a coil wave and strikes forward to release **Venom Fang**,
its basic attack. **Miasma Cloud** spits three venom motes into a green cloud,
dealing one damage to the selected enemy and to enemies on adjacent hexes.
`materials/shadow_miasma.gdshader` supplies the animated translucent fog in the
project's Compatibility renderer.

`shadow_naga.tscn` inherits the shared pawn scene with its own picking volume, label
heights, and visual. `scripts/shadow_naga.gd` adds animation and the miasma effect;
the common controller still validates all movement, targeting, turns, and damage. To
regenerate only the editable visual after changing its authoring source:

```sh
godot --headless --path . --script tools/build_shadow_naga.gd
```

This overwrites only `scenes/units/shadow_naga_visual.tscn` and its generated external
resources. No rebuild is needed to play.

## Talisman Exorcist

The Talisman Exorcist follows the lower-right design in
`references/sw_concept_2.png`. The broad conical hat, red-trimmed ivory robes,
trailing silk, and floating paper charms distinguish both teams' seal casters.

**Talisman Bolt** throws a paper charm at an enemy. **Binding Seal** places
three charms and a glowing circle around an enemy, removes any active ward,
and prevents voluntary movement on that enemy's next turn. The enemy can
still attack or use its special. A **B** on its badge indicates the bind.

Rebuild the baked model with
`godot --headless --path . --script tools/build_talisman_exorcist.gd`.

## Storm Dragon Wisp

The Storm Dragon Wisp follows the middle-left concept in
`references/sw_concept_2.png`. A floating blue-violet serpentine body, pale
belly, swept luminous mane, branching horns, and long whiskers form its silhouette.
It sways at rest, banks in motion, and leans forward to cast.

**Spark Breath** strikes one enemy with lightning. **Chain Lightning** deals
the configured attack damage to its target and jumps once to the nearest other
enemy within two hexes of that target. Ties follow roster order. Wards absorb
damage normally, and a lethal first hit still allows the jump.

Rebuild its baked visual with
`godot --headless --path . --script tools/build_storm_dragon_wisp.gd`.

## Elemental combinations

Miasma Cloud coats unwarded survivors until the end of their next turn.
Green orbiting motes and a V badge show this coating.

- **Combustion** — Spirit Pulse ignites a coated target, hits adjacent enemies,
  and gains the configured reaction bonus against each coated victim.
- **Storm Surge** — Chain Lightning gains the reaction bonus against coated
  victims. Both reactions consume the coating.
- **Mirage Resonance** — Mirage Mark also boosts the next Spirit Pulse or
  Chain Lightning hit and is consumed. Its bonus stacks with miasma reactions.
- **Purification** — Lotus Ward cleanses an ally's miasma. An active ward
  prevents Miasma Cloud from applying its coating.

Special targeting previews include Combustion's expanded area and list
the available reaction bonuses. Reaction damage is editable through
`reaction_bonus` in `scenes/units/skirmish_tuning.tres`.

## Special ability cooldowns

Each unit tracks its own cooldown. Specials begin ready and start recharging
only after a valid cast. The counter decreases at the start of that unit's
team's turn. Every special has a 1-turn cooldown and becomes ready on that
unit's next team turn.
Basic attacks remain available while a special recharges.

The Special button displays Ready or its remaining recharge turns. The tooltip
explains the cooldown duration. Durations are editable through
`special_cooldown_turns` in each reusable unit scene.

## Wanyudo

Wanyudo follows the flaming wheel and red mask in `references/sw_concept_3.png`.
Both teams field one with 5 HP, 3-hex movement, and a 1-turn special cooldown.
Cinder Bolt is its basic attack. Cinder Trail sends a burning wheel toward the
target and damages enemies on the highlighted line when it arrives. Its fire
can consume miasma and Mirage Marks for bonus damage.

Rebuild the editable visual with
`godot --headless --path . --script tools/build_wanyudo.gd`.

## Yuki-onna

Yuki-onna follows the blue kimono, pale face, dark hair, and snowflake ornaments
in `references/sw_concept_3.png`. Both teams field one with 4 HP, 3-hex movement,
and a 1-turn special cooldown.

**Snowflake Dart** is her basic attack. **Frost Path** freezes the target's hex
and the next two hexes away from the caster, limited by the battlefield edge.
Enemies standing on the path cannot move through their next turn, but can
still attack. Frozen ground blocks enemy movement until Yuki-onna's team's
next turn. Allies can cross it freely. Icy ground, crystals, and ice bands
show the effect, while the status panel and F badge identify frozen units.

Rebuild her editable model with
`godot --headless --path . --script tools/build_yuki_onna.gd`.
