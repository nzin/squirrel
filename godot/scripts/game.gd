class_name Game
extends Node2D
## Main game. A *game* is a series of timed *runs*:
##   run (60 s, harder every time; a boss ends every 3rd run)
##     -> fade -> shop (spend coins) -> fade -> next run ... until you die.
## Coins, weapons and upgrades (Loadout) last for one game only; best score,
## furthest run and the language (Profile) are saved.
## One fixed 60 Hz `frame()` per physics tick, in the same order as the
## original prototype's main loop so the feel is identical.

const MENU_DELAY := 3.0      # seconds of "GAME OVER" before the menu appears
const RUN_SECONDS := 60.0
const BOSS_EVERY := 3        # every 3rd run ends with a boss
const BOSS_AMMO := 18        # acorns topped up to this when the boss arrives
const RUN_BONUS_PER_RUN := 5 # completion bonus = this x run number (coins)
const COMPLETE_DELAY := 1.8  # "RUN COMPLETE" banner time before the fade
const RESPAWN_DELAY := 1.4   # seconds lying down before getting back up (lives left)
const INVULN_TIME := 2.5     # blinking invulnerability after a respawn
const ARMOR_BREAK_GRACE := 1.5  # ...and after the Diver Armor breaks
const SHAKE_TIME := 1.0      # screen shake after an earthquake (real seconds)
const SHAKE_PX := 10.0       # how far the screen is thrown (each way) at full strength
const SHAKE_FADE := 0.3      # it only dies down over the last 30% of the shake
const HURT_GRACE := 1.0      # ...and after a hit the squirrel survives (health points left)
const FLASH_TIME := 0.22     # the white flash at the start of an explosion
const FLASH_STRENGTH := 0.65
const FADE_TIME := 0.45
const ANNOUNCE_TIME := 2.0
## The boss goes down in a string of big explosions: [seconds after the kill, offset from its
## centre as a fraction of its size, blast radius]. The first is bigger than any chestnut.
const BOSS_BLASTS := [[0.0, Vector2(0.0, 0.0), 130.0], [0.25, Vector2(-0.3, -0.15), 90.0],
    [0.45, Vector2(0.3, 0.1), 95.0], [0.65, Vector2(-0.1, 0.25), 90.0], [0.85, Vector2(0.15, -0.25), 110.0]]
const BOSS_VICTORY_TIME := 2.0  # the game keeps running this long after the boss falls, before the run ends

# Matrix Fist timeline (real seconds): the attack starts at second 0 - the squirrel
# dashes out across the whole screen (0-1.5 s) and back (1.5-3 s), punching
# everything on the way (once per leg). Meanwhile the world slows down (0-1 s),
# stays slow, and speeds back up (3-4 s). The whole thing lasts 4 seconds.
const FIST_DURATION := 4.0
const FIST_SLOW := 0.1       # world speed at the bottom of the slow-down
const FIST_DASH_AT := 0.0    # the attack starts immediately
const FIST_TURN_AT := 1.5    # far end reached, dash back
const FIST_BACK_AT := 3.0    # back in place; the world speeds up again until 4 s
const FIST_LEG := FIST_TURN_AT - FIST_DASH_AT
const FIST_REACH := 50.0     # how far in front of the squirrel the fist reaches
const FIST_PAD := 10.0       # extra height above/below the squirrel that still gets hit
const FIST_END_X := Cfg.SCREEN_W - 50.0  # the far end of the dash (screen's right side)
const BOX_COINS := 2
const RAINBOW_COINS := 5
const TREE_COINS := 2        # coins for smashing a tree with the fist (or burning it with a chestnut)

# spawn gaps in scroll-offset units (base .. base + extra)
const BOX_SPAWN_DISTANCE := 1200
const TREE_SPAWN_DISTANCE := 1500
const SKUNK_SPAWN_DISTANCE := 2000
const BEAVER_SPAWN_DISTANCE := 1700
const MOLE_SPAWN_DISTANCE := 1800
const SPACEMAN_SPAWN_DISTANCE := 1800
const TANK_SPAWN_DISTANCE := 2200
const SPACEMAN_WATER_AHEAD := 40.0  # the spaceman takes off this far before a water hole
const CROCO_NO_LEAP_AHEAD := 190.0  # a crocodile doesn't leap with water this close ahead: it swims it
const CROCO_BANK := 22.0            # px from a bank over which a crocodile sinks in (or climbs out)
const BOLT_MAX_SLOPE := 0.6         # radians: how far from level the spaceman's blaster can aim
const BIRD_SPAWN_DISTANCE := 1500
const PTERO_SPAWN_DISTANCE := 2000
const CROCO_SPAWN_DISTANCE := 2300
const BEE_SPAWN_DISTANCE := 1700    # swarms of 3
const RACCOON_SPAWN_DISTANCE := 2600
const OWL_SPAWN_DISTANCE := 2800
const SNAKE_FROM_RUN := 8    # night runs 8-9 (needs its local-only art)
const SNAKE_TO_RUN := 9
const SNAKE_SPAWN_DISTANCE := 2200
const PLANT_SPAWN_DISTANCE := 2400  # carnivorous plants on the floor of the water runs

## The water runs (10-12): the ground has water holes, with wooden platforms (Plank) on two levels.
const WATER_FROM_RUN := 10
const WATER_TO_RUN := 12
const NARWHAL_FIRST := 450         # px swum before the first narwhal of a dive level
const NARWHAL_SPAWN_DISTANCE := 800
const NARWHAL_DEPTHS := Vector2(160.0, 430.0)  # the highest and lowest y they swim in at
const PIRANHA_FIRST := 700         # px swum before the first piranha of 12b (the last dive level)
const PIRANHA_SPAWN_DISTANCE := 1100
const SEA_MECHA_FROM_RUN := 11     # the dive levels with a walker on the sea bed: 11b and 12b
const SEA_MECHA_FIRST := 900       # px swum before the first one
const SEA_MECHA_SPAWN_DISTANCE := 1400
const PULSE_MAX_RISE := 1.2        # radians: how steeply up the walker's gun can fire...
const PULSE_MAX_DIP := 0.2         # ...and how far below level
const SEA_BOSS_START_Y := 200.0    # where the octopus of 12b swims in
const SEA_ACORN_DISTANCE := 800    # px between the rainbow acorns drifting by during its fight
const CHEST_FIRST := 600           # px swum before the first treasure chest on the sea bed
const CHEST_SPAWN_DISTANCE := 3300  # px to the next one (11 s)...
const CHEST_SPAWN_SPREAD := 600     # ...and up to this much more
const ACORNS_PER_CHEST := 12
const CHEST_POPUPS := 5            # acorns seen popping out of a chest
const DIVE_SWIM_Y := 205.0         # where the diver starts in the underwater level: up near the surface
const WATER_RESPAWN_DELAY := 1.9  # the crocodile gets to finish its meal before the squirrel gets back up
const WATER_LEAP := 45.0          # how high a ground opponent jumps to get over a water hole
const DIVER_WADE := 16.0          # how much lower the diver is drawn while it wades across
const TERRAIN_FIRST := 150.0      # scroll offset of a water run's first stretch of terrain
const TERRAIN_LAND_MIN := 380     # solid ground between two stretches: this many px, up to...
const TERRAIN_LAND_MAX := 650
const TERRAIN_CLEARANCE := 170.0  # free ground between a stretch of terrain and a tree, a box or a waiting opponent
## The stretches of terrain: "water" is [x, width], "planks" is [x, length, level] and "plants" is
## [x, level] (a carnivorous plant growing on the platform of that level), x counted from the stretch's
## start. Every one can be crossed; the lake is too wide to jump, so it needs the planks.
const TERRAIN := {
    "puddle": {"water": [[0, 110]], "planks": []},
    "bridge": {"water": [[40, 130]], "planks": [[0, "long", 1]]},
    "stairs": {"water": [[190, 120]], "planks": [[0, "long", 1], [215, "short", 2]]},
    "lake": {"water": [[100, 250]], "planks": [[0, "long", 1], [200, "long", 2]], "plants": [[300, 2]]},
    "garden": {"water": [[250, 100]], "planks": [[0, "long", 1]], "plants": [[100, 1]]},
}
const TERRAIN_ORDER: Array[String] = ["puddle", "garden", "stairs", "lake", "bridge"]  # the first ones of a run; then at random

## The moon runs (13-15, no later cycle): the background is the surface of the moon under a starry
## sky (see Background.set_moon), with no clouds, no trees and no flying animals, under a lighter
## gravity (Cfg.MOON_GRAVITY). The ground opponents and the bosses follow the cycle; the pickups that
## ride clouds elsewhere float above the ground.
const MOON_FROM_RUN := 13
const MOON_TO_RUN := 15
const MOON_PICKUP_Y := 320.0 # top of a pickup floating over the moon: a jump from the ground reaches it

## The content (casts, night mode) goes in cycles of CYCLE_RUNS runs: run 19 is like run 1, run 25
## like run 7 (night). The water and the moon runs come once only (their slots are plain day runs the
## second time round). The difficulty keeps rising with the real run number (armor, speed).
const CYCLE_RUNS := 18

## Which opponents appear in which run of the cycle. The bird is in every run and the pterodactyl in
## every run of the cycle but those of NO_PTERO_RUNS; the others follow this table (index = cycle run - 1). The owl, the bee swarm and the raccoon
## are licensed local-only art: without it (Enemy.is_available) the public opponents of
## RUN_KIND_FALLBACK stand in (never twice in one run).
## Night mode: runs NIGHT_FROM_RUN to NIGHT_TO_RUN are played at night - everything darker (the sky
## most), a torch with an animated flame every so often (see Torch), the HUD text in white.
const NIGHT_FROM_RUN := 7
const NIGHT_TO_RUN := 9
const NIGHT_SKY := Color(0.14, 0.16, 0.32)
const NIGHT_WORLD := Color(0.45, 0.48, 0.7)
const NIGHT_PLAYER := Color(0.7, 0.72, 0.9)
const TORCH_SPACING := 800  # scroll px between two torches (plus up to 400 more)
const PHOENIX_SPAWN_DISTANCE := 2600  # night runs: burning ashes roll in this often (one phoenix at a time)
const NO_PTERO_RUNS := [1, 10]  # run 1, and run 10 which is like it (the water runs have the casts of runs 1-3)
## Runs 7-9 are the night runs: their own ground cast (the phoenix and, from 8, the snake come on top):
## run 7 skunk; runs 8 and 9 beaver only (no skunk, and the mole is gone from run 9). Runs 10-12 are
## the water runs, 13-15 the moon runs (WATER_KIND_SWAP / MOON_KIND_SWAP), 16-18 the owl, bee and raccoon.
const RUN_KINDS := [
    ["skunk"],
    ["skunk", "beaver"],
    ["skunk", "beaver", "mole"],
    ["skunk", "mole", "croco"],
    ["skunk", "mole", "owl"],
    ["skunk", "mole", "croco", "owl"],
    ["skunk"],
    ["beaver"],
    ["beaver"],
    ["skunk"],
    ["skunk", "beaver"],
    ["skunk", "beaver", "mole"],
    ["skunk", "mole", "croco"],
    ["skunk", "mole", "owl"],
    ["skunk", "mole", "croco", "owl"],
    ["skunk", "owl", "raccoon"],
    ["skunk", "owl", "bee"],
    ["skunk", "owl", "bee", "raccoon"],
]
const RUN_KIND_FALLBACK := {"owl": "ptero", "bee": "beaver", "raccoon": "croco"}
const WATER_KIND_SWAP := {"mole": "spaceman", "skunk": "croco"}  # who takes whose place in the water runs
const MOON_KIND_SWAP := {"mole": "spaceman", "skunk": "space_skunk", "croco": "space_tank"}  # ...and on the moon

const LAYERS := ["water", "torches", "trees", "planks", "ground", "air", "lit", "clouds", "front", "rainbow", "boxes", "popups", "player", "shots"]

