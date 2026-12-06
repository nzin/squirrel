class_name Enemy
extends Entity
## One data-driven class for every opponent. Add a new enemy by adding an entry
## to KINDS (size, sprite frames, speed, hp, "ai", "shoot"...) - no new class.
##
## Shared behaviour:
##  - scrolls with the world, plus an optional extra `forward` speed
##  - hit by a shot: loses `damage` hp (pays `coins` when defeated); at 0 hp it
##    is `defeated` and plays the "hop then fall off screen" animation
##  - lethal to the squirrel only on a left-side hit (see Game._crossed)
## Movement ("ai" in KINDS):
##    wave    sine-wave flight (bird)
##    dive    cruises, blinks, then dives at where the squirrel stood (ptero)
##    charge  walks, blinks, then dashes (beaver)
##    hop     leaps in short jumps (croco); a "swims" one swims across the water of the water runs
##    burrow  mole: tunnels toward the squirrel and surfaces just ahead of it
##    spaceman  (water runs) walks, makes long low-gravity jumps (over the water and up onto the
##            platforms) and runs at you shooting its blaster; it can shoot in mid-jump
##    throw   raccoon: walks, stands up, throws a nut at you, eats, walks on
##    bite    carnivorous plant (water runs): rooted, blinks, lunges and snaps its jaws as you come by
##    narwhal dive levels (10b-12b): swims at its own depth, blinks while lining its tusk up with you,
##            then charges straight
##    mecha   sea bed walker (11b and 12b): walks, stops, blinks and fires a pulse up at where you are
##    phoenix night runs: burning ashes scroll in, the phoenix is born from the fire, flies, hovers
##            throwing fireballs, then leaves
## Kinds marked "private_only" (bee, owl, raccoon, phoenix, snake) use licensed local-only art: see is_available().
## (owl and bee use `wave` with their own "wave_amp" / "wave_freq": a slow wide
## swoop and a fast jittery zigzag)
## Extra hp from armor in later runs; `enraged` below
## half hp (faster, from run 4 only). Shooting ("shoot": gas / fire) only from `shoot_from`.
## All movement is multiplied by Cfg.time_scale so slow motion stays smooth.

const KINDS := {
    "skunk": {
        "hit": Rect2(0.04, 0.53, 0.84, 0.47), "coins": 3,
        "w": 80.0, "h": 80.0, "air": false, "hp": 1,
        "frames": ["skunk_1.png", "skunk_2.png", "skunk_3.png"],
        "interval": 1.5, "random_frames": true, "forward": 0.0, "fall_vx": -2.5,
        "shoot": "gas", "shoot_from": 3,
    },
    # The skunk of the moon runs, its head in a glass space helmet (made by tools/make_space_skunk_art.py
    # from the skunk's frames, hence a little wider and taller). Otherwise it is the skunk.
    "space_skunk": {
        "hit": Rect2(0.03, 0.51, 0.86, 0.45), "coins": 3,
        "w": 87.0, "h": 83.0, "air": false, "hp": 1,
        "frames": ["space_skunk_1.png", "space_skunk_2.png", "space_skunk_3.png"],
        "interval": 1.5, "random_frames": true, "forward": 0.0, "fall_vx": -2.5,
        "shoot": "gas", "shoot_from": 3,
    },
    "beaver": {
        "hit": Rect2(0.06, 0.14, 0.91, 0.84), "coins": 5,
        "w": 90.0, "h": 40.0, "air": false, "hp": 2,
        "frames": ["beaver1.png", "beaver2.png", "beaver3.png"],
        "interval": 0.25, "random_frames": false, "forward": -2.0, "fall_vx": -2.5,
        "ai": "charge",
    },
    "croco": {
        "hit": Rect2(0.07, 0.42, 0.86, 0.57), "coins": 6,
        "w": 80.0, "h": 80.0, "air": false, "hp": 2,
        "frames": ["croco1.png", "croco2.png", "croco3.png"],
        "interval": 0.75, "random_frames": true, "forward": -1.0, "fall_vx": -2.5,
        "ai": "hop", "swims": true,  # (see wade())
    },
    "mole": {
        "hit": Rect2(0.10, 0.34, 0.84, 0.66), "coins": 5,
        "w": 60.0, "h": 60.0, "air": false, "hp": 1,
        "frames": ["mole1.png", "mole2.png"],  # 0 = underground, 1 = surfaced
        "interval": 0.0, "random_frames": false, "forward": 0.0, "fall_vx": -2.5,
        "ai": "burrow",
    },
    # The spaceman (water and moon runs, in the mole's place; see _update_spaceman). Frames 1-4: walking, 5-8:
    # jumping, 9-12: running and shooting. Its art is licensed and local-only
    # (godot/private/spaceman_1..12.png); without it the spaceman is drawn.
    "spaceman": {
        "hit": Rect2(0.25, 0.04, 0.60, 0.95), "coins": 8,
        "w": 75.0, "h": 80.0, "air": false, "hp": 1,
        "frames": [], "anim_frames": 4,  # walking loops frames 1-4; jumping and running are driven by the states
        "interval": 0.15, "random_frames": false, "forward": -0.6, "fall_vx": -2.0,
        "ai": "spaceman",
        "private": {
            "frames": ["res://private/spaceman_1.png", "res://private/spaceman_2.png", "res://private/spaceman_3.png",
                "res://private/spaceman_4.png", "res://private/spaceman_5.png", "res://private/spaceman_6.png",
                "res://private/spaceman_7.png", "res://private/spaceman_8.png", "res://private/spaceman_9.png",
                "res://private/spaceman_10.png", "res://private/spaceman_11.png", "res://private/spaceman_12.png"],
        },
    },
    # The space tank (moon runs; see _update_tank): it drives in, stops, raises its spiked lid, fires a
    # small fireball level along the ground, packs up and drives on. Frames 1-3: driving, 4-7: getting
    # ready, 8-10: firing, 11-13: packing up. Its art is licensed and local-only
    # (godot/private/space_tank_1..13.png, boxes printed by tools/make_space_tank_art.py); without it
    # the tank is drawn. "hit_open": while its lid is up.
    "space_tank": {
        "hit": Rect2(0.19, 0.38, 0.70, 0.62), "hit_open": Rect2(0.19, 0.04, 0.66, 0.96), "coins": 10,
        "w": 132.0, "h": 92.0, "air": false, "hp": 3,
        "frames": [], "anim_frames": 3,  # driving loops frames 1-3; the rest is driven by the states
        "interval": 0.12, "random_frames": false, "forward": -0.8, "fall_vx": -2.0,
        "ai": "tank",
        "private": {
            "frames": ["res://private/space_tank_1.png", "res://private/space_tank_2.png", "res://private/space_tank_3.png",
                "res://private/space_tank_4.png", "res://private/space_tank_5.png", "res://private/space_tank_6.png", "res://private/space_tank_7.png",
                "res://private/space_tank_8.png", "res://private/space_tank_9.png", "res://private/space_tank_10.png",
                "res://private/space_tank_11.png", "res://private/space_tank_12.png", "res://private/space_tank_13.png"],
        },
    },
    # The narwhal of the dive levels (see _update_narwhal): our own drawing (tools/make_narwhal_art.py:
    # tail level, up, down). Clean frames of a bought pack can replace it: put them, all on one 2:1
    # canvas and facing left, in godot/private/narwhal_1..3.png. "air": it floats, nothing holds it up.
    "narwhal": {
        "hit": Rect2(0.03, 0.34, 0.80, 0.40), "coins": 8,
        "w": 160.0, "h": 80.0, "air": true, "hp": 1,
        "frames": ["narwhal_1.png", "narwhal_2.png", "narwhal_1.png", "narwhal_3.png"],
        "interval": 0.22, "random_frames": false, "forward": -0.8, "fall_vx": -2.0,
        "ai": "narwhal",
        "private": {
            "frames": ["res://private/narwhal_1.png", "res://private/narwhal_2.png", "res://private/narwhal_1.png",
                "res://private/narwhal_3.png"],
        },
    },
    # The piranha of 12b (see _update_piranha): licensed art (tools/make_piranha_art.py: mouth closed,
    # mouth wide open, on one canvas, facing left, in godot/private/piranha_1..2.png); without it the game
    # draws a plainer one itself. "jaws": where the open mouth bites, per frame, as fractions of the
    # picture; "bite": what that costs the diver in points.
    "piranha": {
        "hit": Rect2(0.2, 0.12, 0.78, 0.65), "coins": 10,
        "w": 119.0, "h": 112.0, "air": true, "hp": 1,
        "frames": [], "bite": 2,
        "jaws": [Rect2(), Rect2(0.0, 0.05, 0.5, 0.9)],
        "interval": 0.2, "random_frames": false, "forward": -1.2, "fall_vx": -2.0,
        "ai": "piranha",
        "private": {
            "frames": ["res://private/piranha_1.png", "res://private/piranha_2.png"],
        },
    },
    # The walker on the sea bed of 11b and 12b (see _update_mecha): our own drawing
    # (tools/make_sea_mecha_art.py). Frames 1-3: walking, 4-6: shooting. Clean frames of a bought pack
    # can replace it: put them, all on one 5:4 canvas, facing left, feet on the bottom edge, in
    # godot/private/sea_mecha_1..6.png.
    "sea_mecha": {
        "hit": Rect2(0.22, 0.20, 0.62, 0.80), "coins": 12,
        "w": 150.0, "h": 120.0, "air": false, "hp": 2,
        "frames": ["sea_mecha_1.png", "sea_mecha_2.png", "sea_mecha_3.png", "sea_mecha_4.png", "sea_mecha_5.png", "sea_mecha_6.png"],
        "anim_frames": 3,  # walking loops frames 1-3; the rest is driven by the states
        "interval": 0.18, "random_frames": false, "forward": -0.6, "fall_vx": -2.0,
        "ai": "mecha",
        "private": {
            "frames": ["res://private/sea_mecha_1.png", "res://private/sea_mecha_2.png", "res://private/sea_mecha_3.png",
                "res://private/sea_mecha_4.png", "res://private/sea_mecha_5.png", "res://private/sea_mecha_6.png"],
        },
    },
    "bird": {
        "hit": Rect2(0.07, 0.25, 0.73, 0.53), "coins": 3,
        "w": 60.0, "h": 60.0, "air": true, "hp": 1,
        "frames": ["bird_1.png", "bird_2.png"],
        "interval": 0.5, "random_frames": false, "forward": -0.5, "fall_vx": -2.5,
        "ai": "wave",  # (a bird never shoots or drops anything)
    },
    "ptero": {
        "hit": Rect2(0.19, 0.18, 0.55, 0.54), "coins": 8,
        "w": 90.0, "h": 60.0, "air": true, "hp": 2,
        "frames": ["ptero1.png", "ptero2.png"],
        "interval": 1.0, "random_frames": false, "forward": -1.0, "fall_vx": -3.0,
        "ai": "dive", "shoot": "fire", "shoot_from": 5,
    },
    # The carnivorous plant (water runs only, on the floor or on a platform) is rooted. Only its head
    # bites ("jaws": where it is in each frame, as fractions of the sprite box); the whole plant can be
    # shot. Frames: head raised, stretched out shut, jaws wide open, half shut, wide open again. Its art
    # is licensed and local-only (godot/private/plant_1..5.png); without it the plant is drawn.
    "plant": {
        "hit": Rect2(0.07, 0.35, 0.88, 0.65), "coins": 6,
        "w": 74.0, "h": 56.0, "air": false, "hp": 1,
        "frames": [],
        "interval": 0.0, "random_frames": false, "forward": 0.0, "fall_vx": -1.5,
        "ai": "bite",
        "jaws": [Rect2(0.20, 0.03, 0.32, 0.45), Rect2(0.05, 0.41, 0.32, 0.45), Rect2(0.07, 0.21, 0.34, 0.67),
            Rect2(0.06, 0.37, 0.29, 0.53), Rect2(0.09, 0.23, 0.30, 0.62)],
        "private": {
            "frames": ["res://private/plant_1.png", "res://private/plant_2.png", "res://private/plant_3.png",
                "res://private/plant_4.png", "res://private/plant_5.png"],
        },
    },
    # The raccoon (licensed art, local-only - see CREDITS.md) walks in, then stands up and
    # throws nuts at the squirrel. Without its art files it simply does not spawn.
    "raccoon": {
        "hit": Rect2(0.03, 0.49, 0.91, 0.46), "hit_stand": Rect2(0.16, 0.28, 0.71, 0.64), "coins": 9,
        "w": 100.0, "h": 75.0, "air": false, "hp": 2,
        "frames": [], "private_only": true,
        "interval": 0.13, "random_frames": false, "forward": -1.0, "fall_vx": -2.5,
        "ai": "throw",
        "private": {
            "frames": ["res://private/raccoon_1.png", "res://private/raccoon_2.png", "res://private/raccoon_3.png",
                "res://private/raccoon_4.png", "res://private/raccoon_5.png", "res://private/raccoon_6.png",
                "res://private/raccoon_7.png", "res://private/raccoon_8.png", "res://private/raccoon_9.png"],
            "anim_frames": 4,  # frames 1-4 are the walk cycle; 5 holds the pot, 6 raises it, 8 sits up, 9 eats
        },
    },
    # The snake (licensed art, local-only; night runs 8-9 only): slithers along the ground, fast.
    # Only its head and neck (the left 40% of the picture) are solid: the long body is low and harmless.
    # Without its art files it simply does not spawn.
    "snake": {
        "hit": Rect2(0.0, 0.0, 0.4, 1.0), "coins": 6,
        "w": 120.0, "h": 53.0, "air": false, "hp": 2,
        "frames": [], "private_only": true,
        "interval": 0.14, "random_frames": false, "forward": -1.2, "fall_vx": -2.5,
        "private": {
            "frames": ["res://private/snake_1.png", "res://private/snake_2.png", "res://private/snake_3.png", "res://private/snake_4.png"],
        },
    },
    # The phoenix (licensed art, local-only; night runs 7-9 only, one at a time): burning ashes
    # scroll in along the ground, a phoenix is born from the fire, flies up and hovers throwing
    # fireballs, then flies off. Frames 1-4: the ashes, 5-9: the birth, 10-17: the flight.
    # Without its art files it simply does not spawn.
    "phoenix": {
        "hit": Rect2(0.28, 0.12, 0.45, 0.51), "coins": 15,
        "w": 120.0, "h": 178.0, "air": false, "hp": 4,
        "frames": [], "private_only": true,
        "interval": 0.14, "random_frames": false, "forward": 0.0, "fall_vx": -2.5,
        "ai": "phoenix", "shoot": "fireball", "shoot_from": 7, "shoot_gap": Vector2(1.5, 2.2),
        "private": {
            "frames": ["res://private/phoenix_1.png", "res://private/phoenix_2.png", "res://private/phoenix_3.png",
                "res://private/phoenix_4.png", "res://private/phoenix_5.png", "res://private/phoenix_6.png",
                "res://private/phoenix_7.png", "res://private/phoenix_8.png", "res://private/phoenix_9.png",
                "res://private/phoenix_10.png", "res://private/phoenix_11.png", "res://private/phoenix_12.png",
                "res://private/phoenix_13.png", "res://private/phoenix_14.png", "res://private/phoenix_15.png",
                "res://private/phoenix_16.png", "res://private/phoenix_17.png"],
            "anim_frames": 4,  # the ashes loop frames 1-4; the other frames are driven by the states
        },
    },
    # The owl (licensed art, local-only) swoops in slow wide waves, blinking now and then; it
    # does not spawn without its art files.
    "owl": {
        "hit": Rect2(0.08, 0.08, 0.84, 0.86), "coins": 8,
        "w": 52.0, "h": 80.0, "air": true, "hp": 2,
        "frames": [], "private_only": true,
        "interval": 0.28, "random_frames": false, "forward": -1.0, "fall_vx": -2.5,
        "ai": "wave", "wave_amp": 105.0, "wave_freq": 1.5,
        "private": {
            # eyes open, open, open, blink, open, open, sleepy: a blinking, drowsy owl
            "frames": ["res://private/owl_1.png", "res://private/owl_1.png", "res://private/owl_1.png", "res://private/owl_2.png",
                "res://private/owl_1.png", "res://private/owl_1.png", "res://private/owl_3.png"],
        },
    },
    # The bee swarm (licensed art, local-only) does not spawn without its art files.
    "bee": {
        "hit": Rect2(0.15, 0.18, 0.74, 0.72), "coins": 2,
        "w": 62.0, "h": 38.0, "air": true, "hp": 1,
        "frames": [], "private_only": true,
        "interval": 0.07, "random_frames": false, "forward": -1.6, "fall_vx": -2.5,
        "ai": "wave", "wave_amp": 50.0, "wave_freq": 7.0,
        "private": {
            "frames": ["res://private/bee_1.png", "res://private/bee_2.png", "res://private/bee_3.png", "res://private/bee_4.png"],
        },
    },
    # Bosses: big versions of ordinary sprites. They walk in, stand and spit
    # fire, then blink red and charge across the screen - jump over (or onto) them.
    "boss_beaver": {
        "hit": Rect2(0.06, 0.14, 0.91, 0.84), "coins": 40, "boss": true,
        "w": 230.0, "h": 102.0, "air": false, "hp": 15,
        "frames": ["beaver1.png", "beaver2.png", "beaver3.png"],
        "interval": 0.2, "random_frames": false, "forward": 0.0, "fall_vx": -1.0,
    },
    # The second boss is a cleaver-wielding boar - but its art is licensed and kept
    # out of the public repo (godot/private/, see CREDITS.md). Without those files
    # it falls back to a giant croco (the defaults below); with them the "private"
    # entry overrides frames, size and hitbox.
    "boss_boar": {
        "hit": Rect2(0.07, 0.42, 0.86, 0.57), "coins": 60, "boss": true,
        "w": 230.0, "h": 136.0, "air": false, "hp": 21,
        "frames": ["croco1.png", "croco2.png", "croco3.png"],
        "interval": 0.5, "random_frames": false, "forward": 0.0, "fall_vx": -1.0,
        "private": {
            "frames": ["res://private/boar_1.png", "res://private/boar_2.png", "res://private/boar_3.png"],
            "w": 125.0, "h": 140.0, "hit": Rect2(0.06, 0.12, 0.75, 0.83),  # 116 px tall: still jumpable
            "interval": 0.28,
        },
    },
    # The third boss is a pink monster that lobs viruses (a tail swing throws them). Its art is
    # licensed and local-only too (godot/private/virus_1..9.png, see CREDITS.md); without it a giant
    # skunk takes its place, still lobbing viruses (it just has no throwing poses).
    # The cyclops boss (end of night run 9) is club-swinging: it walks in, brings an
    # earthquake down (a ground wave to jump, with the screen shaking), then raises its club and
    # charges. Its art is licensed and local-only (godot/private/cyclop_1..20.png, see CREDITS.md);
    # without it a giant beaver takes its place (earthquakes and all, just without the poses).
    "boss_cyclop": {
        "hit": Rect2(0.04, 0.53, 0.84, 0.47), "coins": 100, "boss": true, "quakes": true,
        "w": 230.0, "h": 102.0, "air": false, "hp": 36,
        "frames": ["beaver1.png", "beaver2.png", "beaver3.png"],
        "interval": 0.2, "random_frames": false, "forward": 0.0, "fall_vx": -1.0,
        "private": {
            # frames 1-4: walk; 5-14: the club attack (5-9 wind-up, 10-11 lunge, 12-14 recovery);
            # 15-20: the earthquake (club planted, jump, stomp, land and roar)
            "frames": ["res://private/cyclop_1.png", "res://private/cyclop_2.png", "res://private/cyclop_3.png",
                "res://private/cyclop_4.png", "res://private/cyclop_5.png", "res://private/cyclop_6.png",
                "res://private/cyclop_7.png", "res://private/cyclop_8.png", "res://private/cyclop_9.png",
                "res://private/cyclop_10.png", "res://private/cyclop_11.png", "res://private/cyclop_12.png",
                "res://private/cyclop_13.png", "res://private/cyclop_14.png", "res://private/cyclop_15.png",
                "res://private/cyclop_16.png", "res://private/cyclop_17.png", "res://private/cyclop_18.png",
                "res://private/cyclop_19.png", "res://private/cyclop_20.png"],
            "anim_frames": 4, "interval": 0.16,
            # the art's canvas is 675x537; 200 px tall keeps the body about 120 px tall (jumpable)
            "w": 251.0, "h": 200.0, "hit": Rect2(0.26, 0.35, 0.51, 0.60),
        },
    },
    # The boss of run 12: a big-headed alien in a domed flying machine (see _update_flyer_boss). It
    # hovers just above the ground, where acorns reach it, then climbs and flies a bombing run high
    # up. Licensed, local-only art (godot/private/alien_1..6.png: 3 flying, 3 dropping bombs, see
    # CREDITS.md); without it a drawn machine is used.
    "boss_alien": {
        "hit": Rect2(0.07, 0.02, 0.86, 0.90), "coins": 90, "boss": true, "flies": true,
        "w": 106.0, "h": 150.0, "air": true, "hp": 24,
        "frames": [], "interval": 0.12, "random_frames": false, "forward": 0.0, "fall_vx": -1.0,
        "private": {
            "frames": ["res://private/alien_1.png", "res://private/alien_2.png", "res://private/alien_3.png",
                "res://private/alien_4.png", "res://private/alien_5.png", "res://private/alien_6.png"],
        },
    },
    # The boss of run 15, on the moon: a rock golem that slams the ground (a leap, then a wave to jump)
    # and throws boulders. Licensed, local-only art (godot/private/golem_1..11.png: 3 walking, 4 of the
    # slam, 4 of the throw, see CREDITS.md); without it a giant croco takes its place.
    "boss_golem": {
        "hit": Rect2(0.07, 0.42, 0.86, 0.57), "coins": 90, "boss": true, "golem": true,
        "w": 230.0, "h": 136.0, "air": false, "hp": 30,
        "frames": ["croco1.png", "croco2.png", "croco3.png"],
        "interval": 0.5, "random_frames": false, "forward": 0.0, "fall_vx": -1.0,
        "private": {
            "frames": ["res://private/golem_1.png", "res://private/golem_2.png", "res://private/golem_3.png",
                "res://private/golem_4.png", "res://private/golem_5.png", "res://private/golem_6.png", "res://private/golem_7.png",
                "res://private/golem_8.png", "res://private/golem_9.png", "res://private/golem_10.png", "res://private/golem_11.png"],
            "anim_frames": 3, "interval": 0.2,
            "w": 248.0, "h": 210.0, "hit": Rect2(0.30, 0.22, 0.56, 0.76),
        },
    },
    # The octopus, the boss of the dive level 12b (see _update_octopus). Frames 1-3: attacking, 4-6:
    # swimming (tentacles drawn together, opening, spread), looking left. Its art is licensed and local-only
    # (godot/private/octopus_1..6.png, boxes printed by tools/make_octopus_art.py); without it it is
    # drawn. "hit_attack": while its arms are thrown forward.
    "boss_octopus": {
        "hit": Rect2(0.34, 0.07, 0.48, 0.54), "hit_attack": Rect2(0.13, 0.07, 0.68, 0.54), "coins": 90, "boss": true, "octopus": true,
        "w": 260.0, "h": 268.0, "air": true, "hp": 24,
        "frames": [], "interval": 0.14, "random_frames": false, "forward": 0.0, "fall_vx": -1.0,
        "private": {
            "frames": ["res://private/octopus_1.png", "res://private/octopus_2.png", "res://private/octopus_3.png",
                "res://private/octopus_4.png", "res://private/octopus_5.png", "res://private/octopus_6.png"],
        },
    },
    "boss_virus": {
        "hit": Rect2(0.04, 0.53, 0.84, 0.47), "coins": 80, "boss": true, "lobs_virus": true,
        "w": 210.0, "h": 166.0, "air": false, "hp": 27,
        "frames": ["skunk_1.png", "skunk_2.png", "skunk_3.png"],
        "interval": 0.6, "random_frames": false, "forward": 0.0, "fall_vx": -1.0,
        "private": {
            # frames 1-4: walk cycle; 5-9: the throw (raises the tail, tail holds the virus, lets go, follow-through)
            "frames": ["res://private/virus_1.png", "res://private/virus_2.png", "res://private/virus_3.png",
                "res://private/virus_4.png", "res://private/virus_5.png", "res://private/virus_6.png",
                "res://private/virus_7.png", "res://private/virus_8.png", "res://private/virus_9.png"],
            "anim_frames": 4, "interval": 0.18,
            # the art's canvas is 365x265 (body on the right, room for the long tail on the left):
            # 190 px tall puts the body at about 120 px - still jumpable
            "w": 262.0, "h": 190.0, "hit": Rect2(0.46, 0.34, 0.52, 0.64),
        },
    },
}

