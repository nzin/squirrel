# Squirrel (Godot 4 port)

Godot 4 version of the squirrel game (originally ported 1:1 from a pygame prototype, since removed; it remains in git history).

## Run

Open this folder in the Godot 4 editor and press F5, or:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path godot
```

Controls: **Space** jump (underwater: a swimming stroke), **Shift** throw the equipped weapon, **Q** switch weapon, **D** throw an exploding chestnut, **F** Matrix Fist, **Esc** pause menu (continue / restart / language / controls / quit). Menus: Up/Down, Enter, Left/Right changes the language.

## Game flow

A *game* is a series of **runs**:

1. A run lasts **60 seconds** (progress line along the bottom, timer at the top). Every run is harder: faster scrolling, closer spawns, and a different cast of opponents (see below).
2. **Every 3rd run ends with a boss** (giant beaver, a cleaver-wielding boar, a pink virus-lobbing monster, a club-swinging cyclops at the end of night run 9, then a tougher cycle, except that **run 12 ends with a flying alien**, **run 15 with a rock golem** (see below) and **run 18 with the virus monster**; the boar, the monster, the cyclops and the golem use local-only licensed art, see `CREDITS.md` - without it a giant croco, a giant skunk, a giant beaver and a giant croco take their places). The monster (27 hp) walks in, then swings its tail to **lob viruses** that arc up and come down on you (yellow blink as the warning; jump, or shoot them down with an acorn) before it charges like the others. You get extra acorns, the boss charges after a red blink telegraph, and when it is defeated it goes down in a string of big explosions (bigger than a chestnut's, with a white flash); the run ends 2 seconds later while the game keeps running.
3. A finished run pays a completion bonus, then the screen **fades** to the **shop**; choosing *Next run* fades into the next run (the shop never shows a run number; to begin a game at a later run use `START_AT`, see below).
4. You have **3 lives** (small squirrels under the score, max 6). A hit costs one; you get back up after a moment, blinking and invulnerable, with the obstacle that killed you cleared away. Losing the last life ends the game; *Restart* begins a new one. **Coins, weapons and upgrades reset every game**; only the best score, best run and the language are saved (`user://squirrel.cfg`).

## Economy and weapons