# --- game state (whole game) ---
var profile := Profile.new()   # saved: best score / run, language
var loadout := Loadout.new()   # this game only: coins, weapons, upgrades
var run := 1
var score := 0
var phase := "run"             # "run" | "run_complete" | "shop"
var paused := false

# --- run state ---
var acorns := Weapons.START_AMMO
var weapon := "acorn"          # equipped weapon id (see Weapons)
var gust_queue: Array[Dictionary] = []  # Acorn Gust: the volleys still to come, {id, wait}
var bees: BeeGuard             # the Bee Protectors circling the squirrel (hidden without any)
var armored := false           # wearing the Diver Armor: no jump, harpoons, armor_hp health points
var run_kinds: Array[String] = []  # the opponents of this run (kinds_for_run)
var health := 1                # health points of the current life (Loadout.max_health() at its start)
var armor_hp := 0              # Weapons.ARMOR_HP at the start of an armored run; at 0 the armor breaks
var run_time := 0.0
var scroll_speed := Cfg.SCROLL_SPEED
var gap_factor := 1.0          # < 1 = enemies spawn closer together
var scroll_offset := 0.0
var boss: Enemy = null
var boss_spawned := false
var boss_blasts_fired := 0     # how many of BOSS_BLASTS have gone off
var boss_down_time := -1.0     # seconds since the boss was defeated (-1 = still standing)
var complete_timer := 0.0
var complete_bonus := 0
var complete_boss := false
var complete_life := false
var announce_text := ""
var announce_timer := 0.0

var next_box := 200.0
var next_tree := 500.0
var shake := 0.0              # seconds of screen shake left (an earthquake: cyclops, rock golem)
var next_torch := 300.0
var next_phoenix := 1500.0
var next_snake := 1200.0
var next_skunk := 1000.0
var next_beaver := 1000.0
var next_mole := 1200.0
var next_spaceman := 1200.0
var next_tank := 1600.0
var next_croco := 1500.0
var next_plant := 900.0
var next_bee := 1400.0
var next_raccoon := 2000.0
var next_owl := 1800.0
var next_bird := 800.0
var next_ptero := 1500.0
var last_box_spawn := -INF
var last_tree_spawn := -INF

var over_started := false
var over_elapsed := 0.0
var invuln_timer := 0.0
var next_life := INF          # scroll offset where this run's 1UP heart shows up
var life_spawned := false

# --- Matrix Fist ---
var fist_active := false
var fist_t := 0.0
var fist_x0 := Squirrel.START_X
var fist_x1 := Squirrel.START_X
var fist_y0 := 0.0
var fist_y1 := 0.0
var fist_dash_started := false
var fist_turned := false      # the return leg has begun
var fist_hit := {}            # instance ids already punched on this leg
var _ghost_tick := 0

# --- menus / transitions ---
var menu_state := "main"       # "main" (game over) | "pause" | "shop" | "controls"
var controls_return := "main"
var menu_selection := 0
var shop_selection := 0
var shop_message := ""
var shop_mood := "idle"        # the dwarf: "idle" | "happy" (after a purchase)
var flash := 0.0               # 1 = just exploded: the screen flashes white, then fades back
var fade := 0.0                # 0 = clear, 1 = black
var fade_dir := 0              # +1 fading out, -1 fading in, 0 idle
var _fade_action := Callable()

# --- world ---
var squirrel: Squirrel
var background: Background
var hud: Hud
var audio: AudioHub
var layers := {}
var _was_jumping := false
var _fist_end_played := false

var shots: Array[Shot] = []
var boxes: Array[Box] = []
var trees: Array[TreeProp] = []
var water: Array[WaterHole] = []   # water runs
var planks: Array[Plank] = []      # ...and their platforms
var next_terrain := TERRAIN_FIRST
var terrain_count := 0             # stretches of terrain spawned in this run
var croc: CrocBite = null          # the squirrel is being eaten (until it respawns)
var water_safe := false            # held up by the water: it was wading (diver) or punching (fist) when it got there
var underwater := false            # in the dive level of a water run (10b-12b), see _enter_underwater
var next_narwhal := 0.0            # scroll_offset at which the next one swims in (dive levels only)
var next_piranha := 0.0            # ...the next piranha (12b only)
var next_sea_mecha := 0.0          # ...and at which the next walker comes along the sea bed
var next_sea_acorn := 0.0          # ...and the next rainbow acorn of the underwater boss fight
var next_chest := 0.0              # ...and the next treasure chest of a dive level
var chests: Array[TreasureChest] = []
var torches: Array[Torch] = []     # night-mode scenery
var enemies: Array[Enemy] = []
var ridden: Enemy = null       # the bird the squirrel is riding (it keeps its place on screen until the next jump)
var enemy_shots: Array[EnemyShot] = []
var ghosts: Array[Ghost] = []
var punch_fx: Array[PunchFx] = []
var popups: Array[PopupAcorn] = []
var clouds: Array[Cloud] = []
var rainbows: Array[RainbowAcorn] = []
var life_pickups: Array[LifePickup] = []


func _ready() -> void:
    randomize()
    profile.load_from_disk()
    _setup_input()
    # The desktop game (exported app, editor, `make run`) starts full screen; the web build is
    # sized by the browser page (a browser only goes full screen on a user gesture).
    if not OS.has_feature("web"):
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

    background = Background.new()
    add_child(background)
    for layer_name: String in LAYERS:
        var n := Node2D.new()
        n.name = layer_name
        add_child(n)
        layers[layer_name] = n

    squirrel = Squirrel.new()
    layers["player"].add_child(squirrel)
    bees = BeeGuard.new()
    layers["player"].add_child(bees)

    hud = Hud.new()
    add_child(hud)

    audio = AudioHub.new()
    audio.music_volume = profile.music_volume
    audio.sfx_volume = profile.sfx_volume
    add_child(audio)

    new_game()


func _setup_input() -> void:
    _add_key_action("jump", KEY_SPACE)
    _add_key_action("throw", KEY_SHIFT)
    _add_key_action("weapon", KEY_Q)
    _add_key_action("chestnut", KEY_D)
    _add_key_action("fist", KEY_F)


func _add_key_action(action: String, keycode: Key) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    var ev := InputEventKey.new()
    ev.physical_keycode = keycode
    InputMap.action_add_event(action, ev)


# ---------------------------------------------------------------- lifecycle

## The run a new game begins at: the START_AT environment variable (a whole number, 1 or more)
## when it is set, else 1. Handy to try a later run or a boss right away.
static func first_run() -> int:
    var raw := OS.get_environment("START_AT").strip_edges()
    return maxi(1, int(raw)) if raw.is_valid_int() else 1


## The health points every life of a new game has: the START_WITH_HEALTH_POINTS environment variable
## (a whole number, 1 or more) when it is set, else Weapons.START_HEALTH. The shop's "More health"
## levels still add to it.
static func first_health() -> int:
    var raw := OS.get_environment("START_WITH_HEALTH_POINTS").strip_edges()
    return int(raw) if raw.is_valid_int() and int(raw) > 0 else Weapons.START_HEALTH


## Does a new game begin wearing the Diver Armor? With START_WITH_ARMOR=1 it does (handy to try a
## dive: START_AT=10 START_WITH_ARMOR=1).
static func first_armor() -> bool:
    return OS.get_environment("START_WITH_ARMOR").strip_edges() == "1"


## Brand new game: no coins, no weapons, no upgrades, run 1 (or START_AT, see first_run).
func new_game() -> void:
    loadout = Loadout.new()
    loadout.base_health = first_health()
    loadout.armor_ready = first_armor()
    run = first_run()
    score = 0
    paused = false
    start_run()


## The kinds of opponent that appear in run `run_number`. `available` (kind -> bool) says which have
## their art; the default is Enemy.is_available.
static func kinds_for_run(run_number: int, available := Callable()) -> Array[String]:
    if not available.is_valid():
        available = Enemy.is_available
    var cycle := Game.cycle_run(run_number)
    var out: Array[String] = ["bird"]
    if not NO_PTERO_RUNS.has(cycle):
        out.append("ptero")
    if Game.is_night(run_number) and available.call("phoenix"):
        out.append("phoenix")  # (no art: no phoenix, nothing stands in for it)
    if cycle >= SNAKE_FROM_RUN and cycle <= SNAKE_TO_RUN and available.call("snake"):
        out.append("snake")
    var table: Array = RUN_KINDS[cycle - 1]
    for entry: String in table:
        var swap: Dictionary = WATER_KIND_SWAP if Game.is_water_run(run_number) else (MOON_KIND_SWAP if Game.is_moon_run(run_number) else {})
        var k: String = swap.get(entry, entry)
        var kind: String = k if available.call(k) else RUN_KIND_FALLBACK.get(k, k)
        if not out.has(kind):
            out.append(kind)
    if Game.is_moon_run(run_number):  # nothing flies up there: no bird, pterodactyl, owl or bee
        if not out.has("space_tank"):  # ...and the space tank is in all of them
            out.append("space_tank")
        return out.filter(func(k: String) -> bool: return not Enemy.KINDS[k]["air"])
    return out


## Where run `run_number` falls in the cycle of CYCLE_RUNS runs (1 to CYCLE_RUNS).
static func cycle_run(run_number: int) -> int:
    return (run_number - 1) % CYCLE_RUNS + 1


static func is_night(run_number: int) -> bool:
    var cycle := Game.cycle_run(run_number)
    return cycle >= NIGHT_FROM_RUN and cycle <= NIGHT_TO_RUN


static func is_water_run(run_number: int) -> bool:
    return run_number >= WATER_FROM_RUN and run_number <= WATER_TO_RUN


static func is_moon_run(run_number: int) -> bool:
    return run_number >= MOON_FROM_RUN and run_number <= MOON_TO_RUN


static func is_boss_run(run_number: int) -> bool:
    return run_number % BOSS_EVERY == 0


## Reset the world for `run` (difficulty scales with the run number).
func start_run() -> void:
    phase = "run"
    paused = false
    run_time = 0.0
    scroll_offset = 0.0
    boss = null
    boss_spawned = false
    boss_down_time = -1.0
    boss_blasts_fired = 0
    underwater = false
    announce_text = ""
    announce_timer = 0.0
    acorns = loadout.acorns_for_next_run()  # kept from the previous run (see Loadout)
    armored = loadout.armor_ready  # worn for this whole run, then spent
    loadout.armor_ready = false
    armor_hp = Weapons.ARMOR_HP if armored else 0
    health = loadout.max_health()  # every run starts with the current life at full health
    weapon = "harpoon" if armored else loadout.equipped
    var d := float(run - 1)
    run_kinds = Game.kinds_for_run(run)
    _apply_night()
    shake = 0.0
    scroll_speed = Cfg.SCROLL_SPEED + 0.25 * minf(d, 8.0)
    # spawns get denser within a group of runs, then ease off for the next group's newcomers
    gap_factor = 1.0 / (1.0 + 0.12 * float((run - 1) % BOSS_EVERY))
    next_box = 200.0
    next_tree = 500.0
    next_torch = 300.0
    next_phoenix = 1500.0
    next_snake = 1200.0
    next_skunk = 1000.0
    next_beaver = 1000.0
    next_mole = 1200.0
    next_spaceman = 1200.0
    next_tank = 1600.0
    next_croco = 1000.0 if Game.is_water_run(run) else 1500.0  # (by the water: the skunk's turn)
    next_plant = 900.0
    next_bee = 1400.0
    next_raccoon = 2000.0
    next_owl = 1800.0
    next_bird = 800.0
    next_ptero = 1500.0
    last_box_spawn = -INF
    last_tree_spawn = -INF
    _end_fist()
    over_started = false
    over_elapsed = 0.0
    menu_state = "main"
    menu_selection = 0
    shop_message = ""

    _clear(shots)
    gust_queue.clear()
    _clear(boxes)
    _clear(trees)
    _clear(water)
    _clear(planks)
    next_terrain = TERRAIN_FIRST
    terrain_count = 0
    _end_croc()
    water_safe = false
    _clear(torches)
    _clear(enemies)
    ridden = null
    _clear(enemy_shots)
    _clear(ghosts)
    _clear(punch_fx)
    _clear(popups)
    _clear(clouds)
    _clear(rainbows)
    _clear(life_pickups)
    _clear(chests)
    invuln_timer = 0.0
    life_spawned = false
    # about every other run hides a 1UP heart on the top cloud row
    next_life = float(randi_range(2500, 7500)) if randf() < 0.5 else INF

    for row_y: float in Game.cloud_rows(run):
        var cx := 0.0
        while cx < Cfg.SCREEN_W + 200:
            var c := _spawn_cloud(cx, row_y)
            cx += c.w + Cfg.CLOUD_SPACING

    squirrel.reset()
    squirrel.set_diver(armored)
    squirrel.set_helmet(Game.is_moon_run(run))
    squirrel.armor_frac = 1.0
    bees.reset()
    _update_bees(0.0)
    Cfg.gravity_scale = Cfg.MOON_GRAVITY if Game.is_moon_run(run) else 1.0
    background.set_moon(Game.is_moon_run(run))
    background.set_underwater(false)
    background.set_scroll(0.0)