## The space tank: how far ahead of the squirrel (px between their fronts) it may stop to shoot, and
## its three sequences (art frame indexes, 0-based, and seconds per pose). The fireball leaves as the
## second firing pose (the blast) starts.
const TANK_MIN_GAP := 420.0
const TANK_MAX_GAP := 620.0
const TANK_READY := [3, 4, 5, 6]
const TANK_FIRE := [7, 8, 9]
const TANK_PACK := [10, 11, 12]
const TANK_READY_POSE := 0.18
const TANK_FIRE_POSE := 0.2
const TANK_PACK_POSE := 0.18
## The cannon's mouth as it fires, as fractions of its picture (printed by tools/make_space_tank_art.py).
const TANK_MUZZLE := Vector2(0.221, 0.502)

## The narwhal: it starts to aim when the diver is this far ahead of its tusk (px), blinks for
## NARWHAL_AIM_TIME while it moves to the diver's depth, then charges level.
const NARWHAL_AIM_FROM := 490.0
const NARWHAL_AIM_TO := 260.0
const NARWHAL_AIM_TIME := 0.6
const NARWHAL_AIM_SPEED := 3.0   # px per tick up or down while it aims
const NARWHAL_CHARGE := 3.5      # px per tick on top of the world's speed
const NARWHAL_BOB := 8.0
const NARWHAL_LOWEST := 441.0    # the lowest y: its body just over the sand

## The piranha: it chases the diver's depth (PIRANHA_CHASE px per tick) and, with the diver within
## PIRANHA_BITE_RANGE px ahead of its snout, throws its mouth open and lunges for PIRANHA_OPEN seconds;
## the mouth that closes on the diver (or just closes) rests PIRANHA_REST seconds before the next try.
const PIRANHA_CHASE := 1.6
const PIRANHA_BITE_RANGE := 190.0
const PIRANHA_OPEN := 0.55
const PIRANHA_REST := 0.7
const PIRANHA_LUNGE := 2.5       # px per tick on top of its swimming, while the mouth is open
const PIRANHA_LOWEST := 410.0    # the lowest y: its belly just over the sand

## The sea bed walker: it stops to shoot while the diver is at least MECHA_MIN_GAP ahead of it (px),
## blinks for MECHA_AIM_TIME, then goes through its shooting frames (MECHA_POSE seconds each); the pulse
## leaves as the first one appears, from the gun's mouth (fractions of its picture, printed by
## tools/make_sea_mecha_art.py).
const MECHA_MIN_GAP := 170.0
const MECHA_AIM_TIME := 0.5
const MECHA_SHOOT := [3, 4, 5]
const MECHA_POSE := 0.2
const MECHA_MUZZLE := Vector2(0.093, 0.633)

