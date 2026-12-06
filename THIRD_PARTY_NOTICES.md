# Third-party art: Experiment John 0.11.666

Pistol, rifle (fictional AK-44 slot), and shotgun meshes are adapted from **Ultimate Guns Pack** by **Quaternius**.

- Author's pack page: https://quaternius.com/packs/ultimategun.html
- Author's public download folder: https://drive.google.com/drive/folders/12V-mHNB6bnW2WzgpJfRBQd-TG4pOO3yx
- License: **CC0 1.0 Universal**, https://creativecommons.org/publicdomain/zero/1.0/
- Original files: `Pistol_1.blend`, `AssaultRifle2_1.blend`, `Shotgun_1.blend`.
- Included author license: `Quaternius-License.txt` alongside the release, or `models/source/Quaternius_UltimateGuns/License.txt` in the source archive.
- Download URLs, byte lengths and SHA-256: `weapon-provenance.json` alongside the release, or `models/source/Quaternius_UltimateGuns/provenance.json` in the source archive.
- Adaptations: game-scale normalization, grip/forward-axis conversion, old Blender material conversion to glTF PBR. Geometry retains the author's low-poly style. The AK-44 name and gameplay values are fictional.

Downloaded Blender files were processed with automatic scripts disabled. `tools/download_weapon_assets.py` and `tools/convert_weapon_assets.py` reproduce the import. They replace the three corresponding procedural GLBs; running older model generators afterwards can overwrite them. Characters, organs, room, and physical props are project-created assets.

## Grenade model (0.14)

The grenade prop is **Grenade** by **Kenney**, CC0 1.0.
The model is included in the [Shooter Asset Library catalogue](https://github.com/Touhid-HZ/shooter-asset-library/tree/main/assets/weapons).
[Source GLB](https://raw.githubusercontent.com/Touhid-HZ/shooter-asset-library/main/assets/weapons/k-weapon-grenade.glb).
[Author's CC0 terms](https://kenney.nl/support).
Changes are centering the game prop and using the scene's lighting.

## Sound effects and nonverbal voices (0.9.0)

Kenney: **Impact Sounds**, **RPG Audio**, **Interface Sounds**, all **CC0 1.0 Universal**.

- https://kenney.nl/assets/impact-sounds
- https://kenney.nl/assets/rpg-audio
- https://kenney.nl/assets/interface-sounds

The actual excerpts include steps, wood/metal/soft/stone impacts, handling, latches, and UI clicks. Original archives, author license files and SHA-256 metadata are preserved in `audio/source/`. No announcer speech is used.

**thebardofblasphemy**, *grunts of male death and pain*, **CC0 1.0 Universal**: https://opengameart.org/content/grunts-male-death-and-pain . This is a voluntarily published recording of the author's own voice. Adaptations: five short nonverbal cuts, silence trimming, mono 22050 Hz, gain and fades. Source SHA-256 and cut times: `audio/source/voice-provenance.json`; license: `audio/source/Voice-License.txt`.

Breathing, stylized wheezing, firearm reports, explosion, ambience, ricochets/case clinks and several short effects were synthesized for this project by `tools/make_audio.py`. Wheezing is a designed gameplay sound, not a clinical recording. The catalog and mapping are in `audio/catalog.json` and `audio/source/adaptations.json`. The release's `Audio-Licenses` folder includes the licenses and provenance; the source ZIP includes the original data.

Halloween title artwork, animated button drips and pumpkin lamps are original code-drawn/procedural visuals. The menu uses Godot’s bundled fallback font; no third-party image or font downloads were added.

## Generated title illustration (0.10.666)

assets/menu/halloween-illustration.png was generated using OpenAI's built-in image_gen tool from the user's crop of the preceding project artwork. It is displayed as a native Godot texture. No external artist attribution or downloaded stock artwork is claimed. Generation prompt and provenance: assets/menu/illustration-prompt.txt. The image was inspected for composition, 2D print style, legibility, and absence of text.

## Arsenal update 0.11.666 — original downloaded model data

All six source downloads are explicitly CC0 1.0 on their source pages. Original files, saved source pages, download URLs, SHA-256 and conversion notes are in models/source/ArsenalUpdate.

- Sniper — CreativeTrio: https://poly.pizza/m/lpvx546Djt
- Machete — CreativeTrio: https://poly.pizza/m/SMBU5kBYtZ
- Molotov — CreativeTrio: https://poly.pizza/m/jsmWZYqVlM
- Chef Knife — MilkAndBanana: https://poly.pizza/m/deYbqWPM0f
- Hunters Knife (adapted for the throwing-knife slot) — CreativeTrio: https://poly.pizza/m/a2avVUVeYD
- Scalpel set — Innerscene: https://www.innerscene.com/tools/library/3d-parts/scalpel-set-31709647

CC0 dedication: https://creativecommons.org/publicdomain/zero/1.0/
Adaptations: grip and axis normalization, scale, removal of unused objects/rigs, extraction of a single scalpel, texture size capped at 1024, reduced scalpel metalness for mobile readability. Sources processed in Blender with automatic scripts disabled. Model names do not imply endorsement by a real manufacturer.

Five new effects (sniper, blade_swing, blade_hit, bottle_break, fire) are original deterministic synthesized sounds created for this project. Generator: tools/make_arsenal_audio.py. Manifest: audio/source/ArsenalDSP.json.

Godot Engine is MIT licensed: https://godotengine.org/license/

## Update 0.12.666 — levels, previews and menu

The three additional levels, procedural rock shapes, machinery, interface code and map screenshots are original project work. Visual UI references are documented in UI_REFERENCES.md; no third-party UI images or assets were copied. assets/menu/map-0.png through map-4.png are native renders of the game's own scenes. The previous AI-generated Halloween illustration is retained as a fallback resource.

## Zombie locomotion

Quaternius, Universal Animation Library 1 and 2 (Standard), CC0 1.0.
- https://quaternius.com/packs/universalanimationlibrary.html
- https://quaternius.com/packs/universalanimationlibrary2.html
- https://creativecommons.org/publicdomain/zero/1.0/

models/zombie.glb combines the mannequin, Walk_Loop, Jog_Fwd_Loop and Death01 from UAL1 with Zombie_Idle_Loop, Zombie_Walk_Fwd_Loop and Zombie_Scratch from UAL2. Rebuilt by tools/combine_zombie_clips.py from the original Standard archives mirrored in MightyBubble/Ludots-Assets.

Walk_Loop and Jog_Fwd_Loop are also sampled by tools/bake_john_gait.gd into rotation targets for the original John character.

## Physgun model

**Lightning Gun** by **Quaternius**, CC0 1.0 Universal.
[Model page](https://poly.pizza/m/Nl8qWErOw2) · [Creator's pack](https://quaternius.com/packs/scifigun.html)
· [Source GLB](https://static.poly.pizza/8a1950c4-4bda-46ae-a9e3-baacddca5d59.glb).
The imported model was resized and given a softly emissive barrel.