func _clear(list: Array) -> void:
    for item: Node in list:
        item.queue_free()
    list.clear()


func _drop(list: Array, item: Node) -> void:
    list.erase(item)
    item.queue_free()


## Called every tick of a live run: the 60 s clock, the boss and the end of the run.
func _advance_run(delta: float) -> void:
    run_time += delta
    if announce_timer > 0.0:
        announce_timer -= delta
    if boss_spawned:
        # once the boss has fallen the countdown must not depend on its node: it drops off screen
        # (and is freed) after about a second, sometimes before the 2 s are up
        if boss_down_time >= 0.0 or (boss != null and boss.defeated):
            # the world keeps going for a moment so the kill can be enjoyed, then the run ends
            boss_down_time = maxf(boss_down_time, 0.0) + delta
            if boss != null:
                _boss_explosions()
            if boss_down_time >= BOSS_VICTORY_TIME:
                _complete_run(true)
    elif run_time >= RUN_SECONDS:
        if is_boss_run(run):
            _spawn_boss()
        else:
            _complete_run(false)


## Fires the boss's death blasts as their time comes (visual only: no damage).
func _boss_explosions() -> void:
    while boss_blasts_fired < BOSS_BLASTS.size() and boss_down_time >= BOSS_BLASTS[boss_blasts_fired][0]:
        var plan: Array = BOSS_BLASTS[boss_blasts_fired]
        var br := boss.rect()
        var at := br.get_center() + Vector2((plan[1] as Vector2).x * br.size.x, (plan[1] as Vector2).y * br.size.y)
        var sh := Shot.create_blast(at, plan[2])
        _add_shot(sh)
        audio.sfx("boom", 0.1)
        if boss_blasts_fired == 0:
            flash = 1.0
        boss_blasts_fired += 1


func _spawn_boss() -> void:
    boss_spawned = true
    var tier := run / BOSS_EVERY - 1
    if underwater:  # 12b has its own boss, the octopus, in mid water
        boss = Enemy.create("boss_octopus", Cfg.SPAWN_X, SEA_BOSS_START_Y)
    else:
        boss = Enemy.create_boss(tier, Cfg.SPAWN_X, 0.0)
        boss.y = Enemy.ALIEN_LOW_Y if boss.flies() else Cfg.SOIL_Y - boss.h
    boss.scale_for_run(run)  # (bosses only learn to enrage from run 4)
    boss.sync()
    layers["front" if boss.flies() or underwater else "ground"].add_child(boss)  # (a flyer passes in front of the clouds)
    enemies.append(boss)
    acorns = maxi(acorns, BOSS_AMMO)
    _clear_terrain_ahead()  # the boss fights on solid ground
    announce_text = Lang.t("WARNING: BOSS!")
    announce_timer = ANNOUNCE_TIME
    audio.sfx("boss_roar", 0.0)


func _complete_run(boss_defeated: bool) -> void:
    _end_fist()
    loadout.carried_acorns = acorns  # the acorns you have now are the ones you start the next run with
    phase = "run_complete"
    complete_timer = 0.0
    complete_boss = boss_defeated
    complete_bonus = RUN_BONUS_PER_RUN * run
    loadout.add_coins(complete_bonus)
    complete_life = boss_defeated and loadout.add_life()  # beating a boss earns a life
    profile.record_game(score, run)
    audio.sfx("boss_defeated" if boss_defeated else "run_complete", 0.0)


func _enter_shop() -> void:
    phase = "shop"
    menu_state = "shop"
    shop_selection = _shop_step(_shop_rows(), -1, 1)  # the first row the player can pay
    shop_mood = "idle"
    shop_message = Lang.t("Welcome! Take a look at my wares.")
    audio.sfx("shop_bell", 0.0)
    audio.speak(shop_message)


func _begin_next_run() -> void:
    run += 1
    start_run()


## Fade to black, run `action` while the screen is black, then fade back in.
func start_fade(action: Callable) -> void:
    if fade_dir != 0:
        return
    audio.sfx("fade", 0.0)
    fade_dir = 1
    _fade_action = action


func _update_fade(delta: float) -> void:
    if fade_dir == 0:
        return
    fade = clampf(fade + fade_dir * delta / FADE_TIME, 0.0, 1.0)
    if fade_dir > 0 and fade >= 1.0:
        var action := _fade_action
        _fade_action = Callable()
        if action.is_valid():
            action.call()
        fade_dir = -1
    elif fade_dir < 0 and fade <= 0.0:
        fade_dir = 0


# ---------------------------------------------------------------- input

## Landing on a bird makes it carry the squirrel (facing right, flying as fast as the world scrolls) until the
## squirrel jumps (or falls, or the bird is shot); then the bird turns back and flies on.
func _update_ride(ghosted: bool) -> void:
    if ridden != null and (ghosted or squirrel.game_over or not ridden.hittable() \
            or squirrel.velocity_y != 0.0 or not squirrel.stands_on([ridden])):
        ridden.set_ridden(false)
        ridden = null
    if ridden != null or ghosted or squirrel.game_over or squirrel.velocity_y != 0.0:
        return
    for e: Enemy in enemies:
        if e.kind == "bird" and e.hittable() and squirrel.stands_on([e]):
            ridden = e
            e.set_ridden(true)
            return


## One-way platforms the squirrel can stand on: clouds, tree tops and live
## opponents (a defeated enemy or a mole underground is not solid).
func _platforms() -> Array:
    var p: Array = []
    p.append_array(clouds)
    p.append_array(planks)
    p.append_array(trees)
    for e in enemies:
        if e.hittable() and e.kind != "plant":  # (nobody stands on a pair of jaws)
            p.append(e)
    return p


func do_jump() -> void:
    if squirrel.swimming:  # underwater the jump key is a swimming stroke
        squirrel.stroke()
        audio.sfx("jump")
        return
    if armored:  # the diver armor is too heavy to jump in
        return
    var before := squirrel.velocity_y
    squirrel.jump(boxes, _platforms())
    if squirrel.velocity_y < before:
        audio.sfx("jump")


## The throw key. With the Acorn Gust an acorn throw is followed by more volleys (see _update_gust).
func do_throw() -> void:
    var id := weapon
    if Weapons.DEFS[id].has("stock"):
        id = "acorn"  # consumables (the exploding chestnut) have their own key, D
    if _throw_volley(id) and loadout.gusts(id):
        for i in range(1, Weapons.GUST_VOLLEYS):
            gust_queue.append({"id": id, "wait": i * Weapons.GUST_GAP})


## Throw the weapon `id` once (a plain acorn when short of ammo for it). False without any ammo.
func _throw_volley(id: String) -> bool:
    var cost: int = Weapons.DEFS[id]["ammo"]
    if acorns < cost:
        # not enough ammo for the fancy weapon: fall back to a plain acorn
        id = "acorn"
        cost = 1
        if acorns < cost:
            return false
    acorns -= cost
    audio.sfx("throw_" + id)
    var sx := squirrel.muzzle_x()
    var sy := squirrel.muzzle_y()
    match id:
        "spread":
            for dy: float in [-2.5, 0.0, 2.5]:
                _add_shot(Shot.create("acorn", sx, sy, dy))
        _:
            _add_shot(Shot.create(id, sx, sy))
    return true


## Acorn Gust: throw the volleys still to come as their time arrives (game time, so they slow down
## with the world). Whatever knocks the squirrel out cuts the gust short.
func _update_gust(gd: float) -> void:
    if squirrel.game_over:
        gust_queue.clear()
        return
    var later: Array[Dictionary] = []
    for volley in gust_queue:
        volley["wait"] -= gd
        if volley["wait"] > 0.001:
            later.append(volley)
        else:
            _throw_volley(volley["id"])
    gust_queue = later


## D: throw one exploding chestnut from the stock (no acorn is spent). False when there is none.
func throw_chestnut() -> bool:
    if loadout.stock_left("chestnut") <= 0 or squirrel.game_over or phase != "run" or paused:
        return false
    loadout.stock["chestnut"] = loadout.stock_left("chestnut") - 1
    audio.sfx("throw_chestnut")
    _add_shot(Shot.create("chestnut", squirrel.muzzle_x(), squirrel.muzzle_y()))
    return true


func _add_shot(s: Shot) -> void:
    layers["shots"].add_child(s)
    shots.append(s)


## Switch to the next owned weapon (Q).
func cycle_weapon() -> void:
    if armored:  # the armor's harpoon gun is the only weapon this run
        return
    var owned: Array[String] = []
    for id in Weapons.ORDER:
        if loadout.owns(id) and not Weapons.DEFS[id].has("stock"):  # consumables have their own key
            owned.append(id)
    weapon = owned[(owned.find(weapon) + 1) % owned.size()]
    loadout.equip(weapon)


func _input(event: InputEvent) -> void:
    if event is InputEventKey and (event.is_echo() or not event.is_pressed()):
        return
    if fade_dir != 0:
        return  # ignore keys while the screen is fading
    if paused or phase == "shop":
        _menu_input(event)
    elif phase == "run":
        if squirrel.game_over:
            if loadout.lives <= 0 and over_elapsed >= MENU_DELAY:
                _menu_input(event)
        elif event.is_action_pressed("ui_cancel"):
            pause()
        elif fist_active:
            pass  # the Matrix Fist sequence has taken over the controls
        elif event.is_action_pressed("jump"):
            do_jump()
        elif event.is_action_pressed("throw"):
            do_throw()
        elif event.is_action_pressed("weapon"):
            cycle_weapon()
        elif event.is_action_pressed("chestnut"):
            throw_chestnut()
        elif event.is_action_pressed("fist"):
            use_fist()


func pause() -> void:
    if phase != "run" or squirrel.game_over:
        return
    audio.sfx("pause", 0.0)
    paused = true
    menu_state = "pause"
    menu_selection = 0


func resume() -> void:
    audio.sfx("ui_back", 0.0)
    paused = false
    menu_state = "main"


## Entries of the pause / game-over menus: [{id, text}].
func menu_items() -> Array[Dictionary]:
    var items: Array[Dictionary] = []
    if menu_state == "pause":
        items.append({"id": "continue", "text": Lang.t("Continue")})
    items.append({"id": "restart", "text": Lang.t("Restart")})
    items.append({"id": "language", "text": Lang.t("Language: %s", [Lang.native_name()])})
    items.append({"id": "music", "text": Lang.t("Music: %d%%", [roundi(profile.music_volume * 100.0)])})
    items.append({"id": "sfx", "text": Lang.t("Effects: %d%%", [roundi(profile.sfx_volume * 100.0)])})
    items.append({"id": "controls", "text": Lang.t("Show Controls")})
    if not OS.has_feature("web"):  # no "quit" in a browser tab
        items.append({"id": "quit", "text": Lang.t("Quit")})
    return items


func toggle_language() -> void:
    profile.set_language(Lang.next_language())