## The octopus (boss of 12b): its two loops of art frames, how it swims (px per tick), how long it
## hovers between attacks and blinks before one (seconds), when in an ink attack each blob leaves, and
## the point they leave from (fractions of its picture, printed by tools/make_octopus_art.py).
const OCTOPUS_SWIM := [3, 4, 5, 4]
const OCTOPUS_ATTACK := [0, 1, 2, 1]
const OCTOPUS_ENTER_SPEED := 3.0
const OCTOPUS_FOLLOW := 1.3        # up or down after the diver while it hovers...
const OCTOPUS_LOCK := 2.5          # ...and to the depth it will attack at, while it blinks
const OCTOPUS_LUNGE := 8.0
const OCTOPUS_LUNGE_END := -24.0   # the x at which a lunge turns back (its arms at the left edge)
const OCTOPUS_RETURN := 5.0
const OCTOPUS_HOVER_TIME := 2.2
const OCTOPUS_WARN_TIME := 0.8
const OCTOPUS_INK_AT := [0.25, 0.65, 1.05]
const OCTOPUS_INK_TIME := 1.5
const OCTOPUS_INK := Vector2(0.374, 0.393)
const OCTOPUS_DEPTHS := Vector2(90.0, 385.0)  # the highest and lowest y it swims at

const DEFEAT_HOP_HEIGHT := 20.0

# One boss every 3rd run, cycling through BOSSES (runs 3, 6, 9, 12, 15, 18, then over again, tougher),
# except where SPECIAL_BOSSES puts another one: the first time round the water and the moon runs end
# with the alien and the rock golem, the second time the beaver and the boar stand in.
const BOSSES: Array[String] = ["boss_beaver", "boss_boar", "boss_cyclop", "boss_beaver", "boss_boar", "boss_virus"]
## Bosses that take the place of the cycle's one at a given tier (0-based): the alien ends run 12, the
## rock golem run 15.
const SPECIAL_BOSSES := {3: "boss_alien", 4: "boss_golem"}
const BOSS_STOP_MARGIN := 40.0
const BOSS_IDLE_TIME := 2.0
const BOSS_WARN_TIME := 0.8
## The virus boss's throw (seconds into it when each throwing frame, 5-9 of its art, ends). The tail
## holds the virus during frame 7 and lets go at its end: that is when the virus leaves.
const VIRUS_THROW_ENDS := [0.3, 0.55, 0.8, 1.0, 1.3]
const VIRUS_FIRST_FRAME := 4
## The cyclops (art frame indexes, 0-based): club wind-up, lunge, recovery; earthquake poses.
const CYCLOP_WIND := [4, 5, 6, 7, 8]
const CYCLOP_LUNGE := [9, 10]
const CYCLOP_RECOVER := [11, 12, 13]
## Seconds into an earthquake when each of its 6 poses ends; it lands (the wave leaves) at the end of pose 4.
const CYCLOP_QUAKE_ENDS := [0.45, 0.75, 1.0, 1.25, 1.55, 2.0]
const CYCLOP_QUAKE_FIRST := 14
const CYCLOP_QUAKE_LAND := 1.25
const CYCLOP_QUAKE_GAP := 1.8       # seconds between two earthquakes while it stands (x0.7 enraged)
## The rock golem's two attacks (art frame indexes, 0-based, and the seconds into the attack when each
## of its 4 poses ends). Throw: hand to the chin, arm raised with the boulder, letting go (it leaves as
## this pose starts), follow-through. Slam: fists up, roar, the leap, the landing (the wave leaves).
const GOLEM_THROW_FIRST := 7
const GOLEM_THROW_ENDS := [0.45, 0.85, 1.1, 1.55]
const GOLEM_THROW_RELEASE := 0.85
const GOLEM_SLAM_FIRST := 3
const GOLEM_SLAM_ENDS := [0.45, 0.8, 1.7, 2.3]
const GOLEM_LEAP_FROM := 0.8
const GOLEM_LEAP_TO := 1.7
const GOLEM_LEAP_HEIGHT := 120.0
const GOLEM_GAP := 0.7          # seconds between two attacks while it stands (x0.7 enraged)
const GOLEM_ATTACKS := 2        # a throw, then a slam, before it charges
## Where the golem holds the boulder (raised fist) and lets it go, as fractions of its picture
## (printed by tools/make_golem_art.py).
const GOLEM_HOLD := Vector2(0.744, 0.073)
const GOLEM_RELEASE := Vector2(0.120, 0.688)
const VIRUS_RELEASE_AT := 0.8
const VIRUS_THROW_GAP := 1.7    # seconds between two throws while it stands (x0.7 when enraged)
const BOSS_CHARGE_SPEED := 7.0
## The alien's flight. y values are the top of its picture: low, its body ends 8 px above the ground
## (a thrown acorn reaches it); high, it is out of reach from the ground, even with a jump.
const ALIEN_LOW_Y := 354.0
const ALIEN_HIGH_Y := 75.0
const ALIEN_LOW_TIME := 4.0       # seconds it hovers low (x0.75 enraged)
const ALIEN_CLIMB_TIME := 0.9     # climbing (blinking yellow: bombs are coming), and coming down
const ALIEN_BOMB_SPEED := 2.0     # px per tick across the screen while bombing
const ALIEN_BOMB_EVERY := 165.0   # px flown between two bombs: their flames can be jumped one by one
const ALIEN_BOMB_END := 300.0     # its middle goes no further left: every bomb lands ahead of the squirrel
const ALIEN_RETURN_SPEED := 4.5
const ALIEN_FRAME_TIME := 0.12    # frames 1-3 flying, 4-6 dropping bombs

const ENRAGE_FROM_RUN := 4   # no angry enemies in the first runs
const TELEGRAPH := 0.45        # warning blink before a shot / charge / dive
const CHARGE_TRIGGER := 330.0  # beaver charges when this close
const CHARGE_SPEED := 6.0
const DIVE_TRIGGER := 360.0
const DIVE_SPEED := 7.5
const HOP_SPEED := -11.5
const HOP_FORWARD := -3.0
const THROW_MIN_GAP := 170.0   # the raccoon throws when the squirrel is between these distances away
const THROW_MAX_GAP := 430.0
const THROW_STAND := 0.4       # sits up (blinks yellow), then raises the nut...
const THROW_WIND := 0.25
const THROW_RELEASE := 0.3     # ...and throws it
const THROW_REST := 0.7        # eats while the next nut is prepared
const PHOENIX_BIRTH_FIRST := 4      # frame index where the birth starts (5 frames), then the flight (8)
const PHOENIX_BIRTH_FRAMES := 5
const PHOENIX_FLY_FIRST := 9
const PHOENIX_FLY_FRAMES := 8
const PHOENIX_BIRTH_TIME := 0.07    # seconds per birth frame (5 frames: about 0.35 s)
const PHOENIX_BIRTH_HOLD := 0.1     # ...then this long on the last frame before it flies
const PHOENIX_FLAP_TIME := 0.09     # seconds per flight frame
const PHOENIX_HATCH_X := 80.0       # it is born once this far inside the right edge
const PHOENIX_HOVER_Y := 216.0      # top of the sprite while hovering: its body is then at about y=300 (reachable from a jump or a cloud)
const PHOENIX_SWAY := 70.0          # how far it bobs up and down
const PHOENIX_STAY := 8.0           # seconds it hovers (throwing fireballs) before flying off
const PLANT_TRIGGER := 160.0     # the plant gets ready when the squirrel is this close to its head...
const PLANT_REACH_Y := 150.0     # ...and not more than this far above or below its root
const PLANT_WARN := 0.3          # blinks, then bites
## The bite: which frame shows until each moment (seconds into it): lunge, wide open, wide, half, snap.
const PLANT_BITE_FRAMES := [1, 4, 2, 3, 1]
const PLANT_BITE_ENDS := [0.08, 0.3, 0.45, 0.55, 0.7]
const PLANT_REST := 1.0          # stays down, harmless, before raising its head again
const PLANT_JAWS_FORGIVE := 3.0  # px trimmed off every side of the head's box
const FRAME_HOLD := 4
const FRAME_RAISE := 5
const FRAME_SIT := 7
const FRAME_EAT := 8
## The spaceman. Its gravity is far weaker than the squirrel's (Cfg.GRAVITY), so its jumps float.
const SPACE_GRAVITY := 0.22          # px per tick per tick
const SPACE_AIR_TICKS := 65.0        # an ordinary jump lasts this long (about 1.1 s, 116 px high)...
const SPACE_AIR_TICKS_MAX := 85.0    # ...a leap over wide water up to this long (about 200 px high)
const SPACE_HOP_RISE := 195.0        # the highest platform it can get up onto, above its feet (level 2 from the ground)
const SPACE_HOP_OVER := 22.0         # a hop onto a platform peaks this far above it
const SPACE_HOP_IN := 30.0           # ...and aims to come down this far inside it
const SPACE_LEAP_SPEED := 4.5        # px per tick over the ground that a leap aims for before it lasts longer
const SPACE_FIRE_AT := 0.35          # share of a jump after which it shoots
const SPACE_WARN := 0.3              # stops and blinks before running at you
const SPACE_RUN_SPEED := -1.2        # px per tick over the ground while running (its walk: "forward")
const SPACE_RUN_FRAME := 0.12        # seconds per running frame
const SPACE_BURSTS := 2              # running cycles per attack: one bolt in each
const SPACE_MIN_GAP := 150.0         # it only starts an attack or a jump of its own this far ahead of you
const SPACE_SHOT_GAP := 60.0         # ...and holds its fire closer than this
const SPACE_JUMP_FIRST := 4          # frame indexes: the 4 jumping frames, then the 4 running ones
const SPACE_RUN_FIRST := 8
const SPACE_RUN_FIRE := 9            # the running frame with the blaster levelled
## The blaster's muzzle in the frames a bolt can leave from (fractions of the sprite box).
const SPACE_MUZZLES := {5: Vector2(0.11, 0.28), 6: Vector2(0.07, 0.28), 9: Vector2(0.07, 0.44)}
const BURROW_SPEED := -2.5
const SWIM_FORWARD := -1.4     # px per tick through the water: the crocodile is quicker there than ashore
const SWIM_SINK := 28.0        # how much lower than it walks it floats...
const SWIM_BOB := 2.0          # ...bobbing this much up and down
const SWIM_WATERLINE := Cfg.SOIL_Y + WaterHole.SURFACE  # nothing of a swimmer shows below this
const SURFACE_DISTANCE := 170.0
const WAVE_AMP := 35.0
const WAVE_FREQ := 2.4

const BLINK_RED := Color(1.0, 0.45, 0.35)
const BLINK_YELLOW := Color(1.0, 0.95, 0.4)
const ENRAGED := Color(1.0, 0.72, 0.72)

var kind := ""
var cfg: Dictionary
var hp := 1
var max_hp := 1
var is_boss := false
var boss_state := "enter"  # enter -> idle -> warn -> charge -> (off screen) enter
var boss_timer := 0.0
var _octopus_attacks := 0  # attacks begun: ink and lunges take turns
var _inked := 0            # blobs spat in this ink attack
var defeated := false
var air := false
var prev_x := 0.0

var frame_idx := 0
var anim_timer := 0.0

var bit := false          # plant, piranha: its jaws are on the squirrel and have already hurt it
var underground := false  # mole only
var mole_timer := 0.0
var mole_interval := 0.0

var ridden := false       # bird only: the squirrel is standing on it, so it flies at the speed of the scrolling (stays put on screen)
var fall_started := false
var fall_vy := 0.0

# --- smarter behaviour ---
var speed_mult := 1.0
var enraged := false
var can_enrage := false    # set by scale_for_run (run 4+)
var flash := 0.0           # white flash after a hit (s)
var life := 0.0            # scaled seconds alive (drives the sine wave)
var base_y := 0.0
var ai := ""
var ai_state := "cruise"   # charge/dive: cruise -> telegraph -> go ; hop: walk/air
var ai_timer := 0.0
var vx := 0.0              # dive / hop velocity (px per tick)
var vy := 0.0
var can_shoot := false
var shoot_kind := ""
var shoot_cd := 0.0
var shoot_telegraph := 0.0
var shoot_aim := Vector2.ZERO  # where the squirrel was when the throw started (what an aimed shot flies at)
var pending_shot := ""     # kind of projectile Game should create this tick
var virus_t := -1.0        # the virus boss's throw in progress: seconds into it (-1 = not throwing)
var quake_t := -1.0        # the cyclops's earthquake in progress: seconds into it (-1 = none)
var golem_t := -1.0        # the rock golem's attack in progress: seconds into it (-1 = none)
var golem_slam := false    # ...whether it is a slam (else a throw)
var _golem_attacks := 0    # how many it made since it stopped
var _golem_done := false   # the attack in progress has sent its boulder or wave
var _bomb_flown := 0.0     # the alien: px flown since its last bomb
var _jump_next := false    # the spaceman alternates: a jump, an attack...
var _leap_ticks := SPACE_AIR_TICKS  # its jump in progress: how long it lasts...
var _leap_speed := 0.0     # ...and how fast it goes over the ground
var _bolt_armed := false   # it still has its mid-jump shot
var _run_frame := -1       # the last running frame shown
var perch: Plank = null    # the spaceman: the platform it stands on (null: the ground, or in the air)
var _feet_before := 0.0    # ...and where its feet were a tick ago (to land on what they came down through)
var swim_depth := 0.0      # a swimmer: 0 ashore ... 1 afloat, clear of the banks
var _quake_landed := false
var _virus_released := false
var pending_sound := ""    # sound cue for Game to play ("warn", "stomp", "dive"...)
var _blink := Color.WHITE  # WHITE = not blinking


static func create(enemy_kind: String, px: float, py: float) -> Enemy:
    var e := Enemy.new()
    e.setup(enemy_kind, px, py)
    return e


## True when every frame of the optional local-only art of `kind_cfg` is present.
## Can this kind be spawned? Kinds that only exist as licensed local-only art
## (bee, raccoon) need their frames in godot/private/; everything else always can.
static func is_available(enemy_kind: String) -> bool:
    var c: Dictionary = KINDS[enemy_kind]
    return not c.get("private_only", false) or Enemy.private_art_available(c)


