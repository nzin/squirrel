# Art credits and sourcing

Keep this file up to date: every image in `godot/assets/` must have a line here
with where it came from and under what licence it may be used.

## Sound

**The music and fanfares are ours**: an arcade fighting-game soundtrack synthesized from scratch by
[`tools/make_arcade_music.py`](tools/make_arcade_music.py) (pure Python): no licence issue.
**Most effects are ours too**, synthesized by [`tools/make_sounds.py`](tools/make_sounds.py).
`make sounds` regenerates both.

**17 effects are from [Kenney](https://kenney.nl)** (Creative Commons Zero, CC0 - no
attribution required, but thank you!). They are `.ogg` files in `godot/assets/audio/sfx/`
that take priority over the synthesized `.wav` of the same name:

| Game sound | Kenney pack | Original file |
|---|---|---|
| `hit` | [Impact Sounds](https://kenney.nl/assets/impact-sounds) | `impactPunch_medium_001` |
| `fist_hit` | Impact Sounds | `impactPunch_heavy_001` |
| `shield_clang` | Impact Sounds | `impactMetal_heavy_001` |
| `box_bump` | Impact Sounds | `impactWood_medium_001` |
| `land` | Impact Sounds | `impactSoft_medium_001` |
| `splat` | Impact Sounds | `impactSoft_heavy_001` |
| `smash` | Impact Sounds | `impactPlank_medium_001` |
| `stomp` | Impact Sounds | `impactWood_heavy_000` |
| `mole_pop` | Impact Sounds | `impactMining_001` |
| `shop_bell` | Impact Sounds | `impactBell_heavy_000` |
| `coin` | [RPG Audio](https://kenney.nl/assets/rpg-audio) | `handleCoins2` |
| `buy` | RPG Audio | `handleCoins` |
| `ui_move` | [Interface Sounds](https://kenney.nl/assets/interface-sounds) | `tick_001` |
| `ui_select` | Interface Sounds | `confirmation_001` |
| `ui_back` | Interface Sounds | `close_001` |
| `pause` | Interface Sounds | `open_001` |
| `no_money` | Interface Sounds | `error_001` |

To swap any other sound for a better file, drop a file with the same name into the
folder and add a row here. CC0 / CC-BY music would be fine too (CC-BY needs attribution).

## Original artwork

The underwater background of the dive levels (10b-12b), `underwater_far.png` and
`underwater_floor.png`, is ours: drawn from scratch by
[`tools/make_underwater_art.py`](tools/make_underwater_art.py). So is the narwhal that swims there,
`narwhal_1..3.png`, by [`tools/make_narwhal_art.py`](tools/make_narwhal_art.py), and the walker on
its sea bed, `sea_mecha_1..6.png`, by [`tools/make_sea_mecha_art.py`](tools/make_sea_mecha_art.py),
and the treasure chest found there, `treasure_chest_full.png` and `treasure_chest_empty.png`, by
[`tools/make_treasure_chest_art.py`](tools/make_treasure_chest_art.py).

None of the characters is: the sprites we once drew (the owl, an earlier hedgehog, fox, bee and
dwarf) were replaced. They are either inherited prototype art (next section) or licensed art kept
out of the repository (see "Local-only licensed art").

## Inherited artwork - origin not recorded

These came with the original prototype and **their origin and licence were not
documented**: `squirrel.png`, `skunk_*`, `beaver*`, `croco*`, `mole*`, `bird_*`,
`ptero*`, `tree*`, `cloud*`, `rainbow_acorn.png`, `background*.jpg`.
The `space_skunk_*` frames are the `skunk_*` ones with a helmet drawn on by
[`tools/make_space_skunk_art.py`](tools/make_space_skunk_art.py): the helmet is ours, the skunk under
it has the same unrecorded origin. So is `space_squirrel.png`, from `squirrel.png`
([`tools/make_space_squirrel_art.py`](tools/make_space_squirrel_art.py)). So are `swimmer_1..2.png`, the
squirrel in a wetsuit with an oxygen bottle that swims in the dive levels without the Diver Armor
([`tools/make_swimmer_art.py`](tools/make_swimmer_art.py): drawn there, around the head of `squirrel.png`).
Before any public release, find where each came from (or replace it) and
record it here. `misc/` holds the source files of some of them.

## Thanks

Some characters used in local builds are by **Robert Brooks, [Game Developer
Studio](https://www.gamedeveloperstudio.com)** - hand-drawn 2D game assets
sold (and sometimes given away) on his store and showcased on his YouTube channel
[@gamedeveloperstudio](https://www.youtube.com/@gamedeveloperstudio/videos).
Please support his work by buying the packs rather than copying them.

## Local-only licensed art (NOT in the repository)

`godot/private/` is git-ignored. Whatever lives there is optional: the game
uses it when present and falls back to built-in art when not, so the repo works
without it.

| Local file | Replaces | Fallback |
|---|---|---|
| `private/shopkeeper.png` (or `assets/shopkeeper.png`, found first) | the shop owner | no figure: the ware descriptions appear in a plain note panel |
| `private/explosion_1..9.png` | the Exploding Chestnut's explosion animation (9 frames, an orange cartoon blast with a shockwave ring and debris) | the plain orange burst |
| `private/mushroom_1..10.png` | the Pinecone Bomb's explosion when it hits something in the air (a rising mushroom cloud, 10 frames); also the chestnut's fallback | a plain white ring |
| `private/groundburst_1..9.png` | the Pinecone Bomb's explosion when it lands (a burst spreading along the ground, 9 frames) | the mushroom cloud, else the ring |
| `private/owl_1..3.png` | the owl (runs 5-6 and 16-18): eyes open, a blink and a sleepy look, shown as a blinking, drowsy owl; it swoops in slow wide waves | **none: no owls spawn** |
| `private/bee_1..4.png` | the bee swarm (runs 17-18): a cartoon bumblebee, 4 flapping frames | **none: no bees spawn** |
| `private/raccoon_1..9.png` | the raccoon (runs 16 and 18): 4 prowling frames, plus sitting up, holding a pot, raising it to throw, and eating; it throws nuts at the squirrel | **none: no raccoons spawn** |
| `private/diver_1..5.png`, `private/diver_harpoon.png` | the Diver Armor (one-run shop item): the squirrel as an animated diver, and the harpoon it throws (made by `tools/make_diver_art.py` from five source frames kept in `misc/diver/`) | the squirrel sprite and a drawn harpoon |
| `private/virus_1..9.png`, `private/virus_bomb.png` | the third boss (run 18, 36, ...): a pink monster with viruses on its back, 4 walking frames and 5 throwing poses, and the virus it lobs (made by `tools/make_virus_boss_art.py` from nine source frames kept in `misc/virus/`) | a giant skunk that lobs a drawn virus |
| `private/torch.png`, `private/flame_1..7.png` | the night-mode torch (runs 7-9): a candle in a cage on a pole, and its 7-frame flame animation (made by `tools/make_torch_art.py` from two source images kept in `misc/night/`) | a drawn torch and a flickering drawn flame |
| `private/phoenix_1..17.png`, `private/fireball_1..3.png` | the phoenix of the night runs (7-9): 4 frames of burning ashes, 5 of its birth, 8 of its flight, and 3 fireball frames (made by `tools/make_phoenix_art.py` from 20 source images kept in `misc/phoenix/`) | **none: no phoenix spawns** |
| `private/snake_1..4.png` | the snake of the night runs 8-9 (4 slithering frames; made by `tools/make_snake_art.py` from 4 source images kept in `misc/snake/`) | **none: no snake spawns** |
| `private/cyclop_1..20.png` | the cyclops boss (end of night run 9): a club-swinging cyclops, 4 walking frames, 10 of the club attack and 6 of the earthquake (made by `tools/make_cyclop_art.py` from 20 source images kept in `misc/cyclop/`) | a giant beaver |
| `private/acorn_flat.png`, `private/acorn_tilted.png` | the regular acorn: lying flat when thrown, tilted when it pops out of a box and on the shop icons (made by `tools/make_acorn_art.py` from the two source images kept in `misc/acorn/`) | a drawn brown acorn |
| `private/platform_short.png`, `private/platform_long.png` | the wooden platforms of the water runs (10-12), made by `tools/make_platform_art.py` from the two source images kept in `misc/platforms/` | a drawn plank |
| `private/plant_1..5.png` | the carnivorous plants of the water runs (10-12): 5 frames of a biting plant (made by `tools/make_plant_art.py` from 5 source images kept in `misc/plant/`) | a drawn plant |
| `private/alien_1..6.png` | the alien boss of run 12: a big-headed alien in a domed flying machine, 3 frames flying and 3 dropping bombs (made by `tools/make_alien_art.py` from 6 source images kept in `misc/alien/`) | a drawn flying machine |
| `private/spaceman_1..12.png` | the spaceman of runs 12-15: a spaceman with a big glass helmet and a blaster, 4 frames walking, 4 jumping, 4 running and shooting (made by `tools/make_spaceman_art.py` from 12 source images kept in `misc/spaceman/`) | a drawn spaceman |
| `private/moon_sky.png`, `private/moon_surface.png` | the looping moon background of runs 13-15: a slow starry sky with planets, and the cratered ground (made by `tools/make_moon_art.py` from the source picture kept in `misc/moon/`) | a plainer drawn moon |
| `private/space_tank_1..13.png` | the space tank of the moon runs (13-15): 3 frames driving, 4 getting ready, 3 firing and 3 packing up (made by `tools/make_space_tank_art.py` from 13 source images kept in `misc/space_tank/`) | a drawn tank |
| `private/golem_1..11.png` | the rock golem, boss of run 15: 3 frames walking, 4 of its slam and 4 of its throw (made by `tools/make_golem_art.py` from 11 source images kept in `misc/golem/`) | a giant croco |
| `private/octopus_1..6.png` | the octopus, boss of 12b: 3 frames attacking and 3 swimming, mirrored (made by `tools/make_octopus_art.py` from 6 source images kept in `misc/octopus/`) | a drawn octopus |
| `private/narwhal_1..3.png` | optional: clean frames of a bought narwhal (tail level, up, down), on one 2:1 canvas, facing left | our own drawn narwhal (`assets/narwhal_1..3.png`) |
| `private/piranha_1..2.png` | the piranha of 12b (mouth closed, mouth open), from two licensed pictures cut out by [`tools/make_piranha_art.py`](tools/make_piranha_art.py), on one canvas facing left | a piranha drawn by the game itself |
| `private/sea_mecha_1..6.png` | optional: clean frames of a bought underwater walker (3 walking, 3 shooting), on one 5:4 canvas, facing left, feet on the bottom edge | our own drawn walker (`assets/sea_mecha_1..6.png`) |
| `private/treasure_chest_full.png`, `treasure_chest_empty.png` | optional: clean pictures of a bought treasure chest (open and full, open and empty), both on the same 19:16 canvas, standing on the bottom edge | our own drawn chest (`assets/treasure_chest_*.png`) |
| `private/boar_1..3.png` | the second boss (run 6, 24, ...) with a cleaver-wielding boar, 3 frames for a pseudo animation | a giant croco |

The acorn pictures were cut out of screenshots too (flat gray background with faint diagonal lines); their pack and licence are **not recorded yet**: fill them in and buy the pack before sharing any build.

The platform pictures were cut out of screenshots too (flat gray-blue background); their pack and licence are **not recorded yet**: fill them in and buy the pack before sharing any build.

The carnivorous plant frames were cut out of screenshots too (flat light-gray background with guide lines); their pack and licence are **not recorded yet** either: fill them in and buy the pack before sharing any build.

The alien frames were cut out of screenshots too (flat light-gray background with guide lines); their pack and licence are **not recorded yet** either: fill them in and buy the pack before sharing any build.

The spaceman frames were cut out of screenshots too (flat gray background with faint guide lines); their pack and licence are **not recorded yet** either: fill them in and buy the pack before sharing any build.

The moon landscape is a 1920x1200 flat vector illustration supplied as a single picture; its source and licence are **not recorded yet**: fill them in (and check that the licence allows use in a game) before sharing any build.

The space tank frames were cut out of screenshots too (flat gray background); their pack and licence are **not recorded yet** either: fill them in and buy the pack before sharing any build.

The rock golem frames were cut out of screenshots too (flat gray background with guide lines); their pack and licence are **not recorded yet** either: fill them in and buy the pack before sharing any build.

The virus monster frames were cut out of screenshots too (flat gray background with faint diagonal lines); their pack and licence are **not recorded yet** either: fill them in and buy the pack before sharing any build.

The cyclops frames were cut out of screenshots too (flat gray background); their pack and licence are **not recorded yet** either: fill them in and buy the pack before sharing any build.

The snake frames were cut out of screenshots too (flat light-gray background with guide lines); their pack and licence are **not recorded yet** either: fill them in and buy the pack before sharing any build.

The phoenix frames and fireballs were cut out of screenshots too (the fireballs still carry a faint watermark in the sources, which the tool drops); their pack and licence are **not recorded yet** either: fill them in and buy the pack before sharing any build.

The torch and flame images were cut out of screenshots too (flat blue-gray background); their pack and licence are **not recorded yet** either: fill them in and buy the pack before sharing any build.

The diver frames were also cut out of screenshots (a flat gray background with guide lines); their pack and licence are **not recorded yet** (fill them in here, and buy the pack, before sharing any build).

The shopkeeper is the *Explorer character animated game sprite* from
[gamedeveloperstudio.com](https://www.gamedeveloperstudio.com/graphics/viewgraphic.php?page-name=Explorer-character-animated-game-sprite&item=1r6w4q805l5b592i6s)
(artist Robert Brooks, standard licence, $11.95); the boar boss is another
gamedeveloperstudio.com character (the "boar enemy" pack - find it in the store and
record its exact name here). Both were cut out of **screenshots**,
not downloaded from the store, so they are low resolution (faint grid lines from the
screenshot background remain) and **you do not hold a licence for them until you
buy the packs**. Buy them and replace the files with the
store's HD PNG frames before sharing or distributing any build. Never commit them, and
don't commit screenshots showing them (`docs/shop.png` and `docs/local-*.png` are
ignored for that reason).

## Getting more characters

- **Not used: screenshots of other people's games or videos.** The
  @gamedeveloperstudio YouTube channel promotes the **paid asset store**
  [gamedeveloperstudio.com](https://www.gamedeveloperstudio.com) (a few packs are
  free). Its [licence](https://www.gamedeveloperstudio.com/license.php) (checked
  Nov 2026) lets you use assets *downloaded from the store, free or bought* in
  commercial games, modified, without attribution - but **forbids redistributing
  the asset files themselves**. So:
  - frames grabbed from the videos are not licensed assets - don't use them;
  - if you buy or download a pack (e.g. the *Dwarves Character Pack*), keep the
    raw PNGs **out of this public repository** (gitignore them, or use a private
    repo) and record the purchase here; shipping them inside the built game is fine;
  - read the licence again before relying on this summary.
- **Safe sources**: [Kenney](https://kenney.nl/assets) (CC0), CC0 packs on
  [OpenGameArt](https://opengameart.org) (check each item's licence; CC-BY needs
  attribution here), free-licence packs on itch.io, or your own drawings
  (GIMP).

## Adding an enemy from a new sprite

1. Put the PNG frames in `godot/assets/` (characters face **left**, transparent
   background, same aspect ratio as the in-game size so nothing is distorted).
2. Run `python3 tools/sprite_hitbox.py frame1 frame2 ...` - it ignores transparent
   margins and thin tails and prints `"hit": Rect2(...)` for the collision box.
3. Add an entry to `Enemy.KINDS` in `godot/scripts/enemy.gd` (size, hp, coins,
   frames, `ai`, optional `shoot`), and a spawn rule in `godot/scripts/game.gd`.
4. Add a row to the credits table above.