## Change a volume slider by `step` (wraps to 0 after 100 when `wrap`); previews the new level.
func change_volume(which: String, step: float, wrap := false) -> void:
    var v: float = profile.music_volume if which == "music" else profile.sfx_volume
    v = snappedf(v + step, 0.1)
    if v > 1.0001:
        v = 0.0 if wrap else 1.0
    v = clampf(v, 0.0, 1.0)
    if which == "music":
        profile.set_music_volume(v)
        audio.set_music_volume(v)
    else:
        profile.set_sfx_volume(v)
        audio.set_sfx_volume(v)
        audio.sfx("coin", 0.0)


## What the shopkeeper is saying (the same text the speech bubble shows).
func _shop_line(rows: Array[Dictionary]) -> String:
    if shop_message != "":
        return shop_message
    var detail: String = rows[shop_selection]["detail"]
    return detail if detail != "" else Lang.t("Ready for the next run?")


func _shop_rows() -> Array[Dictionary]:
    return Shop.rows(loadout, run + 1, is_boss_run(run + 1))


## Index of the next enabled shop row after `from` in direction `dir` (+1 / -1), wrapping.
## Rows the player cannot pay are skipped; the "start run" row is always enabled.
static func _shop_step(rows: Array[Dictionary], from: int, dir: int) -> int:
    var n := rows.size()
    var i := from
    for _k in n:
        i = posmod(i + dir, n)
        if rows[i]["enabled"]:
            return i
    return from


func _menu_input(event: InputEvent) -> void:
    match menu_state:
        "main", "pause":
            var items := menu_items()
            var id: String = items[menu_selection]["id"]
            if event.is_action_pressed("ui_up"):
                menu_selection = (menu_selection + items.size() - 1) % items.size()
                audio.sfx("ui_move", 0.0)
            elif event.is_action_pressed("ui_down"):
                menu_selection = (menu_selection + 1) % items.size()
                audio.sfx("ui_move", 0.0)
            elif id == "language" and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
                toggle_language()
                audio.sfx("ui_select", 0.0)
            elif (id == "music" or id == "sfx") and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
                change_volume(id, 0.1 if event.is_action_pressed("ui_right") else -0.1)
            elif event.is_action_pressed("ui_accept"):
                audio.sfx("ui_select", 0.0)
                match id:
                    "continue":
                        resume()
                    "restart":
                        start_fade(new_game)
                    "language":
                        toggle_language()
                    "music", "sfx":
                        change_volume(id, 0.1, true)
                    "controls":
                        controls_return = menu_state
                        menu_state = "controls"
                    "quit":
                        get_tree().quit()
            elif event.is_action_pressed("ui_cancel") and menu_state == "pause":
                resume()
        "shop":
            var rows := _shop_rows()
            if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
                shop_selection = _shop_step(rows, shop_selection, -1 if event.is_action_pressed("ui_up") else 1)
                shop_message = ""
                shop_mood = "idle"
                audio.sfx("ui_move", 0.0)
                audio.speak(_shop_line(rows))
            elif event.is_action_pressed("ui_accept"):
                var row_id: String = rows[shop_selection]["id"]
                if row_id == Shop.NEXT_RUN_ROW:
                    audio.sfx("ui_select", 0.0)
                    start_fade(_begin_next_run)
                else:
                    var coins_before := loadout.coins
                    var equipped_before := loadout.equipped
                    shop_message = Shop.activate(loadout, row_id)
                    shop_mood = "happy" if loadout.coins < coins_before else "idle"  # he likes being paid
                    if loadout.coins < coins_before:
                        audio.sfx("buy", 0.0)
                        audio.sfx("dwarf_laugh", 0.0)
                    elif loadout.equipped != equipped_before:
                        audio.sfx("ui_select", 0.0)
                    else:
                        audio.sfx("no_money", 0.0)
                    audio.speak(shop_message)
                    var after := _shop_rows()
                    if not after[shop_selection]["enabled"]:  # the purchase left too few coins for this row
                        shop_selection = _shop_step(after, shop_selection, 1)
        _:
            if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
                audio.sfx("ui_back", 0.0)
                menu_state = controls_return


# ---------------------------------------------------------------- Matrix Fist

## World speed during the sequence: eases down in 0-1 s, holds, eases back in 3-4 s.
static func fist_time_scale(t: float) -> float:
    if t < 1.0:
        return lerpf(1.0, FIST_SLOW, smoothstep(0.0, 1.0, t))
    if t < FIST_BACK_AT:
        return FIST_SLOW
    if t < FIST_DURATION:
        return lerpf(FIST_SLOW, 1.0, smoothstep(0.0, 1.0, t - FIST_BACK_AT))
    return 1.0


## Press F: spend one charge and start the slow-motion punch. False if it can't start.
func use_fist() -> bool:
    if fist_active or loadout.fists <= 0 or phase != "run" or paused or squirrel.game_over or underwater:
        return false
    loadout.fists -= 1
    fist_active = true
    fist_t = 0.0
    fist_x0 = squirrel.x
    fist_dash_started = false
    fist_turned = false
    _fist_end_played = false
    fist_hit.clear()
    audio.sfx("fist_start", 0.0)
    audio.sfx("fist_dash", 0.0)
    return true


func _end_fist() -> void:
    if fist_active and squirrel != null:
        squirrel.x = fist_x0
        squirrel.prev_x = fist_x0
        squirrel.sync()
    fist_active = false
    fist_t = 0.0
    Cfg.time_scale = 1.0


func _update_fist_clock(delta: float) -> void:
    if not fist_active:
        Cfg.time_scale = 1.0
        return
    if fist_t < FIST_BACK_AT and fist_t + delta >= FIST_BACK_AT and not _fist_end_played:
        _fist_end_played = true
        audio.sfx("fist_end", 0.0)  # the world winds back up
    fist_t += delta  # real time: the sequence always lasts 4 s whatever the slow-mo
    if fist_t >= FIST_DURATION:
        _end_fist()
        return
    Cfg.time_scale = fist_time_scale(fist_t)


## True during the dash out and back (0-3 s): invulnerable and intangible.
func _fist_ghosted() -> bool:
    return fist_active and fist_t >= FIST_DASH_AT and fist_t < FIST_BACK_AT


## Move the squirrel along the dash: out across the screen (0-1.5 s) and back
## (1.5-3 s), punching everything on the way. It flies level with the nearest
## target (never above it) and returns to where it was.
func _apply_fist_motion() -> void:
    if not fist_active or squirrel.game_over or fist_t < FIST_DASH_AT:
        return
    if not fist_dash_started:
        fist_dash_started = true
        fist_y0 = squirrel.y
        _choose_dash_height()
    var prev_x := squirrel.x
    if fist_t < FIST_TURN_AT:
        var u := 1.0 - pow(1.0 - (fist_t - FIST_DASH_AT) / FIST_LEG, 3.0)  # fast start, ease out
        squirrel.x = lerpf(fist_x0, fist_x1, u)
        # reach the target height in the first quarter, so the whole run is level
        squirrel.y = lerpf(fist_y0, fist_y1, smoothstep(0.0, 1.0, (fist_t - FIST_DASH_AT) / (FIST_LEG * 0.25)))
        _spawn_ghost()
    elif fist_t < FIST_BACK_AT:
        if not fist_turned:  # turnaround: everything may be hit again on the way back
            fist_turned = true
            fist_hit.clear()
            audio.sfx("fist_turn", 0.0)
            audio.sfx("fist_dash", 0.0, -3.0)
            _spawn_fx(Vector2(squirrel.x + squirrel.w, squirrel.y + squirrel.h / 2.0))
        var u2 := smoothstep(0.0, 1.0, (fist_t - FIST_TURN_AT) / FIST_LEG)
        squirrel.x = lerpf(fist_x1, fist_x0, u2)
        # ...and only come back down/up in the last quarter of the return leg
        squirrel.y = lerpf(fist_y1, fist_y0, smoothstep(0.0, 1.0, ((fist_t - FIST_TURN_AT) / FIST_LEG - 0.75) / 0.25))
        _spawn_ghost()
    else:
        squirrel.x = fist_x0
        squirrel.y = fist_y0
    _fist_strike(prev_x)
    squirrel.velocity_y = 0.0
    squirrel.prev_x = squirrel.x
    squirrel.prev_y = squirrel.y
    squirrel.sync()


## The dash always runs to the far side of the screen; the height follows the
## nearest enemy or tree ahead (ground level, or a flyer's height).
func _choose_dash_height() -> void:
    fist_x1 = maxf(fist_x0 + 40.0, FIST_END_X - squirrel.w)
    fist_y1 = fist_y0
    var best: Entity = null
    var best_left := INF
    var candidates: Array = []
    candidates.append_array(trees)
    for e: Enemy in enemies:
        if e.hittable():
            candidates.append(e)
    for c: Entity in candidates:
        var left := c.rect().position.x
        if c.active and left > squirrel.x + squirrel.w and left < Cfg.SCREEN_W - 10.0 and left < best_left:
            best = c
            best_left = left
    if best == null:
        return
    if best is Enemy and (best as Enemy).air:
        fist_y1 = clampf(best.rect().get_center().y - squirrel.h / 2.0, 40.0, squirrel.ground_y)
    else:
        fist_y1 = squirrel.ground_y


## Punch everything the squirrel swept through since last tick (each thing once
## per leg): enemies take 3 damage, trees are smashed and
## enemy projectiles are destroyed.
func _fist_strike(prev_x: float) -> void:
    var cur_x := squirrel.x
    var going_right := cur_x >= prev_x
    var left := minf(prev_x, cur_x) - (0.0 if going_right else FIST_REACH)
    var width := absf(cur_x - prev_x) + squirrel.w + FIST_REACH
    var sweep := Rect2(left, squirrel.y - FIST_PAD, width, squirrel.h + 2.0 * FIST_PAD)
    for e: Enemy in enemies:
        if e.hittable() and not fist_hit.has(e.get_instance_id()) and e.rect().intersects(sweep):
            fist_hit[e.get_instance_id()] = true
            audio.sfx("fist_hit", 0.08)
            _damage_enemy(e, Weapons.FIST_DAMAGE)
            _spawn_fx(e.rect().get_center())
    for t: TreeProp in trees:
        if t.active and not fist_hit.has(t.get_instance_id()) and t.rect().intersects(sweep):
            fist_hit[t.get_instance_id()] = true
            t.active = false
            loadout.add_coins(TREE_COINS)
            audio.sfx("smash")
            _spawn_fx(t.rect().get_center())
    for es: EnemyShot in enemy_shots:
        if es.active and es.rect().intersects(sweep):
            es.active = false


func _spawn_fx(at: Vector2) -> void:
    var fx := PunchFx.new()
    fx.position = at
    layers["shots"].add_child(fx)
    punch_fx.append(fx)


func _spawn_ghost() -> void:
    _ghost_tick += 1
    if _ghost_tick % 2 != 0:
        return
    var area := squirrel.plain_area()
    var g := Ghost.create(squirrel.plain_texture(), squirrel.x + area.position.x, squirrel.y + area.position.y, area.size.x, area.size.y)
    layers["player"].add_child(g)
    layers["player"].move_child(g, 0)  # behind the squirrel
    ghosts.append(g)


## Fade trails and impact effects in real time (not slow-motion time).
func _tick_fx(real_delta: float) -> void:
    if croc != null:
        croc.tick(real_delta)
        if croc.take_chomp():
            audio.sfx("smash")
    if invuln_timer > 0.0:  # blink while invulnerable after a respawn
        invuln_timer = maxf(0.0, invuln_timer - real_delta)
        squirrel.sprite.modulate.a = 0.35 if int(invuln_timer * 10.0) % 2 == 0 and invuln_timer > 0.0 else 1.0
    elif squirrel.sprite != null:
        squirrel.sprite.modulate.a = 1.0
    for g: Ghost in ghosts.duplicate():
        if not g.tick(real_delta):
            ghosts.erase(g)
            g.queue_free()
    for f: PunchFx in punch_fx.duplicate():
        if not f.tick(real_delta):
            punch_fx.erase(f)
            f.queue_free()


# ---------------------------------------------------------------- frame

func _physics_process(delta: float) -> void:
    frame(delta)