static func private_art_available(kind_cfg: Dictionary) -> bool:
    for f: String in kind_cfg["private"]["frames"]:
        if not ResourceLoader.exists(f):
            return false
    return true


## The boss for the n-th boss run (0-based). Later cycles have more hp.
static func create_boss(tier: int, px: float, py: float) -> Enemy:
    var special: bool = SPECIAL_BOSSES.has(tier)
    var e := Enemy.create(SPECIAL_BOSSES[tier] if special else BOSSES[tier % BOSSES.size()], px, py)
    if not special:
        e.hp += 6 * (tier / BOSSES.size())
        e.max_hp = e.hp
    return e


## A boss that flies (the alien) instead of walking on the ground.
func flies() -> bool:
    return cfg.get("flies", false)


func setup(enemy_kind: String, px: float, py: float) -> void:
    kind = enemy_kind
    cfg = KINDS[kind]
    if cfg.has("private") and Enemy.private_art_available(cfg):
        cfg = cfg.merged(cfg["private"], true)  # the local-only art replaces the stand-in (or is the only art)
    w = cfg["w"]
    h = cfg["h"]
    hp = cfg["hp"]
    max_hp = hp
    is_boss = cfg.get("boss", false)
    hitbox = cfg["hit"]
    air = cfg["air"]
    ai = cfg.get("ai", "")
    shoot_kind = cfg.get("shoot", "")
    shoot_cd = randf_range(1.0, 2.5)
    place(px, py)
    base_y = py
    prev_x = x
    if kind == "mole":
        underground = true
        mole_interval = randf_range(3.0, 5.0)
    if ai == "hop":
        ai_timer = randf_range(0.6, 1.4)
    if ai == "throw":
        ai_timer = randf_range(0.5, 1.2)  # a short walk before the first throw
    if ai == "tank":
        ai_state = "drive"
        ai_timer = randf_range(0.0, 0.25)  # (it stops soon after it shows up)
    if ai == "narwhal":
        ai_state = "swim"
    if ai == "piranha":
        ai_state = "swim"
        ai_timer = randf_range(0.2, 0.5)
    if ai == "mecha":
        ai_state = "walk"
        ai_timer = randf_range(0.0, 0.3)  # (it shoots soon after it shows up)
    if ai == "phoenix":
        ai_state = "ashes"
    if ai == "bite":
        ai_state = "wait"
    if ai == "spaceman":
        ai_state = "walk"
        ai_timer = randf_range(0.0, 0.25)  # (it is not on screen for long: it acts soon)
        _jump_next = randf() < 0.5
    _show_frame(0)


## Remember the current y as the resting height (call after moving a new enemy).
func anchor() -> void:
    base_y = y


## Make this enemy tougher / smarter for run `run_number` (1 = first run):
## faster, armored (more hp), and able to shoot from `shoot_from`.
func scale_for_run(run_number: int) -> void:
    can_enrage = run_number >= ENRAGE_FROM_RUN
    if is_boss:
        return
    speed_mult = 1.0 + minf(0.05 * (run_number - 1), 0.5)
    hp += (run_number - 1) / 3
    max_hp = hp
    can_shoot = shoot_kind != "" and run_number >= int(cfg.get("shoot_from", 99))


func _show_frame(i: int) -> void:
    frame_idx = i
    if cfg["frames"].is_empty():  # no picture: _draw does it (the plant without its art)
        queue_redraw()
        return
    set_sprite(Cfg.tex(cfg["frames"][i]))
    sprite.flip_h = ridden


## The squirrel hops on (or off) this bird: it turns to face right (the art faces left)
## and its collision box turns with it, so the squirrel stands on what it can see.
func set_ridden(on: bool) -> void:
    if on == ridden:
        return
    ridden = on
    var hb: Rect2 = cfg["hit"]
    hitbox = Rect2(1.0 - hb.end.x, hb.position.y, hb.size.x, hb.size.y) if on else hb
    if sprite:
        sprite.flip_h = on


## Can an acorn hurt it / can it hurt the squirrel right now?
func hittable() -> bool:
    if not active or defeated:
        return false
    if kind == "phoenix" and (ai_state == "ashes" or ai_state == "birth"):
        return false  # still burning ashes (or being born): harmless, and acorns pass through
    return not (kind == "mole" and underground)


## Apply a hit. Returns true if this hit defeated it.
func hit(damage := 1) -> bool:
    hp -= damage
    flash = 0.12
    if hp <= 0:
        defeated = true
        _apply_tint()
        queue_redraw()
        return true
    if can_enrage and max_hp >= 2 and hp * 2 <= max_hp:
        enraged = true  # wounded: faster and angrier
    _apply_tint()
    queue_redraw()
    return false


## The sound cue to play this tick ("" = none); clears the request.
func take_sound() -> String:
    var s := pending_sound
    pending_sound = ""
    return s


## The projectile kind to fire this tick ("" = none); clears the request.
func take_shot() -> String:
    var s := pending_shot
    pending_shot = ""
    return s


## `target` is the squirrel's collision rect (zero-size = unknown).
func update(scroll_speed: float, delta: float, target := Rect2()) -> void:
    life += delta
    flash = maxf(0.0, flash - delta)
    _blink = Color.WHITE
    if defeated:
        _update_defeated(scroll_speed)
    elif is_boss and cfg.get("octopus", false):
        _update_octopus(delta, target)
    elif is_boss and flies():
        _update_flyer_boss(delta)
    elif is_boss:
        _update_boss(scroll_speed, delta)
    else:
        match ai:
            "burrow":
                _update_mole(scroll_speed, delta, target)
            "charge":
                _update_charger(scroll_speed, delta, target)
            "dive":
                _update_diver(scroll_speed, delta, target)
            "hop":
                _update_hopper(scroll_speed, delta)
            "throw":
                _update_thrower(scroll_speed, delta, target)
            "phoenix":
                _update_phoenix(scroll_speed, delta)
            "bite":
                _update_plant(scroll_speed, delta, target)
            "spaceman":
                _update_spaceman(scroll_speed, delta, target)
            "tank":
                _update_tank(scroll_speed, delta, target)
            "narwhal":
                _update_narwhal(scroll_speed, delta, target)
            "mecha":
                _update_mecha(scroll_speed, delta, target)
            "piranha":
                _update_piranha(scroll_speed, delta, target)
            _:
                _update_walker(scroll_speed, delta)
                if ai == "wave":
                    y = base_y + cfg.get("wave_amp", WAVE_AMP) * sin(life * cfg.get("wave_freq", WAVE_FREQ))
        if not ridden and (ai != "phoenix" or ai_state == "fly"):  # (a bird doesn't bomb its own rider)
            _update_shooting(delta, target)
    _apply_tint()
    if max_hp > 1 and hp < max_hp:
        queue_redraw()
    sync()


func _forward() -> float:
    return cfg["forward"] * speed_mult * (1.6 if enraged else 1.0) * Cfg.time_scale


func _animate(delta: float) -> void:
    anim_timer += delta
    if anim_timer >= cfg["interval"]:
        anim_timer = 0.0
        var n: int = cfg.get("anim_frames", cfg["frames"].size())
        _show_frame(randi() % n if cfg["random_frames"] else (frame_idx + 1) % n)


func _update_walker(scroll_speed: float, delta: float) -> void:
    prev_x = x
    x -= scroll_speed
    if ridden:
        x += scroll_speed  # flies as fast as the world scrolls: it stays where it is on screen, rider on its back
    else:
        x += _forward()
    _animate(delta)
    if x + w < 0.0:
        active = false


## Distance between this enemy's front and the squirrel's front (+ = ahead of it).
func _gap_to(target: Rect2) -> float:
    return rect().position.x - target.end.x


func _update_charger(scroll_speed: float, delta: float, target: Rect2) -> void:
    prev_x = x
    _animate(delta)
    match ai_state:
        "cruise":
            x -= scroll_speed
            x += _forward()
            if target.size != Vector2.ZERO and _gap_to(target) < CHARGE_TRIGGER and _gap_to(target) > 0.0:
                ai_state = "telegraph"
                ai_timer = 0.0
                pending_sound = "warn"
        "telegraph":  # plants its feet: only the world moves it
            x -= scroll_speed
            ai_timer += delta
            _blink = BLINK_RED if int(ai_timer * 14.0) % 2 == 0 else Color.WHITE
            if ai_timer >= TELEGRAPH:
                ai_state = "go"
                pending_sound = "stomp"
        "go":
            x -= scroll_speed + CHARGE_SPEED * speed_mult * Cfg.time_scale
    if x + w < 0.0:
        active = false


func _update_diver(scroll_speed: float, delta: float, target: Rect2) -> void:
    prev_x = x
    _animate(delta)
    match ai_state:
        "cruise":
            x -= scroll_speed
            x += _forward()
            if target.size != Vector2.ZERO and _gap_to(target) < DIVE_TRIGGER:
                ai_state = "telegraph"
                ai_timer = 0.0
                pending_sound = "warn"
        "telegraph":
            x -= scroll_speed * 0.5
            ai_timer += delta
            _blink = BLINK_RED if int(ai_timer * 14.0) % 2 == 0 else Color.WHITE
            if ai_timer >= TELEGRAPH:
                # lock on to where the squirrel is NOW; it can still dodge by moving
                var dir := (target.get_center() - rect().get_center()).normalized()
                vx = dir.x * DIVE_SPEED * speed_mult
                vy = dir.y * DIVE_SPEED * speed_mult
                ai_state = "go"
                pending_sound = "dive"
        "go":
            x += vx * Cfg.time_scale - scroll_speed  # own velocity, carried by the world too
            y += vy * Cfg.time_scale
    if x + w < 0.0 or y > Cfg.SCREEN_H or (ai_state == "go" and x > Cfg.SCREEN_W + 120.0):
        active = false


func _update_thrower(scroll_speed: float, delta: float, target: Rect2) -> void:
    prev_x = x
    match ai_state:
        "cruise":  # prowling
            x -= scroll_speed
            x += _forward()
            _animate(delta)
            ai_timer -= delta
            var gap := _gap_to(target)
            if ai_timer <= 0.0 and target.size != Vector2.ZERO and gap > THROW_MIN_GAP and gap < THROW_MAX_GAP and x < Cfg.SCREEN_W - w:
                ai_state = "stand"
                ai_timer = 0.0
                hitbox = cfg["hit_stand"]
                _show_frame(FRAME_SIT)
                pending_sound = "warn"
        "stand":  # sits up: a visible warning that a nut is coming
            x -= scroll_speed
            ai_timer += delta
            _blink = BLINK_YELLOW if int(ai_timer * 14.0) % 2 == 0 else Color.WHITE
            if ai_timer >= THROW_STAND:
                ai_state = "wind"
                ai_timer = 0.0
                _show_frame(FRAME_HOLD)
        "wind":  # takes the nut out of the pot
            x -= scroll_speed
            ai_timer += delta
            if ai_timer >= THROW_WIND:
                ai_state = "release"
                ai_timer = 0.0
                _show_frame(FRAME_RAISE)
                pending_shot = "nut"
                pending_sound = "throw_acorn"
        "release":
            x -= scroll_speed
            ai_timer += delta
            if ai_timer >= THROW_RELEASE:
                ai_state = "rest"
                ai_timer = 0.0
                _show_frame(FRAME_EAT)
        "rest":  # snacks, then walks on
            x -= scroll_speed
            ai_timer += delta
            if ai_timer >= THROW_REST / (1.5 if enraged else 1.0):
                ai_state = "cruise"
                ai_timer = randf_range(1.2, 2.2)
                hitbox = cfg["hit"]
                _show_frame(0)
    if x + w < 0.0:
        active = false


## The phoenix: burning ashes scroll along the ground; once on screen the phoenix is born from the
## fire (5 frames), flies up to its hovering height (throwing fireballs from there, see
## _update_shooting), and after PHOENIX_STAY seconds flies off to the left.
func _update_phoenix(scroll_speed: float, delta: float) -> void:
    prev_x = x
    var ts := Cfg.time_scale
    match ai_state:
        "ashes":
            x -= scroll_speed
            _animate(delta)
            if x <= Cfg.SCREEN_W - w - PHOENIX_HATCH_X:
                ai_state = "birth"
                ai_timer = 0.0
                pending_sound = "warn"
                _show_frame(PHOENIX_BIRTH_FIRST)
        "birth":
            x -= scroll_speed
            ai_timer += delta
            var born := mini(PHOENIX_BIRTH_FRAMES - 1, int(ai_timer / PHOENIX_BIRTH_TIME))
            if frame_idx != PHOENIX_BIRTH_FIRST + born:
                _show_frame(PHOENIX_BIRTH_FIRST + born)
            if ai_timer >= PHOENIX_BIRTH_TIME * PHOENIX_BIRTH_FRAMES + PHOENIX_BIRTH_HOLD:
                ai_state = "fly"
                ai_timer = 0.0
                air = true
                base_y = y  # where it rises from
                shoot_cd = 1.0
        _:  # "fly" (hovering) and "leave"
            ai_timer += delta
            var flap := PHOENIX_FLY_FIRST + int(life / PHOENIX_FLAP_TIME) % PHOENIX_FLY_FRAMES
            if frame_idx != flap:
                _show_frame(flap)
            var bob := PHOENIX_HOVER_Y + PHOENIX_SWAY * sin(ai_timer * 1.4)
            if ai_state == "fly":
                var spot := Cfg.SCREEN_W - w - 30.0  # it stays on screen while the world scrolls on
                x += clampf((spot - x) * 0.03, -4.0, 4.0) * ts
                y = lerpf(base_y, bob, smoothstep(0.0, 1.0, ai_timer / 1.2))
                if ai_timer >= PHOENIX_STAY:
                    ai_state = "leave"
            else:
                x -= scroll_speed + 5.0 * ts
                y = bob
                if x + w < 0.0:
                    active = false