- **Acorns** are ammo, spent per throw (each weapon has an ammo cost). Boxes and rainbow acorns refill them. **Acorns carry over from one run to the next** within a game; a run never starts with fewer than 3.
- **Coins** (gold coin counter, top right): skunk/bird 3, beaver/mole 5, croco/carnivorous plant 6, pterodactyl and spaceman 8, space tank 10, bosses 40-100; `?` boxes 2, rainbow acorns 5, smashed trees 2, plus the run bonus.
- **Lives** are earned by defeating a boss (+1), by finding the rare **1UP heart** on the top cloud row (the only row in runs 10-12) (+1, or 10 coins at the maximum), or in the shop (*Extra Life*, 90 coins). Maximum 6.
- **Health**: every life has **1 health point** at the start of a game (see `START_WITH_HEALTH_POINTS` below), so one hit loses a life. The shop's *More health* (first aid kit icon, 5 levels: 20, 50, 90, 140, 200 coins) makes every life start with one more point (up to 6); the counter next to the first aid kit in the HUD shows the current life's health. A hit that does not kill costs 1 point and gives a 1 s blinking grace (so one contact is one point; a box's side counts too); health is refilled at the start of every run and for every new life. The Diver Armor has its own 30 points and leaves this health untouched.
- **Shop** (between runs; a shopkeeper figure describes each ware in a speech bubble and cheers when you buy if its local art is installed, otherwise the descriptions appear in a note panel): what you cannot pay is grayed out and skipped by the cursor; buy weapons (equipped on purchase), the *Acorn Gust*, the *Bee Protectors*, *Matrix Fist* (pack of 3), the one-run *Diver Armor*, *Extra Life* and the *More health* upgrade (5 levels, first aid kit icon).
- Weapons (see `scripts/weapons.gd`): Acorn, Triple Acorn, Boomerang, Exploding Chestnut (bounces, then explodes: **2 damage to every opponent close by**, within 75 px; sold in packs of 10, thrown with the **D** key like the Matrix Fist is on **F**, and uses no acorns; it blows up on a tree it touches and **burns every tree close by**, 2 coins each), Pinecone Bomb (**bounces along the ground until it reaches an opponent**, then explodes in a mushroom cloud: **5 damage to every opponent close by**, within 100 px), Homing Acorn. Not enough ammo for the equipped weapon falls back to a plain acorn. Every explosion starts with a brief white flash of the whole screen.
- **Acorn Gust** (shop, 100 coins, bought once and kept for the whole game): each throw of an acorn weapon (Acorn, Triple Acorn, Homing Acorn) is fired **3 times in a row**, 0.1 s apart, so with Triple Acorn one press sends three fans (9 acorns). Each volley costs its ammo; when it runs short a volley falls back to a single acorn, and without any acorn the gust stops. Boomerang, Pinecone Bomb, the chestnut (**D**) and the diver's harpoon are thrown once; being knocked out cuts a gust short.
- **Bee Protectors** (shop, 120 coins, can be bought again): **3 small bees**, 10 life points each, fly round the squirrel in a circle, 120° apart (one round in 1.5 s; near the ground the lower part of the circle skims it). When a bee and an opponent touch, **the bee loses 1 point and so does the opponent** (a contact that lasts counts again every 0.5 s); a bee at 0 is gone. They stay for the whole game and **keep their wounds from run to run**. Buying them again gives **each bee 10 more points** (a fallen one comes back with 10) and **1 more damage** per touch (2 after the second purchase, 3 after the third...). Projectiles go past them, the bird you ride is left alone, and the HUD shows each bee's life.
- You can stand on trees and on opponents; collision boxes follow the visible part of each sprite (`hitbox` fractions in `enemy.gd` / `tree_prop.gd`, measured from the art).
- **Ride a bird**: land on a bird and it turns to face right and carries you, flying at the speed of the scrolling so it stays in place on screen (birds never drop anything), until you jump; then it turns back and flies on to the left. Shoot it and you fall.

### Diver Armor (shop, one run)

Bought in the shop for 60 coins and worn for the **whole next run only**: the squirrel becomes a diver (animated walk cycle), has **30 health points** (each contact with a tree, an enemy, an enemy projectile or the boss's charge costs 1; a small bar over the diver and the counter in the HUD show them; boxes are harmless) but **cannot jump**, and **Shift throws harpoons** (1 acorn, plain-acorn damage, no weapon switching) instead of the equipped weapon, which is back the run after. At 0 health points the armor breaks and the run goes on without it: no life is lost, you are the plain squirrel again (it can jump, previous weapon, a brief blink) and the next hit is lethal as usual. The diver art and the harpoon picture are local-only (`private/diver_*.png`, built by `tools/make_diver_art.py`); without them the squirrel sprite and a drawn harpoon are used.

### Matrix Fist (key F)

Bought in the shop as a **pack of 3 charges** (45 coins; a fist + the count appears in the HUD). Pressing **F** starts a 4-second sequence and **the attack starts at second 0**: the squirrel dashes **across the whole screen** (0-1.5 s, ghost trail, invulnerable) and back (1.5-3 s). Meanwhile the world slows to 10 % and the light dims (0-1 s), stays slow, and speeds up with the light returning (3-4 s).

It does not stop at the first thing it meets: **every enemy and tree on the way is hit, once on the way out and once on the way back** - 3 damage per hit, trees are smashed, enemy projectiles destroyed. It flies level with the nearest target ahead (ground, or a flyer's height), never above it. Implemented with `Cfg.time_scale`, which every moving thing multiplies its per-tick movement by, so the slow-motion is smooth.

## Smarter enemies

Data-driven in `scripts/enemy.gd` (`ai`, `shoot`, `shoot_from` in `KINDS`); each run adds `scale_for_run` armor and speed.

| Enemy | Movement | Runs | Shoots (from run) |
|---|---|---|---|
| Skunk | walks | 1-7, 16-18 (and the day runs after) | gas cloud rolling on the ground (3) |
| Bird | sine wave | all runs | never shoots |
| Pterodactyl | blinks, then **dives** at you | 2+ (on clouds) | fireballs (5) |
| Beaver | blinks, then **charges** | 2-3, 8-9 (night), 11-12 | - |
| Mole | **tunnels toward you**, surfaces just ahead | 3-6 (day runs after; not 12-15) | - |
| Spaceman | walks, **floating jumps**, runs at you (see *Water runs*) | 12-15 | blaster bolts (12) |
| Narwhal | swims, aims at your depth, **charges** (dive levels) | 10b-12b | - |
| Sea bed walker | walks the sea bed, **fires a pulse** up at you (dive levels) | 11b-12b | pulses (11b) |
| Croco | **leaps**; **swims** across the water (see *Water runs*) | 4, 6, 10-12 | - |
| Owl *(local art only)* | slow wide **swoops**, blinking | 5-6, 16-18 | - |
| Bee *(local art only)* | fast **zigzag**, in swarms of 3 | 17-18 | - |
| Snake *(local art only)* | **slithers** fast along the ground (only its head and neck are solid; the long body is harmless) | 8-9 (night) | - |
| Raccoon *(local art only)* | prowls, stands up and **throws nuts** at you (a lob), eats, walks on | 16, 18 | nuts |

Each run has its own cast (`Game.RUN_KINDS`, one row per run of the 18-run cycle): the **bird is in every run** and the **pterodactyl in every run but runs 1 and 10**, plus: run 1 skunk only; 2 skunk + beaver; 3 skunk + beaver + mole; 4 skunk + mole + croco; 5 skunk + mole + owl; 6 skunk + mole + croco + owl. Runs 7-9 are the night runs, with casts of their own (bird and pterodactyl as always, plus the phoenix from 7 and the snake from 8, with local art): run 7 skunk; runs 8 and 9 beaver only (no skunk, and no mole in 9). Runs 10-12 are the water runs (the casts of runs 1-3, see *Water runs*) and runs 13-15 the moon runs (the casts of runs 4-6, see *Moon runs*). Runs 16-18 are day runs again with the animals that need local art: 16 skunk + owl + raccoon; 17 skunk + owl + bee swarm; 18 skunk + owl + bee swarm + raccoon. **The content cycles every 18 runs** (`Game.CYCLE_RUNS`): run 19 is like run 1, run 20 like run 2, ... runs 25-27 are night runs again with the phoenix, the snake and the cyclops (run 27); the water and moon runs happen once only, so runs 28-33 are plain day runs with the casts of runs 1-6. The bosses cycle the same way: 3 giant beaver, 6 boar, 9 cyclops, 12 the alien and 15 the rock golem (see below), 18 virus monster, then 21 beaver, 24 boar, 27 cyclops, 30 beaver, 33 boar and 36 virus monster. The difficulty keeps rising with the real run number: opponents get more hit points and the world is faster, as before. Runs 10-12 also have their own terrain (see *Water runs*). The owl, bee and raccoon need their local art: without it they are replaced by the pterodactyl, beaver and croco (`Game.RUN_KIND_FALLBACK`, never twice in a run). Spawns get denser over three runs, then ease off.

### Water runs (10-12)

Runs 10, 11 and 12 (`Game.WATER_FROM_RUN` / `WATER_TO_RUN`; no other run, later cycles included) have **water holes** in the ground and **wooden platforms** on two levels: level 1 (y=405) is reached with a jump from the ground, level 2 (y=310) only with a jump from level 1 (and from there the clouds: these runs have **only one cloud row**, at y=200, between the usual two). Platforms are one-way, like the clouds. The terrain comes in five stretches (`Game.TERRAIN`): a small puddle, a platform over a hole, a two-level stairway over a hole, a **garden** (a platform with a carnivorous plant on it, before a hole) and a **lake** too wide to jump, which must be crossed on the platforms, past a plant on the second one. A run starts with one of each, then they come at random.

**Falling into the water** brings up a crocodile that eats the squirrel: it costs a **whole life**, whatever the health points and even while blinking, and the squirrel gets back up on dry land. In the **Diver Armor** the squirrel **dives** instead, into the run's underwater level (below); once the boss has arrived it only wades across. The water does not interrupt a Matrix Fist either.

**Underwater levels (10b, 11b, 12b)**: falling into the water of run 10, 11 or 12 in the Diver Armor fades into a level under the sea (the HUD shows *RUN 10b*). The diver **swims**: each press of **Space** is a stroke upward, otherwise it sinks slowly to the sandy bed. The run's 60 second clock keeps going; lives, armor and acorns carry over, harpoons can be thrown, the Matrix Fist cannot be used. The opponents are the **narwhal** and, in 11b and 12b, the **sea bed walker** (below); there are no boxes there: the harpoons are refilled by the **treasure chests** (below). When the time is up the run is complete: shop, then the next run, back on land. **12b ends with its own boss, the octopus** (below), so the alien is only met on land. The only way in is the armor (the diver cannot jump, so it dives at the first hole). The background is original art (`assets/underwater_far.png`, `assets/underwater_floor.png`, drawn by `tools/make_underwater_art.py`) with light and bubbles drawn by the game. Try it with `START_AT=10 START_WITH_ARMOR=1 make run`.

**Treasure chests (10b-12b).** Open chests heaped with golden acorns stand on the sea bed, shining; **touching one gives 12 acorns** (`Game.ACORNS_PER_CHEST`), once, and the empty chest scrolls away. One comes along after the first couple of seconds and then every 11-13 s, so 4 or 5 in a dive made early in the run; none on land, and no new ones once the octopus has arrived. They give no coins, are not in anyone's way and can be taken without the armor too. The chest is our own drawing (`assets/treasure_chest_full.png`, `treasure_chest_empty.png`, built by `tools/make_treasure_chest_art.py`); clean pictures of a bought one can replace it, as the same two names in `private/` (both, same proportions).

**The swimmer (dive levels without the armor)**: when the Diver Armor is gone (or was never worn, or its art is not installed), the squirrel swims in a **black wetsuit with yellow fins, a diving mask and an oxygen bottle** on its back, its tail streaming behind and its legs kicking (faster after a stroke). Our own drawing (`assets/swimmer_1..2.png`, built by `tools/make_swimmer_art.py` from the squirrel's head); only its looks change, the collision box is the usual 40x40. Back on land it is the plain squirrel again.

**The narwhal (dive levels only)** swims in from the right at any depth, bobbing. Once it is fully in sight with the diver ahead of it, it **blinks yellow** (the warning) while it moves up or down to the diver's depth, then **charges** straight on: swim over it or sink under it. Its tusk or body costs 1 armor point. It has 4 hp in runs 10-12 and pays 8 coins. If the armor breaks down there the squirrel swims on without it, and after losing a life it is back in the water. It is our own drawing (`assets/narwhal_1..3.png`: tail level, up and down, built by `tools/make_narwhal_art.py`); clean frames of a bought pack can replace it, as `private/narwhal_1..3.png` on one 2:1 canvas, facing left.

**The piranha (12b only)** (`Game.PIRANHA_FIRST`) swims in with its mouth shut and drifts up or down to the diver's depth. Once the diver is close ahead of it, it throws its **mouth wide open** and lunges for half a second: that is its **bite**, which costs **2 points** (2 armor points, or 2 health points without the armor), after which the mouth snaps shut and rests. A closed mouth does no harm, so swim away while it opens, or shoot it: it has 4 hp in run 12 and pays 10 coins. It is licensed art, `private/piranha_1..2.png` (mouth closed, mouth open, on one canvas facing left; built by `tools/make_piranha_art.py` from two pictures); without it the game draws a plainer piranha itself.

**The sea bed walker (11b and 12b)** (`Game.SEA_MECHA_FROM_RUN`) strides along the sand. Fully in sight and not too close, it stops, **blinks yellow** (the warning) and fires a **pulse** of green light up at where the diver was when the blinking began: swim away from there, or shoot the pulse down. It kicks its gun up as it fires, then walks on. Walking into it costs 1 armor point; it has 5 hp in runs 11 and 12 and pays 12 coins (harpoons fly level, so go down to hit it). It is our own drawing (`assets/sea_mecha_1..6.png`: 3 walking, 3 shooting, built by `tools/make_sea_mecha_art.py`); clean frames of a bought pack can replace it, as `private/sea_mecha_1..6.png` on one 5:4 canvas, facing left, feet on the bottom edge.

**The octopus (boss of 12b)** takes the place of the clock's end in 12b: it swims in, has 24 hp and pays 90 coins. It hovers on the right, following the diver up and down, then **blinks red** and attacks, in turn: it **spits three blobs of ink** at the diver (keep swimming, or shoot them down), or **lunges** across the screen at the depth the diver was at when the blinking began (swim well above or below). It fights alone; the harpoon stock is topped up to 18 when it arrives, and while you have fewer, **rainbow acorns** drift by. Beating it ends the run, with an extra life. Its 6 frames (3 attacking, 3 swimming) are local-only (`private/octopus_1..6.png`, built mirrored by `tools/make_octopus_art.py`); without them a drawn octopus is used.

**Carnivorous plants** grow on the floor (on open dry ground) and on the platforms of those runs. A plant is rooted: when the squirrel comes close it **blinks yellow** as a warning, then lunges and snaps, and rests for a second with its jaws harmless. Only its **head** bites (1 health point per contact); jump over it, wait for the rest, or shoot it (4 hits in runs 10-12, 6 coins). It cannot be stood on, and no new one appears once the boss has arrived. Its 5 frames are local-only (`private/plant_1..5.png`, built by `tools/make_plant_art.py`); without them a drawn plant is used.

The casts are those of runs 1-3, except that the **crocodile takes the skunk's place** and, in run 12, the **spaceman takes the mole's** (`Game.WATER_KIND_SWAP`). There are **no trees** in these runs. Boxes keep clear of the water and the platforms, ground opponents only appear on dry land and jump over the holes (all but the crocodile, below), and run 12's boss, the alien, is fought on solid ground (no new terrain once it arrives). The platforms' pictures are local-only (`private/platform_short.png`, `private/platform_long.png`, built by `tools/make_platform_art.py`); without them a drawn plank is used. Try them with `START_AT=10 make run`.

**The crocodiles (runs 10-12)** leap about on dry land, but **swim** where there is water: they go in rather than jump over it, sink until only their head and back show, move faster than ashore and climb out on the other bank; they may also turn up already in the water. A swimming one can still be hit by a thrown acorn (5 hits in all, 6 coins) and still hurts if it swims into you.

**The spaceman (run 12)** walks in with a big glass helmet and a blaster, has 4 hp there and pays 8 coins. Its gravity is far weaker than yours, so its **jumps float** (about a second in the air): now and then on dry ground, over every water hole in its way (longer over the lake), and **up onto the platforms** ahead of it, level 2 included. It lands on any platform it comes down on, walks and fights from up there, and floats down when it walks off the end. When it is not jumping it **stops and blinks**, then **runs at you shooting**, a bolt each stride. It **also shoots in mid-jump** (blinking as it takes off), aiming down at where you were. Its bolts are fast: jump them, or shoot them down. Its 12 frames (4 walking, 4 jumping, 4 running and shooting) are local-only (`private/spaceman_1..12.png`, built by `tools/make_spaceman_art.py`); without them a drawn spaceman is used.

**The alien (boss of run 12 only**, `Enemy.SPECIAL_BOSSES`; run 30 has the beaver again) sits at the controls of a domed **flying machine**, has 24 hp and pays 90 coins. It alternates between two heights: it **hovers just above the ground** for about 4 seconds (the time to throw acorns at it), then **climbs** (yellow blink as the warning) out of reach from the ground and flies a **bombing run** toward the squirrel, flies back and comes down again. Its **bombs** fall ahead of the squirrel (any weapon shoots them down) and leave a **patch of fire** that scrolls along with the ground: jump over it. While it is high up, a jump from the clouds still reaches it. Its 6 frames (3 flying, 3 dropping bombs) are local-only (`private/alien_1..6.png`, built by `tools/make_alien_art.py`); without them a drawn machine is used. Meet it with `START_AT=12 make run`.

**Night mode (runs 7-9)**: everything is darker, the sky most (the shots and popups stay bright, the HUD text turns white), and a **torch** - a candle in a cage on a pole, with an animated 7-frame flame and a warm glow - is planted in the ground every 800-1200 px of scrolling (`Torch`, scenery behind everything, not an obstacle). Its pictures are local-only (`private/torch.png`, `private/flame_1..7.png`, built by `tools/make_torch_art.py`); without them a drawn torch with a flickering flame is used. Runs 10 to 24 are back to daylight (and runs 25-27 are night again, see below).

**Moon runs (13-15)** (`Game.MOON_FROM_RUN` / `MOON_TO_RUN`; no other run, later cycles included): the background is the **surface of the moon**. A starry sky with planets drifts slowly (15 % of the world speed) behind the cratered ground, cut level where the characters stand, which scrolls with the world; the HUD text turns white. The squirrel wears a **glass space helmet** there (`assets/space_squirrel.png`, built by `tools/make_space_squirrel_art.py`; only its looks change, not its size in the game; in the Diver Armor it is drawn as the diver, who has a helmet already). There are **no clouds, no trees and no flying animals** (no bird, pterodactyl, owl or bee) there, and the rainbow acorns and the 1UP heart float above the ground instead (a jump reaches them). **Gravity is lighter** (`Cfg.MOON_GRAVITY`, half the usual): every jump, the squirrel's and its opponents', goes about twice as high and lasts twice as long. The ground opponents are those of runs 4-6, except that the **space tank** (below) takes the crocodile's place (and is in all three runs), the **space skunk** (a skunk with its head in a glass space helmet, `assets/space_skunk_1..3.png`, built by `tools/make_space_skunk_art.py`) takes the skunk's place and the **spaceman** (see *Water runs*) the mole's (`Game.MOON_KIND_SWAP`): runs 13, 14 and 15 all have the space skunk, the spaceman and the space tank. Run 15 ends with the **rock golem** (below). Both layers loop and are local-only (`private/moon_sky.png`, `private/moon_surface.png`, built by `tools/make_moon_art.py`); without them a plainer moon is drawn. Try it with `START_AT=13 make run`.

**The space tank (moon runs)** drives toward you; some way ahead it **stops**, raises its spiked lid while blinking yellow (the warning), brings its cannon out and fires a **small fireball** level along the ground, then packs up and drives on. Jump the fireball and the tank behind it (one moon jump does both), or shoot the fireball down. It takes 7 hits in runs 13-15 and pays 10 coins. Its 13 frames (3 driving, 4 getting ready, 3 firing, 3 packing up) are local-only (`private/space_tank_1..13.png`, built by `tools/make_space_tank_art.py`); without them a drawn tank is used.

**The rock golem (boss of run 15 only**, `Enemy.SPECIAL_BOSSES`; run 33 has the boar again) has 30 hp and pays 90 coins. It walks in and, standing, first **throws a boulder** (hand to its chin with a yellow blink, arm raised, then the boulder floats down on you: jump it, or shoot it down), then **slams the ground**: it raises its fists, roars, leaps and lands, a **wave of moon rock** rolls along the floor (jump it, or shoot it down) and the screen shakes. Then it blinks red and **charges**; it is tall (jump early, the moon's gravity carries you over). Its 11 frames (3 walking, 4 of the slam, 4 of the throw) are local-only (`private/golem_1..11.png`, built by `tools/make_golem_art.py`); without them a giant croco takes its place, boulders and slams included. Meet it with `START_AT=15 make run`.

**The cyclops (boss of run 9, local art only)** has 36 hp (+6 per cycle) and pays 100 coins. It walks in, then **stomps an earthquake**: it plants its club (yellow blink as the warning), jumps and lands, a low **ground wave** rolls along the floor (jump it, or shoot it down) and **the screen shakes**; after a few earthquakes it raises its club (red blink) and **charges** across the screen like the other bosses. Its 20 frames are local-only (`private/cyclop_1..20.png`, built by `tools/make_cyclop_art.py`); without them a giant beaver takes its place, earthquakes included.

**The snake (night runs 8-9, local art only)** is a fast ground opponent with 2 hp (4-frame slither, 6 coins); its art is local-only (`private/snake_1..4.png`, built by `tools/make_snake_art.py`) and without it it never spawns.

**The phoenix (night runs 7-9, local art only)**: burning ashes (4-frame fire) roll in along the ground, harmless; once on screen a phoenix is **born from the fire** (5 frames), **flies** (8-frame flap) up to a hovering height on the right of the screen, where it bobs and **throws aimed fireballs** every 1.5-2.2 s (yellow blink as the warning; shoot them down, or jump), then flies off to the left after 8 seconds. It has 4 hp (+ the armor scaling), pays 15 coins, and only one is around at a time; none during the boss fight. Its art is local-only (`private/phoenix_1..17.png`, `private/fireball_1..3.png`, built by `tools/make_phoenix_art.py`): without it the phoenix simply never spawns.

There are no shielded opponents: every shot hurts whatever side it comes from.

- **Armor and enrage**: +1 hp every 3 runs, hit flash, small health bar; below half hp an enemy is faster and red-tinted (**enraged enemies only appear from run 4**).
- Projectiles kill on any contact; shoot them down with any weapon. Bosses spit fireballs while they stand.
- Nobody shoots before run 3.

## Sound

The music is an original **arcade fighting-game soundtrack** (FM slap bass, FM piano and brass, a gritty saw lead, **distorted guitar riffs**, gated-reverb drums, in tense minor keys, plus a synthwave chase and a taiko boss), synthesized by `tools/make_arcade_music.py`. The effects are synthesized by `tools/make_sounds.py`, except 17 (impacts, coins, bell, interface clicks) from Kenney's CC0 packs, see `CREDITS.md`. Both run with `make sounds`; the files live in `godot/assets/audio/` (about 2 MB once compressed in the game). `scripts/audio_hub.gd` plays them:

- **Music** follows the situation and crossfades: arcade rock with guitar riffs for runs 1-2 (144 BPM, light riff) and 3-5 (150 BPM, full-volume riff); a **synthwave night chase** from run 6 (150 BPM: octave-bouncing bass, 16th arpeggios, a pumping supersaw pad, an echoing lead, noise risers); a **taiko and Eastern boss track** (156 BPM: taiko ensemble, a buzzing shamisen riff in the hirajoshi scale, shakuhachi melody, gong); a funky "bonus stage" groove with chicken-scratch guitar for the shop; a KO fanfare for bosses, a round-win fanfare, and a **game-over gong with a lone shakuhachi**.
- **Matrix Fist**: while time slows the music drops in pitch and is muffled, then winds back up.
- **Effects**: every weapon has its own throw sound; hits, coins, boxes, enemy warnings (charge, dive, nut throws, shots), the shopkeeper's mumbling voice, menus and the fist's whoom, dash, thud and rewind.
- **Volumes**: *Music* and *Effects* in the pause and game-over menus (LEFT/RIGHT, or ENTER to cycle); saved with your profile.
- **Replacing a sound**: drop a `.wav` or `.ogg` with the same name into `assets/audio/sfx/` or `music/` (names are in `audio_hub.gd` and the `tools/make_sounds.py` tables). Missing files are skipped silently. Note: browsers only start audio after the first key press.

## Art

The bee, the owl, the raccoon, the shopkeeper, the boar, virus-monster and rock-golem bosses and the explosion animations are licensed and live only in the git-ignored `godot/private/` folder: **without them the bee, the owl and the raccoon do not spawn and the shop has no figure** (everything else works). The shop figure is whatever picture is named `shopkeeper.png`, looked for in `godot/assets/` first and then in `godot/private/`. See [`../CREDITS.md`](../CREDITS.md) for sources, licences, what is still undocumented, and how to add characters.

## Languages

English and French (`scripts/lang.gd`). The first launch follows the OS language; change it any time in the pause or game-over menu. To add a language, add it to `Lang.LANGUAGES` / `NATIVE_NAMES` and a translation table next to `FR`.

## Start at a later run

Set the `START_AT` environment variable to begin a new game at that run (a whole number, 1 or more), for example to meet a boss right away: `START_AT=18 make run` (run 18 is the virus monster). Unset (or not a valid number), the game starts at run 1 as usual. It applies to every new game, including a restart after game over.

## Start with more health

Set the `START_WITH_HEALTH_POINTS` environment variable to give every life of a new game that many health points (a whole number, 1 or more): `START_WITH_HEALTH_POINTS=5 make run`. The shop's *More health* levels still add to it. It combines with `START_AT` (`START_AT=12 START_WITH_HEALTH_POINTS=5 make run`). Falling into the water in runs 10-12 still costs a whole life, and the Diver Armor keeps its own 30 points. Unset (or not a valid number), a life has 1 health point.

## Start in the Diver Armor

Set `START_WITH_ARMOR=1` to begin a new game wearing the Diver Armor (for its first run, like one bought in the shop): `START_AT=10 START_WITH_ARMOR=1 make run`.

## Build (from the repo root, see `Makefile`)

```bash
make templates   # one-time: download Godot export templates (~1.3 GB)
make web         # -> godot/build/web/   (then: make serve)
make macos       # -> godot/build/macos/Squirrel.app (universal; make run-macos)
```

## Test (headless)

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot --import   # first time only
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot -s tests/smoke.gd
```

## Layout

- `scripts/game.gd` - main loop, spawner, collisions, game-over flow (mirrors the pygame loop order)
- `scripts/squirrel.gd` - player physics (solid boxes, one-way clouds)
- `scripts/enemy.gd` - every enemy is one data-driven class; add a type by adding an entry to `KINDS`
- `scripts/cfg.gd` - tuning constants
- `scripts/weapons.gd` (catalogue) / `shot.gd` (projectiles) / `loadout.gd` (coins, weapons: one game) / `profile.gd` (saved: best score, language) / `shop.gd` / `lang.gd` (translations)
- `scripts/enemy_shot.gd` (enemy projectiles) / `ghost.gd`, `punch_fx.gd`, `fist_icon.gd`, `coin_icon.gd` (effects, icons)
- `scripts/water_hole.gd`, `plank.gd`, `croc_bite.gd` - the water runs: water, platforms, the crocodile
- `scripts/{box,cloud,tree_prop,popup_acorn,rainbow_acorn,background,hud}.gd` - the rest