## Which music should be playing right now ("" = silence).
func _music_track() -> String:
    if phase == "shop":
        return "shop"
    if phase == "run_complete":
        return ""  # the fanfare plays instead
    if squirrel.game_over and loadout.lives <= 0:
        return ""  # game over: the sting, then silence
    if boss_spawned:
        return "boss"
    return "run_a" if run <= 2 else ("run_b" if run <= 5 else "run_c")


func _update_audio() -> void:
    audio.play_music(_music_track())
    audio.set_world_speed(Cfg.time_scale)  # slow motion slows the music too
    audio.set_muffled(paused)


## The screen shakes while `shake` runs: every layer and the background are nudged at random.
func _update_shake(real_delta: float) -> void:
    shake = maxf(0.0, shake - real_delta)
    var off := Vector2.ZERO
    if shake > 0.0:
        off = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * SHAKE_PX * minf(1.0, shake / (SHAKE_TIME * SHAKE_FADE))
    background.position = off
    for layer_name: String in LAYERS:
        layers[layer_name].position = off


func frame(delta: float) -> void:
    _update_fade(delta)
    _update_shake(delta)
    flash = maxf(0.0, flash - delta / FLASH_TIME)  # real time, so it is as brief in slow motion
    _update_audio()
    # frozen: paused, between runs, or while the screen is fading in/out
    if paused or phase != "run" or fade_dir != 0:
        if phase == "run_complete" and fade_dir == 0:
            complete_timer += delta
            if complete_timer >= COMPLETE_DELAY:
                start_fade(_enter_shop)
        hud.refresh(_hud_state())
        return

    _update_fist_clock(delta)
    var ts := Cfg.time_scale      # 1 normally, ~0.1 during the Matrix slow-motion
    var gd := delta * ts          # "game time" delta
    var sp := scroll_speed * ts   # scroll this tick
    _tick_fx(delta)

    if not squirrel.game_over:
        scroll_offset += sp
    if not squirrel.game_over and underwater:  # nothing of the land comes along down there
        _spawn_sea_creatures()
    elif not squirrel.game_over:
        _spawn_terrain()
        _spawn_plants()
        _spawn_boxes()
        _spawn_trees()
        _spawn_torches()
        _spawn_phoenix()
        _spawn_ground_enemies()
        _spawn_birds()
        _spawn_flyers()

    # while dashing the squirrel is a ghost: it passes through boxes, trees and
    # enemies (only the ground and the clouds still hold it)
    var ghosted := _fist_ghosted()
    if croc == null:  # (in the crocodile's hands it goes where the crocodile says)
        var solid: Array = []
        solid.append_array(clouds)
        solid.append_array(planks)
        squirrel.update([] if ghosted else boxes, solid if ghosted else _platforms())
    _update_ride(ghosted)
    if _was_jumping and not squirrel.is_jumping and not squirrel.game_over:
        audio.sfx("land")
    _was_jumping = squirrel.is_jumping
    _apply_fist_motion()
    if (invuln_timer > 0.0 or armored) and squirrel.game_over and croc == null:
        squirrel.game_over = false  # blinking after a respawn: boxes can't kill either
    elif squirrel.game_over and not over_started:
        squirrel.game_over = false  # (the box's side-hit) it costs a health point like any other hit
        _hurt()
    _begin_game_over_if_needed()
    _check_water()
    _update_gust(gd)

    var on_cloud := squirrel.velocity_y >= 0.0 and squirrel.stands_on(clouds)
    if not squirrel.game_over:
        if not underwater:
            _spawn_rainbow()
            _spawn_life_pickup()
            _spawn_ptero(on_cloud)
        _update_shots()

    # world objects only move while alive; dead ones are still pruned
    var live := not squirrel.game_over
    for t: TreeProp in trees.duplicate():
        if live:
            t.update(sp)
        if not t.active:
            _drop(trees, t)
    for wh: WaterHole in water.duplicate():
        if live:
            wh.update(sp, gd)
        if not wh.active:
            _drop(water, wh)
    for pl: Plank in planks.duplicate():
        if live:
            pl.update(sp)
        if not pl.active:
            _drop(planks, pl)
    for tc: Torch in torches.duplicate():
        if live:
            tc.update(sp, gd)
        if not tc.active:
            _drop(torches, tc)
    for e: Enemy in enemies.duplicate():
        if live:
            var old_x := e.x
            e.update(sp, gd, squirrel.rect())
            _leap_water(e)
            if e == ridden:  # the rider goes where the bird goes
                squirrel.x += e.x - old_x
                squirrel.y = e.rect().position.y - squirrel.h
                squirrel.sync()
            var fired := e.take_shot()
            if fired != "":
                _fire_enemy_shot(e, fired)
            var cue := e.take_sound()
            if cue != "" and e.x < Cfg.SCREEN_W:
                audio.sfx(cue)
        if not e.active:
            _drop(enemies, e)
    for es: EnemyShot in enemy_shots.duplicate():
        if live:
            es.update(gd)
        if not es.active:
            if (es.kind == "nut" or es.kind == "virus") and es.y + es.h >= Cfg.SOIL_Y:
                audio.sfx("splat")
            elif es.landed:
                _bomb_lands(es)
            _drop(enemy_shots, es)
    for c: Cloud in clouds.duplicate():
        if live:
            c.update(sp)
        if not c.active:
            _drop(clouds, c)
    for r: RainbowAcorn in rainbows.duplicate():
        if live:
            r.update(sp, gd)
        if not r.active:
            _drop(rainbows, r)
    for lp: LifePickup in life_pickups.duplicate():
        if live:
            lp.update(sp, gd)
        if not lp.active:
            _drop(life_pickups, lp)
    for t: TreasureChest in chests.duplicate():
        if live:
            t.update(sp, gd)
        if not t.active:
            _drop(chests, t)
    _maintain_clouds()

    _update_bees(gd)  # before the hazards: a bee may fell an opponent in time
    if live:
        _check_hazards()
    _update_boxes(live)
    for p: PopupAcorn in popups.duplicate():
        if live:
            p.update(sp, gd)
        if not p.active:
            _drop(popups, p)

    background.set_scroll(scroll_offset)
    if squirrel.game_over:
        over_elapsed += delta
        if loadout.lives > 0 and over_elapsed >= (RESPAWN_DELAY if croc == null else WATER_RESPAWN_DELAY):
            _respawn()
    else:
        _advance_run(gd)
    hud.refresh(_hud_state())


## The squirrel just died: lose a life. With lives left it gets back up after a
## moment (see _respawn); with none left the game is over.
func _begin_game_over_if_needed() -> void:
    if squirrel.game_over and not over_started:
        over_started = true
        over_elapsed = 0.0
        _end_fist()
        loadout.lives = maxi(0, loadout.lives - 1)
        if loadout.lives <= 0:
            profile.record_game(score, run)
            audio.sfx("game_over", 0.0)
        else:
            audio.sfx("life_lost")


func _respawn() -> void:
    audio.sfx("respawn")
    gust_queue.clear()
    _end_croc()
    for wh: WaterHole in water.duplicate():  # back on dry land
        if wh.x < 420.0:
            _drop(water, wh)
    squirrel.reset()
    if underwater:  # a new life goes on down there
        _start_swimming()
    over_started = false
    over_elapsed = 0.0
    health = loadout.max_health()  # a new life starts at full health
    invuln_timer = INVULN_TIME
    # clear the way so the squirrel doesn't respawn into the thing that killed it
    for t: TreeProp in trees:
        if t.rect().position.x < 420.0:
            t.active = false
    for e: Enemy in enemies:
        if e.rect().position.x < 420.0 and not e.is_boss:
            e.active = false
    for b: Box in boxes:
        if b.x < 300.0:
            b.active = false
    _clear(enemy_shots)


## The cloud rows of run `run_number`, highest first. The water runs have a single one, which their
## level 2 platforms lead up to. The moon runs have none.
static func cloud_rows(run_number: int) -> Array:
    if Game.is_moon_run(run_number):
        return []
    return [Cfg.WATER_CLOUD_ROW] if Game.is_water_run(run_number) else Cfg.CLOUD_ROWS


## The 1UP heart rides in on the top cloud row (on the moon it floats above the ground).
func _spawn_life_pickup() -> void:
    if life_spawned or scroll_offset < next_life:
        return
    var at: Vector2
    if Game.is_moon_run(run):
        if not _moon_spot_free(rainbows):
            return
        at = Vector2(Cfg.SPAWN_X, MOON_PICKUP_Y)
    else:
        var candidates: Array[Cloud] = []
        for c in clouds:
            if c.active and c.y == Game.cloud_rows(run)[0] and c.x >= Cfg.SCREEN_W and not _cloud_holds(c, rainbows):
                candidates.append(c)
        if candidates.is_empty():
            return
        var c: Cloud = candidates[randi() % candidates.size()]
        at = Vector2(c.x + int(c.w / 2.0) - 17.0, c.y - 40.0)
    var lp := LifePickup.new()
    lp.place_on(at.x, at.y)
    layers["rainbow"].add_child(lp)
    life_pickups.append(lp)
    life_spawned = true


## +1 life, or coins when already at the maximum.
func _gain_life() -> void:
    if not loadout.add_life():
        loadout.add_coins(10)


func _hud_state() -> Dictionary:
    var weapon_def: Dictionary = Weapons.DEFS[weapon]
    var gusting := not armored and loadout.gusts(weapon)
    var dead := phase == "run" and squirrel.game_over and loadout.lives <= 0  # out of lives
    var show_menu := paused or phase == "shop" or (dead and over_elapsed >= MENU_DELAY)
    var banner_text := ""
    var banner_color := Color.RED
    if phase == "run_complete":
        var title := Lang.t("BOSS DEFEATED!") if complete_boss else Lang.t("RUN %db COMPLETE" if underwater else "RUN %d COMPLETE", [run])
        banner_text = "%s\n%s" % [title, Lang.t("+%d coins", [complete_bonus])]
        if complete_life:
            banner_text += "\n" + Lang.t("+1 life")
        banner_color = Color(1.0, 0.85, 0.2)
    elif dead:
        banner_text = Lang.t("GAME OVER")
    elif announce_timer > 0.0:
        banner_text = announce_text
    var boss_alive := boss != null and not boss.defeated and boss.active
    return {
        "score": score, "acorns": acorns, "coins": loadout.coins, "best": profile.best_score,
        "weapon": weapon_def["name"], "weapon_ammo": weapon_def["ammo"] * (Weapons.GUST_VOLLEYS if gusting else 1),
        "gust": gusting, "bees": loadout.bees_alive(), "bee_life": loadout.bee_life_text(), "chestnuts": loadout.stock_left("chestnut"),
        "run": run, "in_run": phase == "run",
        "fists": loadout.fists, "lives": loadout.lives, "armored": armored, "armor_hp": armor_hp, "night": Game.is_night(run), "moon": Game.is_moon_run(run), "underwater": underwater,
        "health": health, "max_health": loadout.max_health(),
        "matrix": clampf((1.0 - Cfg.time_scale) / (1.0 - FIST_SLOW), 0.0, 1.0),
        "time_left": maxf(0.0, RUN_SECONDS - run_time), "progress": run_time / RUN_SECONDS,
        "is_boss_run": is_boss_run(run),
        "boss_hp": boss.hp if boss_alive else 0, "boss_max": boss.max_hp if boss != null else 0,
        "banner_text": banner_text, "banner_color": banner_color,
        "show_menu": show_menu, "fade": fade, "flash": flash * FLASH_STRENGTH,
        "menu_state": menu_state, "selection": menu_selection,
        "menu_items": menu_items().map(func(i: Dictionary) -> String: return i["text"]),
        "shop_rows": _shop_rows() if phase == "shop" else [], "shop_selection": shop_selection,
        "shop_message": shop_message, "shop_mood": shop_mood,
    }


# ---------------------------------------------------------------- spawning

func _spawn_cloud(px: float, py: float) -> Cloud:
    var c := Cloud.new()
    c.setup(px, py)
    layers["clouds"].add_child(c)
    clouds.append(c)
    return c