## The carnivorous plant: rooted, it waits with its head up, blinks when the squirrel comes close,
## lunges and snaps its jaws, then rests with its head down.
func _update_plant(scroll_speed: float, delta: float, target: Rect2) -> void:
    prev_x = x
    x -= scroll_speed
    match ai_state:
        "wait":
            if target.size != Vector2.ZERO and _plant_senses(target):
                ai_state = "warn"
                ai_timer = 0.0
                pending_sound = "warn"
        "warn":
            ai_timer += delta
            _blink = BLINK_YELLOW if int(ai_timer * 14.0) % 2 == 0 else Color.WHITE
            if ai_timer >= PLANT_WARN:
                ai_state = "bite"
                ai_timer = 0.0
                pending_sound = "pounce"
                _show_frame(PLANT_BITE_FRAMES[0])
        "bite":
            ai_timer += delta * (1.4 if enraged else 1.0)
            var i := 0
            while i < PLANT_BITE_ENDS.size() and ai_timer >= PLANT_BITE_ENDS[i]:
                i += 1
            if i >= PLANT_BITE_ENDS.size():
                ai_state = "rest"
                ai_timer = 0.0
            elif frame_idx != PLANT_BITE_FRAMES[i]:
                _show_frame(PLANT_BITE_FRAMES[i])
        "rest":
            ai_timer += delta
            if ai_timer >= PLANT_REST / (1.5 if enraged else 1.0):
                ai_state = "wait"
                _show_frame(0)
    if x + w < 0.0:
        active = false


func _plant_senses(target: Rect2) -> bool:
    var jaws := jaws_rect()
    return jaws.position.x - target.end.x < PLANT_TRIGGER and jaws.end.x > target.position.x \
        and absf(target.end.y - (y + h)) < PLANT_REACH_Y


## The plant's head right now, in screen pixels.
func jaws_rect() -> Rect2:
    var r: Rect2 = cfg["jaws"][frame_idx]
    return Rect2(x + r.position.x * w, y + r.position.y * h, r.size.x * w, r.size.y * h).grow(-PLANT_JAWS_FORGIVE)


## Does touching its head hurt? (Not while it rests after a bite; the piranha only with its mouth open.)
func jaws_active() -> bool:
    if ai == "piranha":
        return hittable() and ai_state == "open"
    return ai == "bite" and hittable() and ai_state != "rest"


## What a bite of its jaws costs (points).
func bite_damage() -> int:
    return cfg.get("bite", 1)


## The piranha's mouth closes on whatever it found (Game calls it after a bite): it rests, mouth shut.
func snap_shut() -> void:
    if ai == "piranha" and ai_state == "open":
        _piranha_to("swim", PIRANHA_REST)


## The spaceman walks in; once on screen it takes turns between a long floating jump and an attack:
## it stops and blinks, then runs at you firing a bolt each stride. Jumping, it fires one in mid-air.
## It aims where the squirrel was when the warning started (or when it took off). States: walk ->
## jump -> walk, walk -> aim -> run -> walk; Game also makes it leap over the water (leap()) and
## tells it about the platforms (use_platforms()).
func _update_spaceman(scroll_speed: float, delta: float, target: Rect2) -> void:
    prev_x = x
    var ts := Cfg.time_scale
    var seen := target.size != Vector2.ZERO
    var gap := _gap_to(target) if seen else -1.0
    var on_screen := x + w / 2.0 < Cfg.SCREEN_W
    match ai_state:
        "walk":
            x -= scroll_speed
            x += _forward()
            _animate(delta)
            if on_screen:
                ai_timer -= delta
            if on_screen and ai_timer <= 0.0 and gap > SPACE_MIN_GAP:
                if _jump_next:
                    leap()
                else:
                    ai_state = "aim"
                    ai_timer = 0.0
                    shoot_aim = target.get_center()
                    pending_sound = "warn"
                    _show_frame(SPACE_RUN_FIRE)
                _jump_next = not _jump_next
        "aim":
            x -= scroll_speed
            ai_timer += delta
            _blink = BLINK_YELLOW if int(ai_timer * 14.0) % 2 == 0 else Color.WHITE
            if ai_timer >= SPACE_WARN:
                ai_state = "run"
                ai_timer = 0.0
                _run_frame = 0
                _show_frame(SPACE_RUN_FIRST)
        "run":
            x -= scroll_speed
            x += SPACE_RUN_SPEED * speed_mult * (1.6 if enraged else 1.0) * ts
            var step := int(ai_timer / SPACE_RUN_FRAME)
            ai_timer += delta
            if step >= SPACE_BURSTS * 4:
                _walk_again(randf_range(0.4, 0.9))
            elif step != _run_frame:
                _run_frame = step
                _show_frame(SPACE_RUN_FIRST + step % 4)
                if frame_idx == SPACE_RUN_FIRE and gap > SPACE_SHOT_GAP:
                    pending_shot = "bolt"
        "jump":
            x -= scroll_speed
            x -= _leap_speed * ts
            _feet_before = y + h
            vy += SPACE_GRAVITY * Cfg.gravity_scale * ts
            y += vy * ts
            ai_timer += ts  # (in ticks)
            var u := ai_timer * Cfg.gravity_scale / _leap_ticks  # (a lighter gravity makes it last longer)
            var pose := SPACE_JUMP_FIRST + (0 if u < 0.15 else (1 if u < 0.45 else (2 if u < 0.75 else 3)))
            if frame_idx != pose:
                _show_frame(pose)
            if _bolt_armed and seen:
                if shoot_aim == Vector2.ZERO:
                    shoot_aim = target.get_center()
                if u < SPACE_FIRE_AT:
                    if on_screen:
                        _blink = BLINK_YELLOW if int(ai_timer / 4.0) % 2 == 0 else Color.WHITE
                else:
                    _bolt_armed = false
                    if on_screen and gap > SPACE_SHOT_GAP:
                        pending_shot = "bolt"
            if y >= base_y and vy > 0.0:
                y = base_y
                vy = 0.0
                _walk_again(randf_range(0.4, 0.9))
    if x + w < 0.0:
        active = false


## The spaceman takes off. `distance`: px of ground it has to clear (0: an ordinary jump).
func leap(distance := 0.0) -> void:
    if ai_state == "jump" or defeated:
        return
    var ticks := clampf(distance / SPACE_LEAP_SPEED, SPACE_AIR_TICKS, SPACE_AIR_TICKS_MAX)
    _take_off(ticks, maxf(distance / ticks, _walk_speed()))


## A jump that would be back at this height after `ticks`, going `speed` px per tick over the ground.
func _take_off(ticks: float, speed: float) -> void:
    ai_state = "jump"
    ai_timer = 0.0
    perch = null
    _feet_before = y + h
    _leap_ticks = ticks
    _leap_speed = speed
    vy = -SPACE_GRAVITY * ticks / 2.0
    _bolt_armed = true
    shoot_aim = Vector2.ZERO
    pending_sound = "pounce"
    _show_frame(SPACE_JUMP_FIRST)


func _walk_speed() -> float:
    return -cfg["forward"] * speed_mult


## Game tells the spaceman about the platforms every tick. They are one-way, as they are for the
## squirrel: it lands on one its feet come down through, stays while it is under them, drops off its
## end, and jumps up onto a higher one it can reach ahead.
func use_platforms(planks: Array) -> void:
    if defeated:
        return
    var foot := rect().get_center().x
    if ai_state == "jump":
        if vy <= 0.0:
            return
        for pl: Plank in planks:
            if pl.active and _feet_before <= pl.y + 0.5 and y + h >= pl.y and _is_over(pl, foot):
                perch = pl
                y = pl.y - h
                vy = 0.0
                _walk_again(randf_range(0.4, 0.9))
                sync()
                return
        return
    if perch != null:
        if not is_instance_valid(perch) or not perch.active or not _is_over(perch, foot):
            _drop_off()
            return
        y = perch.y - h
        sync()
    if ai_state == "walk":
        for pl: Plank in planks:
            if pl.active and _hop_onto(pl):
                return


func _is_over(pl: Plank, foot: float) -> bool:
    return foot >= pl.x and foot <= pl.x + pl.w


## Jump up onto `pl` if it is higher, in reach and ahead (or overhead). True if it took off.
func _hop_onto(pl: Plank) -> bool:
    var rise := y + h - pl.y
    if rise < 20.0 or rise > SPACE_HOP_RISE or x >= Cfg.SCREEN_W:
        return false
    var ticks := maxf(SPACE_AIR_TICKS, 2.0 * sqrt(2.0 * (rise + SPACE_HOP_OVER) / SPACE_GRAVITY))
    var up := SPACE_GRAVITY * ticks / 2.0
    var landing := (up + sqrt(up * up - 2.0 * SPACE_GRAVITY * rise)) / SPACE_GRAVITY  # ticks until it is down on it
    var foot := rect().get_center().x
    var distance := maxf(0.0, foot - (pl.x + pl.w - SPACE_HOP_IN))
    if distance > SPACE_LEAP_SPEED * landing or foot - _walk_speed() * landing < pl.x + SPACE_HOP_IN / 2.0:
        return false  # still too far off, or so far along that it would come down beyond it
    _take_off(ticks, maxf(distance / landing, _walk_speed()))
    return true


## Walked off the end of its platform (or the platform is gone): it floats down.
func _drop_off() -> void:
    perch = null
    ai_state = "jump"
    _leap_ticks = SPACE_AIR_TICKS
    ai_timer = _leap_ticks * 0.75  # (already in the coming-down pose)
    _leap_speed = _walk_speed()
    _feet_before = y + h
    vy = 0.0
    _bolt_armed = false
    _show_frame(SPACE_JUMP_FIRST + 3)


func _walk_again(pause: float) -> void:
    ai_state = "walk"
    ai_timer = pause
    anim_timer = 0.0
    _show_frame(0)


## Where a bolt leaves the spaceman's blaster, in screen pixels.
func muzzle() -> Vector2:
    var m: Vector2 = SPACE_MUZZLES.get(frame_idx, SPACE_MUZZLES[SPACE_RUN_FIRE])
    return Vector2(x + m.x * w, y + m.y * h)


func _update_hopper(scroll_speed: float, delta: float) -> void:
    prev_x = x
    var ts := Cfg.time_scale
    _animate(delta)
    x -= scroll_speed
    if ai_state == "swim":  # (wade() looks after its height)
        x += SWIM_FORWARD * speed_mult * (1.6 if enraged else 1.0) * ts
        if x + w < 0.0:
            active = false
        return
    x += _forward()
    if ai_state == "air":
        vy += Cfg.GRAVITY * Cfg.gravity_scale * ts
        y += vy * ts
        x += HOP_FORWARD * speed_mult * ts
        if y >= base_y:
            y = base_y
            vy = 0.0
            ai_state = "walk"
            ai_timer = randf_range(1.0, 2.0) / (1.5 if enraged else 1.0)
    else:
        ai_timer -= delta
        if ai_timer <= 0.0:
            ai_state = "air"
            vy = HOP_SPEED
    if x + w < 0.0:
        active = false


## Game tells a swimmer (the crocodile) about the water every tick: `depth` is 0 ashore and 1 well
## away from the banks; `water_ahead` keeps it from leaping, so that it goes in and swims instead of
## jumping over. One that is already in the air stays so until it comes down.
func wade(depth: float, water_ahead: bool) -> void:
    if defeated or ai_state == "air":
        return
    if depth <= 0.0:
        if ai_state == "swim":  # climbs out
            ai_state = "walk"
            ai_timer = randf_range(0.4, 1.0)
            _leave_water()
            y = base_y
            sync()
        elif water_ahead:
            ai_timer = maxf(ai_timer, 0.2)
        return
    if ai_state != "swim":
        ai_state = "swim"
        pending_sound = "splat"
    swim_depth = depth
    y = base_y + (SWIM_SINK + SWIM_BOB * sin(life * 6.0)) * depth
    # only what is above the water shows, and only that can be hit (or bite)
    var shown := clampf((SWIM_WATERLINE - y) / h, 0.0, 1.0)
    var hb: Rect2 = cfg["hit"]
    hitbox = Rect2(hb.position.x, hb.position.y, hb.size.x, minf(hb.end.y, shown) - hb.position.y)
    if sprite != null:
        sprite.region_enabled = true
        sprite.region_rect = Rect2(0.0, 0.0, sprite.texture.get_width(), sprite.texture.get_height() * shown)
    sync()
    queue_redraw()


## The whole of a swimmer shows again (the caller puts it where it belongs).
func _leave_water() -> void:
    swim_depth = 0.0
    hitbox = cfg["hit"]
    if sprite != null:
        sprite.region_enabled = false
    queue_redraw()