## Is one of the pickups in `things` riding on cloud `c`? (With one row, they must not stack.)
func _cloud_holds(c: Cloud, things: Array) -> bool:
    return things.any(func(p: Entity) -> bool: return p.active and p.x + p.w > c.x and p.x < c.x + c.w and p.y < c.y and p.y > c.y - 60.0)


## Keep the cloud rows full to the right of the screen.
func _maintain_clouds() -> void:
    if underwater:
        return
    for row_y: float in Game.cloud_rows(run):
        var rightmost := -1.0
        for c in clouds:
            if c.y == row_y and c.active:
                rightmost = maxf(rightmost, c.x + c.w)
        if rightmost < Cfg.SCREEN_W + 100:
            _spawn_cloud(rightmost + Cfg.CLOUD_SPACING, row_y)


## y range (top of a 40px thing) that the squirrel can bump from the ground
## with a full jump but not walk into. Used for boxes and birds.
func _reachable_y(thing_h: float) -> int:
    var ground := Cfg.SOIL_Y - squirrel.h
    var lo := ground - Cfg.MAX_JUMP_HEIGHT - thing_h
    var hi := ground - thing_h - 1.0
    return randi_range(int(lo), int(hi))


func _spawn_boxes() -> void:
    if scroll_offset < next_box or _terrain_near_spawn(TERRAIN_CLEARANCE) or _plant_near_spawn():
        return
    var min_gap := 4.0 * 40.0 / scroll_speed  # keep clear of the last tree
    if scroll_offset - last_tree_spawn < min_gap:
        next_box = last_tree_spawn + min_gap
        return
    var b := Box.new()
    b.place(Cfg.SPAWN_X, _reachable_y(40.0))
    layers["boxes"].add_child(b)
    boxes.append(b)
    last_box_spawn = scroll_offset
    next_box = scroll_offset + randi_range(BOX_SPAWN_DISTANCE, BOX_SPAWN_DISTANCE + 400)


# ---------------------------------------------------------------- water runs

## Lay down one stretch of terrain (a TERRAIN entry) starting at screen x `px`.
func spawn_terrain_piece(piece: String, px: float) -> void:
    var def: Dictionary = TERRAIN[piece]
    for wd: Array in def["water"]:
        var wh := WaterHole.new()
        wh.setup(px + wd[0], wd[1])
        layers["water"].add_child(wh)
        water.append(wh)
    for pd: Array in def["planks"]:
        var pl := Plank.new()
        pl.setup(pd[1], pd[2], px + pd[0])
        layers["planks"].add_child(pl)
        planks.append(pl)
    for gd: Array in def.get("plants", []):
        var plant := _spawn_enemy("plant", Plank.TOPS[gd[1]] - Enemy.KINDS["plant"]["h"])
        plant.air = true  # up on its platform
        plant.x = px + gd[0]
        plant.prev_x = plant.x
        plant.sync()


static func terrain_length(piece: String) -> float:
    var length := 0.0
    for wd: Array in TERRAIN[piece]["water"]:
        length = maxf(length, wd[0] + wd[1])
    for pd: Array in TERRAIN[piece]["planks"]:
        length = maxf(length, pd[0] + Plank.WIDTHS[pd[1]])
    return length


## Water runs: the next stretch of water and platforms, once the ground where it appears is free.
func _spawn_terrain() -> void:
    if boss_spawned or not Game.is_water_run(run) or scroll_offset < next_terrain:
        return
    var edge := Cfg.SPAWN_X - TERRAIN_CLEARANCE
    if _terrain_near_spawn(TERRAIN_CLEARANCE) \
            or boxes.any(func(b: Box) -> bool: return b.x + b.w > edge) \
            or enemies.any(func(e: Enemy) -> bool: return not e.air and not e.defeated and e.x + e.w > edge):
        return
    var piece: String = TERRAIN_ORDER[terrain_count] if terrain_count < TERRAIN_ORDER.size() else TERRAIN.keys().pick_random()
    terrain_count += 1
    spawn_terrain_piece(piece, Cfg.SPAWN_X)
    next_terrain = scroll_offset + Game.terrain_length(piece) + randi_range(TERRAIN_LAND_MIN, TERRAIN_LAND_MAX)


## Water runs: a carnivorous plant growing out of the floor, on open ground.
func _spawn_plants() -> void:
    if boss_spawned or not Game.is_water_run(run) or scroll_offset < next_plant:
        return
    var edge := Cfg.SPAWN_X - TERRAIN_CLEARANCE
    if _terrain_near_spawn(TERRAIN_CLEARANCE) \
            or boxes.any(func(b: Box) -> bool: return b.x + b.w > edge) \
            or enemies.any(func(e: Enemy) -> bool: return not e.air and not e.defeated and e.x + e.w > edge):
        return
    _spawn_enemy("plant")
    next_plant = scroll_offset + _gap(PLANT_SPAWN_DISTANCE, 1200)


## True while a plant rooted in the floor is still close to where things spawn.
func _plant_near_spawn() -> bool:
    return enemies.any(func(e: Enemy) -> bool: return e.kind == "plant" and not e.air and e.x + e.w > Cfg.SPAWN_X - TERRAIN_CLEARANCE)


## True while water or a platform is still within `clearance` px of where things spawn (or beyond).
func _terrain_near_spawn(clearance: float) -> bool:
    var edge := Cfg.SPAWN_X - clearance
    return water.any(func(wh: WaterHole) -> bool: return wh.x + wh.w > edge) \
        or planks.any(func(pl: Plank) -> bool: return pl.x + pl.w > edge)


## Remove the water and platforms that have not come on screen yet.
func _clear_terrain_ahead() -> void:
    for wh: WaterHole in water.duplicate():
        if wh.x >= Cfg.SCREEN_W:
            _drop(water, wh)
    for pl: Plank in planks.duplicate():
        if pl.x >= Cfg.SCREEN_W:
            _drop(planks, pl)
    for e: Enemy in enemies.duplicate():
        if e.kind == "plant" and e.x >= Cfg.SCREEN_W:
            _drop(enemies, e)


func water_at(cx: float) -> WaterHole:
    for wh: WaterHole in water:
        if wh.covers(cx):
            return wh
    return null


## Ground opponents jump over the water holes (the boss just wades through). The spaceman makes a
## real jump of it (Enemy.leap), long enough to land beyond the water, and also gets up on the
## platforms; the crocodile swims across.
func _leap_water(e: Enemy) -> void:
    if e.air or e.is_boss or e.defeated or not Game.is_water_run(run):
        return
    if e.cfg.get("swims", false):
        _swim_water(e)
        return
    if e.ai in ["hop", "phoenix", "bite"]:
        return
    if e.ai == "spaceman":
        e.use_platforms(planks)
        if e.perch != null:
            return  # up on a platform: the water is no concern
        var body := e.rect()
        for wh: WaterHole in water:
            if wh.x < body.get_center().x and wh.x + wh.w > body.position.x - SPACEMAN_WATER_AHEAD:
                e.leap(body.end.x - wh.x + 10.0)
        return
    var cx := e.rect().get_center().x
    var lift := 0.0
    for wh: WaterHole in water:
        var u := (cx - (wh.x - 30.0)) / (wh.w + 60.0)
        if u > 0.0 and u < 1.0:
            lift = sin(u * PI) * WATER_LEAP
    e.y = e.base_y - lift
    e.sync()


## Tell a swimmer how far into the water it is, if at all.
func _swim_water(e: Enemy) -> void:
    var cx := e.rect().get_center().x
    var depth := 0.0
    var ahead := false
    for wh: WaterHole in water:
        if wh.covers(cx):
            var from_bank := minf(cx - wh.x, wh.x + wh.w - cx) - WaterHole.LIP
            depth = clampf(from_bank / CROCO_BANK, 0.05, 1.0)
        if wh.x < cx and wh.x + wh.w > cx - CROCO_NO_LEAP_AHEAD:
            ahead = true
    e.wade(depth, ahead)


## A squirrel at ground level over a water hole falls in, and the crocodile gets it: a whole life,
## however many health points it had. In the Diver Armor it dives instead, into the underwater level
## (once the boss has arrived it only wades across). A squirrel in the middle of a Matrix Fist gets
## across too (until it next leaves the water).
func _check_water() -> void:
    if croc != null:
        return
    var hole: WaterHole = null
    if squirrel.y >= squirrel.ground_y - 0.5:
        hole = water_at(squirrel.x + squirrel.w / 2.0)
    if hole == null:
        water_safe = false
        return
    if armored and not fist_active and not boss_spawned and not squirrel.game_over:
        _dive()
        return
    water_safe = water_safe or armored or fist_active
    if water_safe and not squirrel.game_over:
        if armored:
            squirrel.position.y = squirrel.y + DIVER_WADE  # drawn lower: in the water, not on it
        return
    _fall_in_water(hole)


func _fall_in_water(hole: WaterHole) -> void:
    invuln_timer = 0.0  # blinking or not, water is water
    squirrel.sprite.modulate.a = 1.0
    squirrel.game_over = true
    _begin_game_over_if_needed()  # (already done if something knocked it out on the way down)
    over_elapsed = 0.0
    croc = CrocBite.new()
    layers["player"].add_child(croc)
    croc.start(squirrel, hole)
    audio.sfx("splat")


## The diver goes under: a splash and a fade into the underwater level.
func _dive() -> void:
    if fade_dir != 0:
        return
    squirrel.position.y = squirrel.y + DIVER_WADE
    audio.sfx("splat")
    start_fade(_enter_underwater)


## The underwater level of this water run (10b-12b), entered while the screen is black: the world
## above is gone, the diver swims over the sea bed with nobody about, and the run's clock goes on.
## Its end is the run's end (the shop, then the next run, back on land).
func _enter_underwater() -> void:
    if phase != "run" or boss_spawned:  # (the run's time ran out as it went under)
        return
    underwater = true
    _end_fist()
    gust_queue.clear()
    for list: Array in [shots, boxes, trees, water, planks, torches, enemies, enemy_shots, ghosts, punch_fx, popups,
            clouds, rainbows, life_pickups, chests]:
        _clear(list)
    ridden = null
    water_safe = false
    invuln_timer = 0.0
    shake = 0.0
    scroll_offset = 0.0
    next_narwhal = NARWHAL_FIRST
    next_piranha = PIRANHA_FIRST
    next_sea_mecha = SEA_MECHA_FIRST
    next_sea_acorn = 0.0
    next_chest = CHEST_FIRST
    run_kinds.clear()
    background.set_underwater(true)
    background.set_scroll(0.0)
    squirrel.reset()
    squirrel.sprite.modulate.a = 1.0
    _start_swimming()
    announce_text = Lang.t("DIVE!")
    announce_timer = ANNOUNCE_TIME


## Put the squirrel (in the armor or, should it have broken, without) swimming near the surface.
func _start_swimming() -> void:
    squirrel.set_diver(armored)
    squirrel.swimming = true
    squirrel.y = DIVE_SWIM_Y
    squirrel.prev_y = DIVE_SWIM_Y
    squirrel.sync()


func _end_croc() -> void:
    if croc != null:
        croc.queue_free()
        croc = null


## Darken (or restore) the world for night-mode runs: the sky most, the shots and popups stay bright.
func _apply_night() -> void:
    var night := Game.is_night(run)
    background.modulate = NIGHT_SKY if night else Color.WHITE
    for layer_name: String in ["trees", "ground", "air", "front", "boxes", "rainbow"]:
        layers[layer_name].modulate = NIGHT_WORLD if night else Color.WHITE
    layers["clouds"].modulate = NIGHT_SKY.lightened(0.15) if night else Color.WHITE
    layers["player"].modulate = NIGHT_PLAYER if night else Color.WHITE


## Night runs: a torch planted in the ground every so often (scenery behind everything).
func _spawn_torches() -> void:
    if not Game.is_night(run) or scroll_offset < next_torch:
        return
    var tc := Torch.new()
    tc.place(Cfg.SPAWN_X, Cfg.SOIL_Y - tc.h + Torch.SINK)
    layers["torches"].add_child(tc)
    torches.append(tc)
    next_torch = scroll_offset + randi_range(TORCH_SPACING, TORCH_SPACING + 400)