func _update_boss(scroll_speed: float, delta: float) -> void:
    prev_x = x
    var ts := Cfg.time_scale
    var quakes: bool = cfg.get("quakes", false)
    var posing := quakes and (quake_t >= 0.0 or boss_state == "warn" or boss_state == "charge"
        or (boss_state == "enter" and boss_timer < 0.45 and x > Cfg.SCREEN_W - 40.0))  # (its own poses)
    var golem: bool = cfg.get("golem", false)
    if virus_t < 0.0 and golem_t < 0.0 and not posing:  # (a throw plays its own poses)
        _animate(delta)
    var lobs: bool = cfg.get("lobs_virus", false)
    var idle_time := BOSS_IDLE_TIME * (0.5 if enraged else 1.0) * (1.7 if (lobs or quakes) else 1.0)
    match boss_state:
        "enter":
            x -= scroll_speed + 3.0 * ts
            boss_timer += delta
            if quakes and boss_timer < 0.45 and x > Cfg.SCREEN_W - 40.0:  # coming back in: swings the club back up
                _show_club_frame(CYCLOP_RECOVER, boss_timer / 0.45)
            if x <= Cfg.SCREEN_W - w - BOSS_STOP_MARGIN:
                boss_state = "idle"
                boss_timer = 0.0
                shoot_cd = 0.4 if (quakes or golem) else (0.2 if lobs else 1.0)
                _golem_attacks = 0
        "idle":
            boss_timer += delta
            shoot_cd -= delta
            if golem:  # throws a boulder, then slams the ground (pose sequences)
                _update_golem(delta)
            elif quakes:  # stomps the ground (a pose sequence): a wave to jump over, instead of spitting fire
                _update_quake(delta)
            elif lobs:  # lobs viruses with its tail (a pose sequence), instead of spitting fire
                _update_virus_throw(delta)
            elif shoot_cd <= 0.0:  # spits a fireball at the squirrel
                pending_shot = "fire"
                shoot_cd = 1.2 if enraged else 2.0
            var stood := boss_timer >= idle_time and virus_t < 0.0 and quake_t < 0.0  # (never cut a throw short)
            if golem:  # it stands until both its attacks are done
                stood = _golem_attacks >= GOLEM_ATTACKS and golem_t < 0.0 and shoot_cd <= 0.0
            if stood:
                boss_state = "warn"
                boss_timer = 0.0
                pending_sound = "warn"
        "warn":
            boss_timer += delta
            _blink = BLINK_RED if int(boss_timer * 12.0) % 2 == 0 else Color.WHITE
            if quakes:  # raises its club: the 5 wind-up poses over the warning
                _show_club_frame(CYCLOP_WIND, boss_timer / BOSS_WARN_TIME)
            if boss_timer >= BOSS_WARN_TIME:
                boss_state = "charge"
                boss_timer = 0.0
                pending_sound = "stomp"
        "charge":
            if quakes:  # lunges: the club out front (its 2 lunge poses alternate)
                _show_club_frame(CYCLOP_LUNGE, fmod(boss_timer * 6.0, 1.0))
                boss_timer += delta
            x -= scroll_speed + (BOSS_CHARGE_SPEED * (1.3 if enraged else 1.0)) * ts
            if x + w < 0.0:
                x = Cfg.SPAWN_X  # comes round again
                boss_state = "enter"
                boss_timer = 0.0
                if quakes:
                    _show_frame(0)


## The octopus of 12b swims in, then hovers on the right, following the diver up and down. It blinks
## red and takes one of two attacks in turn: it spits three blobs of ink at the diver, or it lunges
## across the screen at the depth the diver was at when the blinking began, then swims back. It swims
## under its own power: the scrolling does not carry it.
## States: enter -> hover -> warn -> ink -> hover, or warn -> lunge -> return -> hover.
func _update_octopus(delta: float, target: Rect2) -> void:
    prev_x = x
    var ts := Cfg.time_scale
    var spot := Cfg.SCREEN_W - w - BOSS_STOP_MARGIN
    var known := target.size != Vector2.ZERO
    boss_timer += delta
    match boss_state:
        "enter":
            x -= OCTOPUS_ENTER_SPEED * ts
            if x <= spot:
                _octopus_to("hover")
        "hover":
            x = spot - 24.0 * (1.0 - cos(boss_timer * 2.0)) / 2.0
            if known:
                y = move_toward(y, _octopus_depth(target.get_center().y), OCTOPUS_FOLLOW * ts)
            if known and boss_timer >= OCTOPUS_HOVER_TIME * (0.65 if enraged else 1.0):
                _octopus_to("warn")
                shoot_aim = target.get_center()  # locked now: the diver can move while it blinks
                pending_sound = "warn"
        "warn":
            _blink = BLINK_RED if int(boss_timer * 12.0) % 2 == 0 else Color.WHITE
            y = move_toward(y, _octopus_depth(shoot_aim.y), OCTOPUS_LOCK * ts)
            if boss_timer >= OCTOPUS_WARN_TIME:
                _octopus_to("ink" if _octopus_attacks % 2 == 0 else "lunge")
                _octopus_attacks += 1
                _inked = 0
                pending_sound = "stomp"
        "ink":
            if _inked < OCTOPUS_INK_AT.size() and boss_timer >= OCTOPUS_INK_AT[_inked]:
                _inked += 1
                if known:
                    shoot_aim = target.get_center()
                pending_shot = "ink"
            if boss_timer >= OCTOPUS_INK_TIME:
                _octopus_to("hover")
        "lunge":
            x -= OCTOPUS_LUNGE * (1.15 if enraged else 1.0) * ts
            if x <= OCTOPUS_LUNGE_END:
                _octopus_to("return")
        "return":
            x = minf(spot, x + OCTOPUS_RETURN * ts)
            if known:
                y = move_toward(y, _octopus_depth(target.get_center().y), OCTOPUS_FOLLOW * ts)
            if x >= spot:
                _octopus_to("hover")
    var attacking := boss_state == "ink" or boss_state == "lunge"
    var loop: Array = OCTOPUS_ATTACK if attacking else OCTOPUS_SWIM
    var frame: int = loop[int(life / cfg["interval"]) % loop.size()]
    hitbox = cfg["hit_attack" if attacking else "hit"]
    if frame != frame_idx:
        _show_frame(frame)


func _octopus_to(state: String) -> void:
    boss_state = state
    boss_timer = 0.0


## The y that puts the middle of the octopus' body at height `at`, within the water it swims in.
func _octopus_depth(at: float) -> float:
    var box: Rect2 = cfg["hit"]
    return clampf(at - (box.position.y + box.size.y / 2.0) * h, OCTOPUS_DEPTHS.x, OCTOPUS_DEPTHS.y)


## The alien in its flying machine: flies in low, hovers just above the ground (the time to hit it),
## climbs while blinking, crosses toward the squirrel high up dropping bombs, flies back and comes
## down again. States: enter -> low -> climb -> bomb -> return -> sink -> low. It flies under its own
## power: the scrolling ground does not carry it.
func _update_flyer_boss(delta: float) -> void:
    prev_x = x
    var ts := Cfg.time_scale
    var spot := Cfg.SCREEN_W - w - BOSS_STOP_MARGIN
    var bob := 4.0 * sin(life * 3.0)
    boss_timer += delta
    match boss_state:
        "enter":
            x -= 5.0 * ts
            y = ALIEN_LOW_Y + bob
            if x <= spot:
                _fly_to("low")
        "low":
            x = spot - 45.0 * (1.0 - cos(boss_timer * 1.7)) / 2.0  # drifts back and forth a little
            y = ALIEN_LOW_Y + bob
            if boss_timer >= ALIEN_LOW_TIME * (0.75 if enraged else 1.0):
                _fly_to("climb")
                pending_sound = "warn"
                base_y = x  # where it climbs from
        "climb":
            var u := smoothstep(0.0, 1.0, boss_timer / ALIEN_CLIMB_TIME)
            x = lerpf(base_y, spot, u)
            y = lerpf(ALIEN_LOW_Y, ALIEN_HIGH_Y, u)
            _blink = BLINK_YELLOW if int(boss_timer * 12.0) % 2 == 0 else Color.WHITE
            if boss_timer >= ALIEN_CLIMB_TIME:
                _fly_to("bomb")
                _bomb_flown = ALIEN_BOMB_EVERY - 20.0  # the first bomb follows at once
        "bomb":
            var step := ALIEN_BOMB_SPEED * (1.15 if enraged else 1.0) * ts
            x -= step
            y = ALIEN_HIGH_Y + bob
            _bomb_flown += step
            if _bomb_flown >= ALIEN_BOMB_EVERY:
                _bomb_flown -= ALIEN_BOMB_EVERY
                pending_shot = "bomb"
                pending_sound = "throw_pinecone"
            if x + w / 2.0 <= ALIEN_BOMB_END:
                _fly_to("return")
        "return":
            x = minf(spot, x + ALIEN_RETURN_SPEED * ts)
            y = ALIEN_HIGH_Y + bob
            if x >= spot:
                _fly_to("sink")
        "sink":
            y = lerpf(ALIEN_HIGH_Y, ALIEN_LOW_Y, smoothstep(0.0, 1.0, boss_timer / ALIEN_CLIMB_TIME))
            if boss_timer >= ALIEN_CLIMB_TIME:
                _fly_to("low")
    var first := 3 if boss_state == "bomb" else 0
    var frame := first + int(life / ALIEN_FRAME_TIME) % 3
    if frame != frame_idx:
        _show_frame(frame)


func _fly_to(state: String) -> void:
    boss_state = state
    boss_timer = 0.0


## Show one of `frames` (art frame indexes), `t` in 0..1 picks which, if the art has them.
func _show_club_frame(frames: Array, t: float) -> void:
    var idx: int = frames[mini(frames.size() - 1, int(clampf(t, 0.0, 0.999) * frames.size()))]
    if cfg["frames"].size() > idx and frame_idx != idx:
        _show_frame(idx)


## One tick of the cyclops's earthquake: starts when the cooldown is over; it plants its club
## (yellow blink as the warning), jumps and comes down - the ground wave leaves when it lands.
func _update_quake(delta: float) -> void:
    if quake_t < 0.0:
        if shoot_cd > 0.0:
            return
        quake_t = 0.0
        _quake_landed = false
        pending_sound = "warn"
    quake_t += delta
    var i := 0
    while i < CYCLOP_QUAKE_ENDS.size() and quake_t >= CYCLOP_QUAKE_ENDS[i]:
        i += 1
    if i >= CYCLOP_QUAKE_ENDS.size():  # over: back to walking
        quake_t = -1.0
        shoot_cd = CYCLOP_QUAKE_GAP * (0.7 if enraged else 1.0)
        _blink = Color.WHITE
        _show_frame(0)
        return
    if not _quake_landed and quake_t >= CYCLOP_QUAKE_LAND:
        _quake_landed = true
        pending_shot = "quake"
        pending_sound = "boom"
    _blink = BLINK_YELLOW if i < 1 and int(quake_t * 14.0) % 2 == 0 else Color.WHITE
    if cfg["frames"].size() > CYCLOP_QUAKE_FIRST + i:  # (the stand-in art has no poses)
        _show_frame(CYCLOP_QUAKE_FIRST + i)


## One tick of the rock golem's attacks: when the cooldown is over it throws a boulder, then slams the
## ground, each a sequence of 4 poses (the first one blinks yellow as the warning).
func _update_golem(delta: float) -> void:
    if golem_t < 0.0:
        if shoot_cd > 0.0 or _golem_attacks >= GOLEM_ATTACKS:
            return
        golem_t = 0.0
        golem_slam = _golem_attacks % 2 == 1
        _golem_done = false
        base_y = y
        pending_sound = "warn"
    golem_t += delta
    var ends: Array = GOLEM_SLAM_ENDS if golem_slam else GOLEM_THROW_ENDS
    var i := 0
    while i < ends.size() and golem_t >= ends[i]:
        i += 1
    if golem_slam:  # the leap: up and down again in its third pose
        var u := clampf((golem_t - GOLEM_LEAP_FROM) / (GOLEM_LEAP_TO - GOLEM_LEAP_FROM), 0.0, 1.0)
        y = base_y - GOLEM_LEAP_HEIGHT * 4.0 * u * (1.0 - u)
    if not _golem_done and golem_t >= (GOLEM_LEAP_TO if golem_slam else GOLEM_THROW_RELEASE):
        _golem_done = true
        pending_shot = "moonquake" if golem_slam else "rock"
        if golem_slam:
            pending_sound = "boom"
    if i >= ends.size():  # over: back to walking
        golem_t = -1.0
        _golem_attacks += 1
        shoot_cd = GOLEM_GAP * (0.7 if enraged else 1.0)
        _blink = Color.WHITE
        _show_frame(0)
        queue_redraw()
        return
    _blink = BLINK_YELLOW if i < 1 and int(golem_t * 14.0) % 2 == 0 else Color.WHITE
    var first := GOLEM_SLAM_FIRST if golem_slam else GOLEM_THROW_FIRST
    if cfg["frames"].size() > first + i:  # (the stand-in art has no poses)
        _show_frame(first + i)
    queue_redraw()


## The golem has a boulder in its raised fist (until it lets go).
func holds_rock() -> bool:
    return golem_t >= GOLEM_THROW_ENDS[0] and not golem_slam and not _golem_done and not defeated


## One tick of the virus boss's throw: starts when the cooldown is over, plays frames 5-9 of its
## art (the first ones blink yellow as the warning), and sends the virus when the tail lets go.
func _update_virus_throw(delta: float) -> void:
    if virus_t < 0.0:
        if shoot_cd > 0.0:
            return
        virus_t = 0.0
        _virus_released = false
        pending_sound = "warn"
    virus_t += delta
    var i := 0
    while i < VIRUS_THROW_ENDS.size() and virus_t >= VIRUS_THROW_ENDS[i]:
        i += 1
    if i >= VIRUS_THROW_ENDS.size():  # follow-through over: back to walking
        virus_t = -1.0
        shoot_cd = VIRUS_THROW_GAP * (0.7 if enraged else 1.0)
        _blink = Color.WHITE
        _show_frame(0)
        return
    if not _virus_released and virus_t >= VIRUS_RELEASE_AT:
        _virus_released = true
        pending_shot = "virus"
    _blink = BLINK_YELLOW if i < 2 and int(virus_t * 14.0) % 2 == 0 else Color.WHITE
    if cfg["frames"].size() > VIRUS_FIRST_FRAME + i:  # (the stand-in art has no throwing poses)
        _show_frame(VIRUS_FIRST_FRAME + i)


## The space tank drives toward the squirrel; far enough ahead of it, it stops (the ground still
## carries it), gets its cannon out while blinking yellow (the warning), fires, and packs up again.
func _update_tank(scroll_speed: float, delta: float, target: Rect2) -> void:
    prev_x = x
    x -= scroll_speed
    ai_timer += -delta if ai_state == "drive" else delta  # driving: a countdown; else time in the sequence
    match ai_state:
        "drive":
            x += _forward()
            _animate(delta)
            var gap := _gap_to(target)
            if ai_timer <= 0.0 and target.size != Vector2.ZERO and gap > TANK_MIN_GAP and gap < TANK_MAX_GAP and x < Cfg.SCREEN_W - w:
                _tank_to("ready")
                pending_sound = "warn"
        "ready":
            _blink = BLINK_YELLOW if int(ai_timer * 14.0) % 2 == 0 else Color.WHITE
            if _tank_pose(TANK_READY, TANK_READY_POSE):
                _tank_to("fire")
        "fire":
            var before := frame_idx
            if _tank_pose(TANK_FIRE, TANK_FIRE_POSE):
                _tank_to("pack")
            elif frame_idx == TANK_FIRE[1] and before != TANK_FIRE[1]:
                pending_shot = "cannon"
        "pack":
            if _tank_pose(TANK_PACK, TANK_PACK_POSE):
                ai_state = "drive"
                ai_timer = randf_range(1.0, 1.8) / (1.5 if enraged else 1.0)
                anim_timer = 0.0
                _show_frame(0)
    if x + w < 0.0:
        active = false


## The narwhal swims in, bobbing. Once fully in sight with the diver ahead of it, it blinks yellow (the
## warning) while it moves up or down to the diver's depth, then charges straight on: swim over or under.
func _update_narwhal(scroll_speed: float, delta: float, target: Rect2) -> void:
    prev_x = x
    x -= scroll_speed
    _animate(delta * (2.0 if ai_state == "charge" else 1.0))
    match ai_state:
        "swim":
            x += _forward()
            y = base_y + NARWHAL_BOB * sin(life * 2.2)
            var gap := _gap_to(target)
            if target.size != Vector2.ZERO and gap > NARWHAL_AIM_TO and gap < NARWHAL_AIM_FROM and x + w <= Cfg.SCREEN_W:
                ai_state = "aim"
                ai_timer = 0.0
                pending_sound = "warn"
        "aim":
            ai_timer += delta
            _blink = BLINK_YELLOW if int(ai_timer * 14.0) % 2 == 0 else Color.WHITE
            if target.size != Vector2.ZERO:
                var level := target.get_center().y - (hitbox.position.y + hitbox.size.y / 2.0) * h
                y = move_toward(y, minf(level, NARWHAL_LOWEST), NARWHAL_AIM_SPEED * Cfg.time_scale)
            if ai_timer >= NARWHAL_AIM_TIME:
                ai_state = "charge"
                pending_sound = "dive"
        "charge":
            x -= NARWHAL_CHARGE * speed_mult * Cfg.time_scale
    if x + w < 0.0:
        active = false


## The piranha swims in with its mouth shut, drifting up or down to the diver's depth. Once the diver
## is close ahead (and it is fully in sight) it opens its mouth wide and lunges: that is the bite.
func _update_piranha(scroll_speed: float, delta: float, target: Rect2) -> void:
    prev_x = x
    x -= scroll_speed
    x += _forward()
    ai_timer -= delta
    if target.size != Vector2.ZERO:
        var level := target.get_center().y - (hitbox.position.y + hitbox.size.y / 2.0) * h
        y = move_toward(y, clampf(level, 0.0, PIRANHA_LOWEST), PIRANHA_CHASE * speed_mult * Cfg.time_scale)
    match ai_state:
        "swim":
            if ai_timer <= 0.0 and target.size != Vector2.ZERO and x + w <= Cfg.SCREEN_W:
                var gap := _gap_to(target)
                if gap > -20.0 and gap < PIRANHA_BITE_RANGE:
                    _piranha_to("open", PIRANHA_OPEN)
                    pending_sound = "warn"
        "open":
            x -= PIRANHA_LUNGE * speed_mult * Cfg.time_scale
            if ai_timer <= 0.0:
                _piranha_to("swim", PIRANHA_REST)
    if x + w < 0.0:
        active = false


func _piranha_to(state: String, seconds: float) -> void:
    ai_state = state
    ai_timer = seconds
    bit = false
    _show_frame(1 if state == "open" else 0)


## The sea bed walker strides toward the diver. Fully in sight and not too close, it plants its feet (the
## world still carries it), blinks yellow (the warning) and fires a pulse at where the diver was when
## the blinking began, kicking its gun up; then it walks on.
func _update_mecha(scroll_speed: float, delta: float, target: Rect2) -> void:
    prev_x = x
    x -= scroll_speed
    ai_timer += -delta if ai_state == "walk" else delta  # walking: a countdown; else time in the state
    match ai_state:
        "walk":
            x += _forward()
            _animate(delta)
            if ai_timer <= 0.0 and target.size != Vector2.ZERO and _gap_to(target) > MECHA_MIN_GAP and x + w <= Cfg.SCREEN_W:
                ai_state = "aim"
                ai_timer = 0.0
                shoot_aim = target.get_center()  # locked now: the diver can move while it blinks
                pending_sound = "warn"
                _show_frame(0)
        "aim":
            _blink = BLINK_YELLOW if int(ai_timer * 14.0) % 2 == 0 else Color.WHITE
            if ai_timer >= MECHA_AIM_TIME:
                ai_state = "shoot"
                ai_timer = 0.0
                pending_shot = "pulse"
                _show_frame(MECHA_SHOOT[0])
        "shoot":
            var i := int(ai_timer / MECHA_POSE)
            if i >= MECHA_SHOOT.size():
                ai_state = "walk"
                ai_timer = randf_range(0.9, 1.6) / (1.5 if enraged else 1.0)
                anim_timer = 0.0
                _show_frame(0)
            elif frame_idx != MECHA_SHOOT[i]:
                _show_frame(MECHA_SHOOT[i])
    if x + w < 0.0:
        active = false


func _tank_to(state: String) -> void:
    ai_state = state
    ai_timer = 0.0
    var first: int = {"ready": TANK_READY, "fire": TANK_FIRE, "pack": TANK_PACK}[state][0]
    _tank_frame(first)


## Shows the pose of `frames` the sequence has reached; true once it is over.
func _tank_pose(frames: Array, per_pose: float) -> bool:
    var i := int(ai_timer / per_pose)
    if i >= frames.size():
        return true
    if frame_idx != frames[i]:
        _tank_frame(frames[i])
    return false


## Show art frame `i`; its box is the tall one while the lid is up (not in the first and last poses).
func _tank_frame(i: int) -> void:
    hitbox = cfg["hit_open"] if i > TANK_READY[0] and i < TANK_PACK[1] else cfg["hit"]
    _show_frame(i)
    queue_redraw()


func _update_mole(scroll_speed: float, delta: float, target: Rect2) -> void:
    prev_x = x
    x -= scroll_speed
    mole_timer += delta
    if underground:
        var ahead := target.size != Vector2.ZERO and _gap_to(target) > 0.0
        if ahead:
            x += BURROW_SPEED * speed_mult * Cfg.time_scale  # tunnels toward the squirrel
            if _gap_to(target) < SURFACE_DISTANCE:  # ...and pops up right in front of it
                underground = false
                mole_timer = 0.0
                mole_interval = randf_range(3.0, 5.0)
                _show_frame(1)
                pending_sound = "mole_pop"
    if mole_timer >= mole_interval:
        underground = not underground
        mole_timer = 0.0
        mole_interval = randf_range(3.0, 7.0)
        _show_frame(0 if underground else 1)
    if x + w < 0.0:
        active = false


func _update_defeated(scroll_speed: float) -> void:
    var ts := Cfg.time_scale
    if not fall_started:
        fall_started = true
        fall_vy = -sqrt(2.0 * Cfg.GRAVITY * DEFEAT_HOP_HEIGHT)  # hop up first
        if kind == "mole":
            underground = false
            _show_frame(1)
        if swim_depth > 0.0:
            _leave_water()
    fall_vy += Cfg.GRAVITY * Cfg.gravity_scale * ts
    y += fall_vy * ts
    x += cfg["fall_vx"] * ts
    if kind == "mole":
        x -= scroll_speed  # a defeated mole is still carried by the ground
    if x + w < 0.0 or y > Cfg.SCREEN_H:
        active = false


# ---------------------------------------------------------------- shooting

## Later enemies shoot: skunks spray gas, pterodactyls spit
## fire. Each blinks yellow for TELEGRAPH seconds before firing.
func _update_shooting(delta: float, target: Rect2) -> void:
    if not can_shoot or target.size == Vector2.ZERO:
        return
    var r := rect()
    if r.position.x > Cfg.SCREEN_W - 30.0 or r.end.x < target.end.x + 30.0:
        return  # not on screen yet, or already behind the squirrel
    if shoot_telegraph > 0.0:
        shoot_telegraph -= delta
        _blink = BLINK_YELLOW if int(shoot_telegraph * 14.0) % 2 == 0 else Color.WHITE
        if shoot_telegraph <= 0.0:
            pending_shot = shoot_kind
            var gap: Vector2 = cfg.get("shoot_gap", Vector2(3.0, 4.5))
            shoot_cd = randf_range(gap.x, gap.y)
        return
    shoot_cd -= delta
    if shoot_cd <= 0.0 and _shot_lined_up(r, target):
        shoot_telegraph = TELEGRAPH
        shoot_aim = target.get_center()  # locked now: the squirrel can move while the warning blinks
        pending_sound = "warn"


func _shot_lined_up(r: Rect2, target: Rect2) -> bool:
    var dx := r.position.x - target.end.x
    match shoot_kind:
        "gas":
            return dx > 140.0 and dx < 520.0
        "fire":
            return dx > 200.0 and dx < 620.0
        "fireball":
            return dx > 150.0
    return false


# ---------------------------------------------------------------- look

func _apply_tint() -> void:
    var tint := Color.WHITE
    if flash > 0.0:
        tint = Color(2.0, 2.0, 2.0)
    elif _blink != Color.WHITE:
        tint = _blink
    elif enraged and not defeated:
        tint = ENRAGED
    if sprite != null:
        sprite.modulate = tint
    else:
        self_modulate = tint  # (a drawn one)


## The carnivorous plant without its art: leaves, a stalk and a red spotted head, its jaws as open
## as the frame says.
func _draw_plant() -> void:
    var leaf := Color8(104, 140, 28)
    var dark := Color8(40, 20, 12)
    var root := Vector2(w * 0.68, h - 8.0)
    var r: Rect2 = cfg["jaws"][frame_idx]
    var head := Rect2(r.position.x * w, r.position.y * h, r.size.x * w, r.size.y * h)
    var c := head.get_center()
    draw_line(root, Vector2(head.end.x - 4.0, c.y), Color8(96, 76, 32), 7.0, true)
    for tip: Vector2 in [Vector2(w * 0.30, h - 14.0), Vector2(w * 0.99, h - 10.0), Vector2(w * 0.86, h - 32.0), Vector2(w * 0.40, h - 2.0)]:
        var side := (tip - root).orthogonal().normalized() * 7.0
        var mid := root.lerp(tip, 0.55)
        var points := PackedVector2Array([root, mid + side, tip, mid - side])
        draw_colored_polygon(points, leaf)
        draw_polyline(points, dark, 1.5, true)
    var radius := minf(head.size.x, head.size.y) * 0.55
    var gape: float = [0.0, 0.0, 0.75, 0.3, 0.65][frame_idx]  # radians each jaw opens
    for jaw: float in [-1.0, 1.0]:  # upper, lower
        var hinge := Vector2(c.x + radius, c.y)
        var points := PackedVector2Array()
        for i in 13:
            var p := c + Vector2.from_angle(PI - jaw * PI * i / 12.0) * radius
            points.append(hinge + (p - hinge).rotated(-jaw * gape * 0.5))
        draw_colored_polygon(points, Color8(196, 22, 18))
        draw_polyline(points, dark, 1.5, true)
        var lip := points[0]
        draw_line(hinge, lip, Color.WHITE, 3.0, true)
        if gape > 0.0:
            for k in 3:
                var at := lip.lerp(hinge, 0.12 + k * 0.22)
                var in_dir := Vector2(0.0, -jaw)
                draw_colored_polygon(PackedVector2Array([at, at + Vector2(5.0, 0.0), at + Vector2(2.5, 0.0) + in_dir * 6.0]), Color.WHITE)
        for spot: Vector2 in [Vector2(-0.35, 0.62), Vector2(0.4, 0.45)]:
            var at_spot := c + Vector2(spot.x, jaw * spot.y) * radius
            draw_circle(hinge + (at_spot - hinge).rotated(-jaw * gape * 0.5), radius * 0.17, Color.WHITE)


## The alien's machine without its art: a glass dome with the big green head in it, on a saucer,
## its two bomb tubes out while it is bombing.
func _draw_alien() -> void:
    var dark := Color8(34, 44, 48)
    if frame_idx >= 3:  # bomb tubes
        for tx: float in [0.30, 0.70]:
            draw_rect(Rect2(w * tx - 4.0, h * 0.86, 8.0, h * 0.14), Color8(120, 134, 140))
            draw_rect(Rect2(w * tx - 4.0, h * 0.86, 8.0, h * 0.14), dark, false, 1.5)
    var dome := PackedVector2Array([Vector2(w * 0.20, h * 0.68), Vector2(w * 0.07, h * 0.16), Vector2(w * 0.18, h * 0.04),
        Vector2(w * 0.50, h * 0.01), Vector2(w * 0.82, h * 0.04), Vector2(w * 0.93, h * 0.16), Vector2(w * 0.80, h * 0.68)])
    draw_colored_polygon(dome, Color(0.7, 0.9, 0.94, 0.75))
    Shot.fill_ellipse(self, Vector2(w * 0.52, h * 0.27), w * 0.30, h * 0.18, Color8(148, 146, 62))
    Shot.fill_ellipse(self, Vector2(w * 0.43, h * 0.45), w * 0.20, h * 0.13, Color8(148, 146, 62))
    draw_rect(Rect2(w * 0.52, h * 0.56, w * 0.18, h * 0.12), Color8(110, 50, 120))
    for ex: float in [0.31, 0.47]:
        draw_circle(Vector2(w * ex, h * 0.40), 4.5, Color.WHITE)
        draw_circle(Vector2(w * ex - 1.5, h * 0.405), 2.0, dark)
        draw_line(Vector2(w * ex - 7.0, h * 0.355), Vector2(w * ex + 7.0, h * 0.385), dark, 2.0)
    draw_polyline(PackedVector2Array([Vector2(w * 0.28, h * 0.49), Vector2(w * 0.34, h * 0.47), Vector2(w * 0.40, h * 0.50),
        Vector2(w * 0.46, h * 0.47), Vector2(w * 0.52, h * 0.49)]), dark, 2.0)
    draw_line(Vector2(w * 0.28, h * 0.68), Vector2(w * 0.23, h * 0.53), dark, 3.0)
    draw_circle(Vector2(w * 0.23, h * 0.53), 6.0, Color8(196, 30, 22))
    dome.append(dome[0])
    draw_polyline(dome, dark, 2.5, true)
    Shot.fill_ellipse(self, Vector2(w * 0.50, h * 0.84), w * 0.34, h * 0.08, Color8(70, 60, 80))
    Shot.fill_ellipse(self, Vector2(w * 0.50, h * 0.81), w * 0.36, h * 0.065, Color8(110, 232, 110))
    Shot.fill_ellipse(self, Vector2(w * 0.50, h * 0.73), w * 0.47, h * 0.085, dark)
    Shot.fill_ellipse(self, Vector2(w * 0.50, h * 0.725), w * 0.44, h * 0.07, Color8(200, 214, 220))