## Night runs: burning ashes come in along the ground, a phoenix is born from them (one at a time).
func _spawn_phoenix() -> void:
    if boss_spawned or not run_kinds.has("phoenix") or scroll_offset < next_phoenix:
        return
    next_phoenix = scroll_offset + _gap(PHOENIX_SPAWN_DISTANCE, 1500)
    for e: Enemy in enemies:
        if e.kind == "phoenix":
            return
    _spawn_enemy("phoenix")


func _spawn_trees() -> void:
    if Game.is_water_run(run) or Game.is_moon_run(run) or scroll_offset < next_tree:  # no trees by the water or on the moon
        return
    var min_gap := 2.0 * 60.0 / scroll_speed  # keep clear of the last box
    if scroll_offset - last_box_spawn < min_gap:
        next_tree = last_box_spawn + min_gap
        return
    var t := TreeProp.new()
    t.place(Cfg.SPAWN_X, Cfg.SOIL_Y - t.h)
    layers["trees"].add_child(t)
    trees.append(t)
    last_tree_spawn = scroll_offset
    next_tree = scroll_offset + randi_range(TREE_SPAWN_DISTANCE, TREE_SPAWN_DISTANCE + 800)


func _spawn_enemy(kind: String, py: float = -1.0) -> Enemy:
    var e := Enemy.create(kind, Cfg.SPAWN_X, 0.0)
    e.y = py if py >= 0.0 else Cfg.SOIL_Y - e.h  # default: standing on the soil
    e.anchor()
    e.scale_for_run(run)
    e.sync()
    # the phoenix is made of fire: its layer is never darkened at night
    var layer := "lit" if kind == "phoenix" else ("air" if e.air else "ground")
    if kind == "plant" or kind == "spaceman":
        layer = "front"  # in front of the clouds, which would otherwise hide a plant's jaws, a helmet
    layers[layer].add_child(e)
    enemies.append(e)
    return e


## Random spawn gap, shrinking as the runs get harder.
func _gap(base: int, extra: int) -> float:
    return randi_range(base, base + extra) * gap_factor


func _spawn_ground_enemies() -> void:
    if boss_spawned or _plant_near_spawn():  # the boss fights alone; nobody walks into a plant
        return
    if run_kinds.has("croco") and scroll_offset >= next_croco:  # swims: needs no dry ground
        _spawn_enemy("croco")
        next_croco = scroll_offset + _gap(SKUNK_SPAWN_DISTANCE if Game.is_water_run(run) else CROCO_SPAWN_DISTANCE, 1000)
    if water.any(func(wh: WaterHole) -> bool: return wh.x + wh.w > Cfg.SPAWN_X - 40.0):
        return  # nobody else walks in out of the water: they wait for dry ground
    var skunk := "space_skunk" if run_kinds.has("space_skunk") else "skunk"
    if run_kinds.has(skunk) and scroll_offset >= next_skunk:
        _spawn_enemy(skunk)
        next_skunk = scroll_offset + _gap(SKUNK_SPAWN_DISTANCE, 1000)
    if run_kinds.has("beaver") and scroll_offset >= next_beaver:
        _spawn_enemy("beaver")
        next_beaver = scroll_offset + _gap(BEAVER_SPAWN_DISTANCE, 1000)
    if run_kinds.has("raccoon") and scroll_offset >= next_raccoon:
        next_raccoon = scroll_offset + _gap(RACCOON_SPAWN_DISTANCE, 1200)
        if Enemy.is_available("raccoon"):
            _spawn_enemy("raccoon")
    if run_kinds.has("snake") and scroll_offset >= next_snake:
        next_snake = scroll_offset + _gap(SNAKE_SPAWN_DISTANCE, 1000)
        if Enemy.is_available("snake"):
            _spawn_enemy("snake")
    if run_kinds.has("mole") and scroll_offset >= next_mole:
        _spawn_enemy("mole")
        next_mole = scroll_offset + _gap(MOLE_SPAWN_DISTANCE, 1000)
    if run_kinds.has("spaceman") and scroll_offset >= next_spaceman:
        _spawn_enemy("spaceman")
        next_spaceman = scroll_offset + _gap(SPACEMAN_SPAWN_DISTANCE, 1000)
    if run_kinds.has("space_tank") and scroll_offset >= next_tank:
        _spawn_enemy("space_tank")
        next_tank = scroll_offset + _gap(TANK_SPAWN_DISTANCE, 1000)


## The opponents of the dive levels: narwhals, at any depth, from 11b on walkers on the sea bed and in
## 12b piranhas.
## Once the boss is there it fights alone, and only acorns drift by.
func _spawn_sea_creatures() -> void:
    if boss_spawned:
        _spawn_sea_acorn()
        return
    if scroll_offset >= next_narwhal:
        _spawn_enemy("narwhal", randf_range(NARWHAL_DEPTHS.x, NARWHAL_DEPTHS.y))
        next_narwhal = scroll_offset + _gap(NARWHAL_SPAWN_DISTANCE, 800)
    if run == WATER_TO_RUN and scroll_offset >= next_piranha:
        _spawn_enemy("piranha", randf_range(NARWHAL_DEPTHS.x, NARWHAL_DEPTHS.y))
        next_piranha = scroll_offset + _gap(PIRANHA_SPAWN_DISTANCE, 900)
    if run >= SEA_MECHA_FROM_RUN and scroll_offset >= next_sea_mecha:
        _spawn_enemy("sea_mecha")
        next_sea_mecha = scroll_offset + _gap(SEA_MECHA_SPAWN_DISTANCE, 900)
    if scroll_offset >= next_chest:
        _spawn_chest()
        next_chest = scroll_offset + randi_range(CHEST_SPAWN_DISTANCE, CHEST_SPAWN_DISTANCE + CHEST_SPAWN_SPREAD)


## A full treasure chest, standing on the sea bed.
func _spawn_chest() -> void:
    var t := TreasureChest.new()
    t.place(Cfg.SPAWN_X, Cfg.SOIL_Y - t.h)
    layers["planks"].add_child(t)  # behind whoever walks or swims past
    chests.append(t)


## The squirrel takes the acorns out of a chest.
func _loot_chest(t: TreasureChest) -> void:
    t.collect()
    audio.sfx("rainbow_collect")
    acorns += ACORNS_PER_CHEST
    for i in CHEST_POPUPS:
        var p := PopupAcorn.new()
        p.start(t.x, t.y + 16.0, t.w, (i - (CHEST_POPUPS - 1) / 2.0) * 18.0)
        layers["popups"].add_child(p)
        popups.append(p)


## Nothing else refills the harpoon gun down there: while the underwater boss stands and the diver is
## short of acorns, rainbow acorns drift by, one at a time.
func _spawn_sea_acorn() -> void:
    if boss == null or boss.defeated or acorns >= BOSS_AMMO or scroll_offset < next_sea_acorn:
        return
    if rainbows.any(func(r: RainbowAcorn) -> bool: return r.active and not r.collected):
        return
    var r := RainbowAcorn.new()
    r.place(Cfg.SPAWN_X, randf_range(NARWHAL_DEPTHS.x + 40.0, NARWHAL_DEPTHS.y))
    layers["rainbow"].add_child(r)
    rainbows.append(r)
    next_sea_acorn = scroll_offset + SEA_ACORN_DISTANCE


func _spawn_birds() -> void:
    if boss_spawned or not run_kinds.has("bird") or scroll_offset < next_bird:
        return
    _spawn_enemy("bird", _reachable_y(40.0))
    next_bird = scroll_offset + _gap(BIRD_SPAWN_DISTANCE, 600)


## The airborne opponents of the last group of runs: bee swarms and owls.
func _spawn_flyers() -> void:
    if boss_spawned:
        return
    if run_kinds.has("bee") and scroll_offset >= next_bee and Enemy.is_available("bee"):
        next_bee = scroll_offset + _gap(BEE_SPAWN_DISTANCE, 800)
        var y := float(_reachable_y(32.0))
        for i in 3:  # a staggered swarm, each bee zigzagging out of phase
            var bee := _spawn_enemy("bee", y)
            bee.x += i * 55.0
            bee.life = i * 0.9
    if run_kinds.has("owl") and scroll_offset >= next_owl:
        next_owl = scroll_offset + _gap(OWL_SPAWN_DISTANCE, 1200)
        if Enemy.is_available("owl"):
            _spawn_enemy("owl", 270.0)


## Is there room for a floating pickup where things come in on the moon: no box and none of `others`?
func _moon_spot_free(others: Array) -> bool:
    var spot := Rect2(Cfg.SPAWN_X - 20.0, MOON_PICKUP_Y - 20.0, 74.0, 72.0)
    return not (boxes + others).any(func(e: Entity) -> bool: return e.active and e.rect().intersects(spot))


## 1-in-30 chance per tick, one at a time, riding in on an off-screen cloud of the lower cloud row
## (on the moon: floating above the ground).
func _spawn_rainbow() -> void:
    for r in rainbows:
        if r.active and not r.collected:
            return
    if randi_range(1, 30) != 1:
        return
    var at: Vector2
    if Game.is_moon_run(run):
        if not _moon_spot_free(life_pickups):
            return
        at = Vector2(Cfg.SPAWN_X, MOON_PICKUP_Y)
    else:
        var candidates: Array[Cloud] = []
        for c in clouds:
            if c.active and c.y == Game.cloud_rows(run).back() and c.x >= Cfg.SCREEN_W and not _cloud_holds(c, life_pickups):
                candidates.append(c)
        if candidates.is_empty():
            return
        var c: Cloud = candidates[randi() % candidates.size()]
        at = Vector2(c.x + int(c.w / 2.0) - 15.0, c.y - 30.0)
    var r := RainbowAcorn.new()
    r.place(at.x, at.y)
    layers["rainbow"].add_child(r)
    rainbows.append(r)


## Pterodactyls only hunt a squirrel that is standing on a cloud.
func _spawn_ptero(on_cloud: bool) -> void:
    if boss_spawned or not run_kinds.has("ptero") or not on_cloud or scroll_offset < next_ptero:
        return
    next_ptero = scroll_offset + _gap(PTERO_SPAWN_DISTANCE, 600)
    _spawn_enemy("ptero", 100.0)


# ---------------------------------------------------------------- collisions

func _update_shots() -> void:
    for sh: Shot in shots.duplicate():
        sh.update(squirrel, enemies)
        if sh.bounced:
            sh.bounced = false
            audio.sfx("land", 0.1, -3.0)  # the chestnut hits the ground
        if sh.active and not sh.exploding:
            _shot_hits_enemies(sh)
        if sh.active and not sh.exploding and sh.kind == "chestnut":
            _chestnut_hits_trees(sh)
        if sh.active and not sh.exploding:
            _shot_hits_enemy_shots(sh)
        if sh.exploding and not sh.exploded:
            sh.exploded = true
            _blast(sh)
        if not sh.active:
            _drop(shots, sh)


func _shot_hits_enemies(sh: Shot) -> void:
    var sr := sh.rect()
    for e: Enemy in enemies:
        if not e.hittable() or not e.rect().intersects(sr):
            continue
        if sh.pierce:
            var id := e.get_instance_id()
            if sh.hit_ids.has(id):
                continue
            sh.hit_ids[id] = true
            _damage_enemy(e, sh.damage)
        elif sh.blast_radius > 0.0:
            sh.detonate()  # explosives (pinecone, chestnut): damage is dealt by _blast
            return
        else:
            sh.active = false
            _damage_enemy(e, sh.damage)
            return


## Acorns (and every other weapon) shoot down enemy projectiles.
func _shot_hits_enemy_shots(sh: Shot) -> void:
    var sr := sh.rect()
    for es: EnemyShot in enemy_shots:
        if es.active and es.rect().intersects(sr):
            es.active = false
            if not sh.pierce:
                if sh.blast_radius > 0.0:
                    sh.detonate()
                else:
                    sh.active = false
                return