## The spaceman without its art: a big glass helmet over a white suit and its tank, the legs as the
## frame says and the blaster levelled in the frames it shoots from.
func _draw_spaceman() -> void:
    var dark := Color8(26, 34, 44)
    var suit := Color8(222, 222, 226)
    var teal := Color8(36, 78, 104)
    var hip := Vector2(w * 0.55, h * 0.72)
    var feet: Array[Vector2] = [Vector2(w * 0.40, h - 3.0), Vector2(w * 0.72, h - 6.0)]
    if frame_idx >= SPACE_JUMP_FIRST and frame_idx < SPACE_RUN_FIRST:  # legs apart in the air
        feet = [Vector2(w * 0.20, h * 0.86), Vector2(w * 0.88, h * 0.86)]
    elif frame_idx % 4 == 1 or frame_idx % 4 == 3:  # passing stride
        feet = [Vector2(w * 0.52, h - 3.0), Vector2(w * 0.68, h * 0.86)]
    elif frame_idx >= SPACE_RUN_FIRST:
        feet = [Vector2(w * 0.28, h - 5.0), Vector2(w * 0.86, h * 0.84)]
    for foot in feet:
        draw_line(hip, foot, dark, 10.0, true)
        draw_line(hip, foot, suit, 6.0, true)
        draw_rect(Rect2(foot.x - 8.0, foot.y - 3.0, 13.0, 6.0), teal)
    Shot.fill_ellipse(self, Vector2(w * 0.74, h * 0.48), w * 0.13, h * 0.15, teal)  # the tank
    Shot.fill_ellipse(self, Vector2(w * 0.55, h * 0.60), w * 0.18, h * 0.17, dark)
    Shot.fill_ellipse(self, Vector2(w * 0.55, h * 0.60), w * 0.15, h * 0.15, suit)
    draw_circle(Vector2(w * 0.50, h * 0.28), h * 0.27, dark)
    draw_circle(Vector2(w * 0.50, h * 0.28), h * 0.24, Color8(176, 228, 252))
    draw_circle(Vector2(w * 0.40, h * 0.18), h * 0.07, Color8(226, 246, 255))
    var grip := Vector2(w * 0.45, h * 0.62)
    var tip := Vector2(w * 0.38, h * 0.80)  # carried low
    if SPACE_MUZZLES.has(frame_idx):
        tip = SPACE_MUZZLES[frame_idx] * Vector2(w, h)
    elif frame_idx == SPACE_JUMP_FIRST or frame_idx == 0:
        tip = Vector2(w * 0.12, h * 0.55)
    draw_line(grip, tip, dark, 9.0, true)
    draw_line(grip.lerp(tip, 0.35), tip, teal, 5.0, true)


## The space tank without its art: blue tracks, a red hull, its spiked lid (up when the frame says
## so) and the cannon under it.
func _draw_tank() -> void:
    var dark := Color8(20, 18, 32)
    var red := Color8(212, 52, 40)
    var blue := Color8(70, 74, 140)
    var lift: float = [0.0, 0.0, 0.0, 0.1, 0.25, 0.34, 0.34, 0.34, 0.34, 0.34, 0.25, 0.1, 0.0][frame_idx]
    var hull := Rect2(w * 0.28, h * 0.55, w * 0.52, h * 0.34)
    draw_rect(hull, red)
    draw_rect(hull, dark, false, 3.0)
    if lift > 0.1:  # the cannon
        var reach: float = {5: 0.06, 6: 0.14, 7: 0.06, 8: 0.16, 9: 0.15, 10: 0.04}.get(frame_idx, 0.0)
        var mouth := Vector2(w * (0.34 - reach), h * TANK_MUZZLE.y)
        draw_line(Vector2(w * 0.5, mouth.y), mouth, dark, 20.0)
        draw_line(Vector2(w * 0.5, mouth.y), mouth, Color8(60, 130, 240), 13.0)
        draw_circle(mouth, 6.0, dark)
        if frame_idx == TANK_FIRE[1] or frame_idx == TANK_FIRE[2]:
            draw_arc(mouth - Vector2(9.0, 0.0), 14.0, 0.0, TAU, 20, Color8(120, 240, 255), 4.0, true)
    var top := h * (0.40 - lift)
    var lid := PackedVector2Array([Vector2(w * 0.24, top + h * 0.24), Vector2(w * 0.38, top), Vector2(w * 0.70, top), Vector2(w * 0.58, top + h * 0.24)])
    draw_colored_polygon(lid, red)
    lid.append(lid[0])
    draw_polyline(lid, dark, 3.0, true)
    for spot: Vector2 in [Vector2(0.34, 0.14), Vector2(0.52, 0.03), Vector2(0.46, 0.17)]:
        var at := Vector2(w * spot.x, top + h * spot.y)
        draw_colored_polygon(PackedVector2Array([at + Vector2(-13.0, -8.0), at + Vector2(6.0, -4.0), at + Vector2(1.0, 9.0)]), Color8(250, 232, 190))
    for track: Rect2 in [Rect2(w * 0.19, h * 0.74, w * 0.30, h * 0.26), Rect2(w * 0.44, h * 0.66, w * 0.42, h * 0.34)]:
        var r := track.size.y / 2.0
        draw_line(Vector2(track.position.x + r, track.get_center().y), Vector2(track.end.x - r, track.get_center().y), blue, track.size.y)
        for cx: float in [track.position.x + r, track.end.x - r]:
            draw_circle(Vector2(cx, track.get_center().y), r, blue)
            draw_circle(Vector2(cx, track.get_center().y), r * 0.45, dark)


## The octopus without its art: a big red head and curling arms, thrown forward while it attacks.
func _draw_octopus() -> void:
    var dark := Color8(46, 14, 18)
    var skin := Color8(214, 80, 58)
    var attacking := frame_idx < 3
    var spread: float = [0.9, 0.6, 0.75, 0.05, 0.25, 0.6][frame_idx]
    var root := Vector2(w * 0.55, h * 0.37)
    for i in 6:
        var side := i / 5.0 * 2.0 - 1.0  # -1: the arm in front ... 1: the one behind
        var tip := root + Vector2(side * w * (0.1 + 0.34 * spread), h * (0.52 - 0.2 * spread * absf(side)))
        if attacking and i < 3:
            tip = root + Vector2(-w * (0.5 - 0.1 * i), h * (-0.1 + 0.19 * i) + 14.0 * sin(life * 9.0 + i))
        var bend := (root + tip) / 2.0 + Vector2(-side * 16.0, 18.0 * sin(life * 6.0 + i * 1.7))
        var arm := PackedVector2Array()
        for k in 11:
            var t := k / 10.0
            arm.append(root.lerp(bend, t).lerp(bend.lerp(tip, t), t))
        draw_polyline(arm, dark, 17.0, true)
        draw_polyline(arm, skin, 11.0, true)
        for k in range(2, 10, 2):
            draw_circle(arm[k], 3.0, Color8(244, 214, 202))
    draw_circle(Vector2(w * 0.65, h * 0.21), w * 0.19, dark)
    draw_circle(Vector2(w * 0.65, h * 0.21), w * 0.19 - 4.0, skin)
    draw_circle(root, w * 0.11, skin)
    var eye := Vector2(w * 0.47, h * 0.28)
    draw_circle(eye, 14.0, dark)
    draw_circle(eye, 11.0, Color8(244, 236, 232))
    draw_line(eye - Vector2(7.0, 0.0), eye + Vector2(4.0, 0.0), dark, 5.0)


## The piranha without its art: a yellow fish with blue spots, an angry eye and, when it bites, its
## mouth open with teeth above and below.
func _draw_piranha() -> void:
    var dark := Color8(36, 24, 20)
    var yellow := Color8(250, 206, 40)
    var blue := Color8(70, 190, 240)
    var open := frame_idx == 1
    var c := Vector2(w * 0.6, h * 0.42)
    draw_colored_polygon(PackedVector2Array([Vector2(w * 0.82, h * 0.42), Vector2(w * 1.0, h * 0.2), Vector2(w * 0.97, h * 0.42), Vector2(w * 1.0, h * 0.64)]), blue)
    draw_circle(c, w * 0.27, dark)
    draw_circle(c, w * 0.27 - 3.0, yellow)
    for p: Vector3 in [Vector3(0.66, 0.28, 7.0), Vector3(0.77, 0.43, 5.0), Vector3(0.6, 0.5, 4.5)]:
        draw_circle(Vector2(w * p.x, h * p.y), p.z, blue)
    var eye := Vector2(w * 0.5, h * 0.3)
    draw_circle(eye, 8.0, dark)
    draw_circle(eye, 6.0, Color8(244, 244, 240))
    draw_circle(eye + Vector2(-1.5, 1.0), 2.2, dark)
    draw_line(eye + Vector2(-9.0, -7.0), eye + Vector2(8.0, -2.0), dark, 3.0)
    if open:
        var jaw := PackedVector2Array([Vector2(w * 0.42, h * 0.3), Vector2(w * 0.02, h * 0.04), Vector2(w * 0.05, h * 0.92), Vector2(w * 0.5, h * 0.64)])
        draw_colored_polygon(jaw, Color8(120, 24, 40))
        draw_polyline(PackedVector2Array([jaw[0], jaw[1], jaw[2], jaw[3]]), dark, 3.0)
        for i in 4:  # teeth, top and bottom
            var t := i / 3.0
            var top := jaw[1].lerp(jaw[0], t)
            draw_colored_polygon(PackedVector2Array([top, top + Vector2(7.0, 0.0), top + Vector2(2.0, 14.0)]), Color8(250, 244, 220))
            var bottom := jaw[2].lerp(jaw[3], t)
            draw_colored_polygon(PackedVector2Array([bottom, bottom + Vector2(7.0, 0.0), bottom + Vector2(3.0, -14.0)]), Color8(250, 244, 220))
    else:
        draw_line(Vector2(w * 0.4, h * 0.52), Vector2(w * 0.6, h * 0.56), dark, 3.0)
        for i in 4:
            var tx := w * (0.42 + 0.045 * i)
            draw_colored_polygon(PackedVector2Array([Vector2(tx, h * 0.53), Vector2(tx + 6.0, h * 0.54), Vector2(tx + 2.0, h * 0.45)]), Color8(250, 244, 220))


## The foam where a swimmer breaks the surface, and the ripples it leaves behind.
func _draw_wake() -> void:
    var line := SWIM_WATERLINE - y
    draw_line(Vector2(w * 0.02, line), Vector2(w * 0.98, line), Color(WaterHole.FOAM, 0.95 * swim_depth), 3.0)
    for i in 3:
        var u := fposmod(life * 1.6 + i / 3.0, 1.0)
        var from := w * (0.95 + 0.45 * u)
        draw_line(Vector2(from, line - 4.0 * (1.0 - u)), Vector2(from + 11.0, line + 1.0), Color(WaterHole.FOAM, (1.0 - u) * swim_depth), 2.0)


func _draw() -> void:
    if sprite == null:
        if ai == "bite":
            _draw_plant()
        elif ai == "spaceman":
            _draw_spaceman()
        elif ai == "tank":
            _draw_tank()
        elif cfg.get("octopus", false):
            _draw_octopus()
        elif ai == "piranha":
            _draw_piranha()
        elif flies():
            _draw_alien()
    if defeated:
        return
    if holds_rock():  # (behind the sprite: it rests on the fist, which covers its underside)
        var at := GOLEM_HOLD * Vector2(w, h)
        var size := Vector2(EnemyShot.SPECS["rock"]["w"], EnemyShot.SPECS["rock"]["h"])
        draw_set_transform(at - size / 2.0 - Vector2(0.0, 30.0))
        EnemyShot.draw_rock(self, size.x, size.y)
        draw_set_transform(Vector2.ZERO)
    if swim_depth > 0.0:
        _draw_wake()
    var hb := Rect2(hitbox.position.x * w, hitbox.position.y * h, hitbox.size.x * w, hitbox.size.y * h)
    if not is_boss and max_hp > 1 and hp < max_hp:  # little health bar once wounded
        var bw := minf(hb.size.x, 46.0)
        var bx := hb.position.x + (hb.size.x - bw) / 2.0
        var by := hb.position.y - 9.0
        draw_rect(Rect2(bx, by, bw, 5.0), Color(0, 0, 0, 0.6))
        draw_rect(Rect2(bx, by, bw * float(hp) / max_hp, 5.0), Color(0.9, 0.2, 0.2))