func _fire_enemy_shot(e: Enemy, kind: String) -> void:
    var r := e.rect()
    var es: EnemyShot
    match kind:
        "gas":
            es = EnemyShot.create("gas", r.position.x - 6.0, Cfg.SOIL_Y - 22.0)
        "quake":  # the cyclops comes down: a wave leaves its feet along the ground, and the screen shakes
            es = EnemyShot.create("quake", e.x + e.w * 0.25, Cfg.SOIL_Y - 18.0)
            shake = SHAKE_TIME
        "fireball":  # the phoenix breathes it out from its beak (front-top of its sprite), aimed at where the
            # squirrel was when the throw started (the warning blink), not where it is now
            var beak := Vector2(e.x + e.w * 0.14, e.y + e.h * 0.34)
            var aim_at: Vector2 = e.shoot_aim if e.shoot_aim != Vector2.ZERO else squirrel.rect().get_center()
            es = EnemyShot.create("fireball", beak.x, beak.y, (aim_at - beak).normalized())
        "moonquake":  # the rock golem lands: the same wave, of moon rock, from under its front
            es = EnemyShot.create("moonquake", r.position.x + 20.0, Cfg.SOIL_Y - 18.0)
            shake = SHAKE_TIME
        "rock":  # leaves the golem's outstretched hand toward where the squirrel is
            var sqr := squirrel.rect()
            var hand := Vector2(e.x, e.y) + Enemy.GOLEM_RELEASE * Vector2(e.w, e.h)
            es = EnemyShot.create("rock", hand.x, hand.y, Vector2(sqr.get_center().x, sqr.end.y - 16.0))
        "cannon":  # out of the tank's mouth (a touch under its middle: low enough to catch the squirrel)
            var mouth := Vector2(e.x, e.y) + Enemy.TANK_MUZZLE * Vector2(e.w, e.h)
            es = EnemyShot.create("cannon", mouth.x, mouth.y + 6.0)
        "virus":  # the boss's tail lets go of it (top-left of its art): it comes down on the squirrel
            var sqr := squirrel.rect()
            es = EnemyShot.create("virus", e.x + e.w * 0.3, e.y + e.h * 0.1, Vector2(sqr.get_center().x, sqr.end.y - 16.0))
        "nut":  # leaves his front paws (the side he faces) and flies straight and level
            es = EnemyShot.create("nut", r.position.x - 12.0, r.position.y + r.size.y * 0.45)
        "bomb":  # let go from under the alien's machine
            es = EnemyShot.create("bomb", e.x + e.w * 0.5, e.rect().end.y)
        "bolt":  # from the spaceman's blaster toward where it aimed, never steeper than the blaster goes
            var muzzle := e.muzzle()
            var to: Vector2 = (e.shoot_aim if e.shoot_aim != Vector2.ZERO else squirrel.rect().get_center()) - muzzle
            var slope := clampf(atan2(to.y, maxf(-to.x, 1.0)), -BOLT_MAX_SLOPE, BOLT_MAX_SLOPE)
            es = EnemyShot.create("bolt", muzzle.x, muzzle.y, Vector2(-cos(slope), sin(slope)))
        "pulse":  # from the sea bed walker's gun toward where it aimed, within what the gun can reach
            var mouth := Vector2(e.x, e.y) + Enemy.MECHA_MUZZLE * Vector2(e.w, e.h)
            var to: Vector2 = e.shoot_aim - mouth
            var rise := clampf(atan2(-to.y, maxf(-to.x, 1.0)), -PULSE_MAX_DIP, PULSE_MAX_RISE)
            es = EnemyShot.create("pulse", mouth.x, mouth.y, Vector2(-cos(rise), -sin(rise)))
        "ink":  # from in front of the octopus, under its eye, at where the diver is
            var spout := Vector2(e.x, e.y) + Enemy.OCTOPUS_INK * Vector2(e.w, e.h)
            var way: Vector2 = e.shoot_aim - spout
            es = EnemyShot.create("ink", spout.x, spout.y, Vector2(minf(way.x, -1.0), way.y).normalized())
        _:  # "fire": aimed at the squirrel
            var from := Vector2(r.position.x, r.get_center().y)
            es = EnemyShot.create("fire", from.x, from.y, (squirrel.rect().get_center() - from).normalized())
    layers["shots"].add_child(es)
    enemy_shots.append(es)
    match kind:
        "gas":
            audio.sfx("hiss")
        "fire", "fireball", "cannon":
            audio.sfx("fireball")
        "virus", "rock":
            audio.sfx("throw_pinecone")
        "bolt", "pulse":
            audio.sfx("throw_harpoon", 0.1, -2.0)
        "ink":
            audio.sfx("splat", 0.1, -4.0)


## The alien's bomb hits the ground: it blows up and leaves a patch of fire that the ground carries.
func _bomb_lands(bomb: EnemyShot) -> void:
    var at := Vector2(bomb.x + bomb.w / 2.0, Cfg.SOIL_Y)
    _add_shot(Shot.create_blast(at - Vector2(0.0, 30.0), 45.0))  # (only for show: the fire is what hurts)
    var fire := EnemyShot.create("flames", at.x, Cfg.SOIL_Y - EnemyShot.SPECS["flames"]["h"] / 2.0)
    fire.vx = -scroll_speed
    layers["shots"].add_child(fire)
    enemy_shots.append(fire)
    audio.sfx("boom", 0.1, -4.0)


## A flying chestnut that touches a tree blows up on it (and the blast burns it, see _blast).
func _chestnut_hits_trees(sh: Shot) -> void:
    var sr := sh.rect()
    for t: TreeProp in trees:
        if t.active and t.rect().intersects(sr):
            sh.detonate()
            return


func _blast(sh: Shot) -> void:
    audio.sfx("boom")
    flash = 1.0  # every explosion starts with a white flash of the whole screen
    var c := sh.blast_center()
    for e: Enemy in enemies:
        if e.hittable() and e.rect().get_center().distance_to(c) <= sh.blast_radius + minf(e.w, e.h) / 2.0:
            _damage_enemy(e, sh.damage)
    if sh.kind == "chestnut":  # the exploding chestnut also burns every tree close by
        for t: TreeProp in trees:
            if t.active and t.rect().get_center().distance_to(c) <= sh.blast_radius + minf(t.w, t.h) / 2.0:
                t.active = false
                loadout.add_coins(TREE_COINS)
                _spawn_fx(t.rect().get_center())


## Apply a hit; a defeated enemy pays score and coins.
func _damage_enemy(e: Enemy, dmg: int) -> void:
    if e.hit(dmg):
        score += 10 if e.is_boss else 1
        loadout.add_coins(e.cfg["coins"])
        audio.sfx("enemy_defeat")
        audio.sfx("coin", 0.1, -2.0)
    else:
        audio.sfx("hit")


## Bee Protectors: the bees fly on round the squirrel; one that touches an opponent loses a life point
## and the opponent loses as many as the times the bees were bought. Projectiles go past them, and
## the bird the squirrel rides is left alone.
func _update_bees(gd: float) -> void:
    bees.visible = loadout.bees_alive() > 0 and not squirrel.game_over
    if not bees.visible:
        return
    bees.update(gd, squirrel.rect().get_center(), loadout.bee_hp)
    for i in loadout.bee_hp.size():
        for e: Enemy in enemies:
            if loadout.bee_hp[i] <= 0:
                break
            if e == ridden or not e.hittable() or not bees.can_touch(i, e) or not e.rect().intersects(bees.bee_rect(i)):
                continue
            bees.touched(i, e)
            loadout.bee_hp[i] -= 1
            if loadout.bee_hp[i] <= 0:  # its last point: it is gone
                bees.alive[i] = false
                _spawn_fx(bees.bee_position(i))
            _damage_enemy(e, loadout.bee_level)


## The squirrel was touched by something dangerous. In the Diver Armor that costs one health
## point (and the armor breaks at 0); otherwise it is lethal.
func _hurt(points := 1) -> void:
    if not armored:
        if squirrel.game_over:
            return  # already down
        health -= points
        if health <= 0:
            squirrel.game_over = true
        else:  # survives: a short blinking grace, so one contact costs one point
            squirrel.flash_hurt()
            audio.sfx("hit")
            invuln_timer = HURT_GRACE
        return
    armor_hp = maxi(0, armor_hp - points)
    squirrel.armor_frac = float(armor_hp) / Weapons.ARMOR_HP
    squirrel.flash_hurt()
    audio.sfx("hit")
    if armor_hp <= 0:
        _break_armor()


## 0 health points: the armor falls off and the run goes on as the plain squirrel (no life is lost).
func _break_armor() -> void:
    armored = false
    armor_hp = 0
    squirrel.set_diver(false)
    weapon = loadout.equipped
    invuln_timer = ARMOR_BREAK_GRACE  # blinks for a moment, like after a respawn
    announce_text = Lang.t("ARMOR BROKEN!")
    announce_timer = ANNOUNCE_TIME
    audio.sfx("life_lost")


## An enemy/tree is only lethal when it reaches the squirrel's front (left side
## of the obstacle) - you can jump over or walk through the rest of it.
func _crossed(prev_left: float, left: float) -> bool:
    var front := squirrel.x + squirrel.w
    return prev_left >= front and left <= front


func _check_hazards() -> void:
    var sr := squirrel.rect()
    if not _fist_ghosted() and invuln_timer <= 0.0:  # a dashing ghost / a blinking respawn can't be hurt
        for t in trees:
            if t.active and t.rect().intersects(sr) and _crossed(t.prev_x + t.hit_dx(), t.x + t.hit_dx()):
                _hurt()
        for e in enemies:  # (the boss too: its charge crosses the squirrel like any enemy)
            if e.kind == "plant":  # its head bites whatever touches it, once per contact
                var in_jaws: bool = e.jaws_active() and e.jaws_rect().intersects(sr)
                if in_jaws and not e.bit:
                    _hurt()
                e.bit = in_jaws
            elif e.ai == "piranha":  # its open mouth bites once, then shuts
                if e.jaws_active() and not e.bit and e.jaws_rect().intersects(sr):
                    e.bit = true
                    _hurt(e.bite_damage())
                    e.snap_shut()
            elif e.hittable() and e.rect().intersects(sr) and _crossed(e.prev_x + e.hit_dx(), e.x + e.hit_dx()):
                _hurt()
        for es in enemy_shots:  # projectiles hurt on any contact
            if es.active and es.rect().intersects(sr) and not es.hurt_player:
                es.hurt_player = true  # (a lingering gas cloud costs one point, not one per tick)
                _hurt()
    _begin_game_over_if_needed()

    for r in rainbows:
        if r.active and not r.collected and r.rect().intersects(sr):
            r.collect()
            audio.sfx("rainbow_collect")
            acorns += 5
            score += 2
            loadout.add_coins(RAINBOW_COINS)
            break

    for t in chests:
        if t.active and not t.collected and not squirrel.game_over and t.rect().intersects(sr):
            _loot_chest(t)

    for lp in life_pickups:
        if lp.active and lp.rect().intersects(sr):
            lp.active = false
            audio.sfx("oneup")
            _gain_life()
            var fx := PunchFx.new()
            fx.position = lp.rect().get_center()
            layers["shots"].add_child(fx)
            punch_fx.append(fx)


func _update_boxes(live: bool) -> void:
    var sr := squirrel.rect()
    for b: Box in boxes.duplicate():
        if live:
            b.update(scroll_speed * Cfg.time_scale)
        if not b.active:
            _drop(boxes, b)
        elif not b.collected:
            if b.should_collect:
                b.should_collect = false
                b.mark_collected()
                audio.sfx("box_bump")
                audio.sfx("coin", 0.1, -1.0)
                var gained := randi_range(1, 3)
                acorns += gained
                loadout.add_coins(BOX_COINS)
                for i in gained:
                    var p := PopupAcorn.new()
                    p.start(b.x, b.y, b.w, (i - (gained - 1) / 2.0) * 25.0)
                    layers["popups"].add_child(p)
                    popups.append(p)
            elif b.rect().intersects(sr):
                b.should_collect = false
