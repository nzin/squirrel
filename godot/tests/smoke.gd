extends SceneTree
## Headless smoke test. Run from the repo root:
##   /Applications/Godot.app/Contents/MacOS/Godot --headless --path godot -s tests/smoke.gd
## Drives Game.frame() directly (no real time) and asserts the pygame behaviour.

var failures := 0


func check(cond: bool, msg: String) -> void:
    print(("  ok   " if cond else "  FAIL ") + msg)
    if not cond:
        failures += 1


## Clear the world and stop all spawning so a test fully controls what is on screen.
func _quiet(game: Node) -> void:
    game.start_run()
    for key in ["next_box", "next_tree", "next_skunk", "next_beaver", "next_mole", "next_bird", "next_ptero", "next_croco", "next_life", "next_bee", "next_raccoon", "next_owl", "next_terrain", "next_plant", "next_spaceman", "next_tank", "next_narwhal", "next_piranha", "next_sea_mecha", "next_chest"]:
        game.set(key, 1e9)


## The rock golem, the boss of run 15 (on the moon).
func _test_golem(game: Node) -> void:
    print("rock golem")
    var dt := 1.0 / 60.0
    game.new_game()
    game.run = 15
    _quiet(game)
    game.run_time = Game.RUN_SECONDS - 0.01
    game.frame(dt)
    game.frame(dt)
    check(game.boss != null and game.boss.kind == "boss_golem" and game.boss.hp == 30 and not game.boss.flies(), "the rock golem walks in at the end of run 15, 30 hp")
    check(Enemy.create_boss(1, 0.0, 0.0).kind == "boss_boar" and Enemy.create_boss(7, 0.0, 0.0).kind == "boss_boar", "...runs 6 and 24 keep the boar")
    var art: bool = Enemy.private_art_available(Enemy.KINDS["boss_golem"])
    var g := Enemy.create_boss(4, Cfg.SPAWN_X, 0.0)
    g.y = Cfg.SOIL_Y - g.h
    var ground := g.y
    var frames := {"walk": {}, "throw": {}, "slam": {}}
    var shots: Array[String] = []
    var shot_frames: Array[int] = []
    var states: Array[String] = []
    var highest := ground
    var held := false
    var cut := false
    for i in 600:
        g.update(3.0, dt)
        if states.is_empty() or states[-1] != g.boss_state:
            states.append(g.boss_state)
        var doing := "walk" if g.golem_t < 0.0 else ("slam" if g.golem_slam else "throw")
        frames[doing][g.frame_idx] = true
        var got := g.take_shot()
        if got != "":
            shots.append(got)
            shot_frames.append(g.frame_idx)
        highest = minf(highest, g.y)
        held = held or g.holds_rock()
        cut = cut or (g.golem_t >= 0.0 and g.boss_state != "idle")
        if g.boss_state == "charge":
            break
    check(shots == ["rock", "moonquake"] and held and not cut, "standing, it throws a boulder, then slams the ground, before anything else %s" % [shots])
    check(states == ["enter", "idle", "warn", "charge"], "...then blinks and charges %s" % [states])
    check(is_equal_approx(highest, ground - Enemy.GOLEM_LEAP_HEIGHT) or absf(highest - (ground - Enemy.GOLEM_LEAP_HEIGHT)) < 3.0, "the slam is a leap (%.0f px up)" % (ground - highest))
    check(is_equal_approx(g.y, ground), "...that ends back on the ground")
    if art:
        check(frames["walk"].keys().all(func(f): return f <= 2) and frames["walk"].size() == 3, "3 walking frames %s" % [frames["walk"].keys()])
        check(frames["slam"].keys() == [3, 4, 5, 6], "4 frames of the slam %s" % [frames["slam"].keys()])
        check(frames["throw"].keys() == [7, 8, 9, 10], "4 frames of the throw %s" % [frames["throw"].keys()])
        check(shot_frames == [9, 6], "the boulder leaves as it lets go, the wave as it lands %s" % [shot_frames])
        check(g.rect().size.y > 130.0 and g.rect().size.y < 170.0 and absf(g.rect().end.y - Cfg.SOIL_Y) < 8.0, "a big body standing on the ground (%.0f px tall)" % g.rect().size.y)
    # its boulder: lethal where it lands, jumped over, shot down
    for jumps in [false, true]:
        game.new_game()
        game.run = 15
        _quiet(game)
        var thrower := Enemy.create_boss(4, 510.0, 0.0)
        thrower.y = Cfg.SOIL_Y - thrower.h
        game._fire_enemy_shot(thrower, "rock")
        var rock: EnemyShot = game.enemy_shots[game.enemy_shots.size() - 1]
        for i in 90:
            if jumps and rock.active and rock.x - game.squirrel.rect().end.x < 130.0:
                game.squirrel.jump(game.boxes, [])
                jumps = false
            game.frame(dt)
            if game.squirrel.game_over:
                break
        if rock.hurt_player:
            check(game.squirrel.game_over, "a boulder that comes down on the squirrel is lethal")
        else:
            check(not game.squirrel.game_over and not rock.active, "...a jump clears it")
    var falling := EnemyShot.create("rock", 500.0, 420.0, Vector2(100.0, 484.0))
    game.layers["shots"].add_child(falling)
    game.enemy_shots.append(falling)
    game._shot_hits_enemy_shots(Shot.create("acorn", falling.x - 5.0, falling.y + 10.0))
    check(not falling.active, "...and an acorn shoots it down")
    # the wave of its slam
    game.new_game()
    game.run = 15
    _quiet(game)
    var slammer := Enemy.create_boss(4, 510.0, 0.0)
    slammer.y = Cfg.SOIL_Y - slammer.h
    game.shake = 0.0
    game._fire_enemy_shot(slammer, "moonquake")
    var wave: EnemyShot = game.enemy_shots[game.enemy_shots.size() - 1]
    check(wave.kind == "moonquake" and wave.vx < 0.0 and absf(wave.y + wave.h - Cfg.SOIL_Y) < 1.0 and game.shake > 0.0, "the slam sends a wave of moon rock along the ground and shakes the screen")
    # the charge is jumped with a moon jump
    game.new_game()
    game.run = 15
    _quiet(game)
    var charger := Enemy.create_boss(4, 540.0, 0.0)
    charger.scale_for_run(15)
    charger.y = Cfg.SOIL_Y - charger.h
    charger.boss_state = "charge"
    game.boss = charger
    game.boss_spawned = true
    game.layers["ground"].add_child(charger)
    game.enemies.append(charger)
    var jumped := false
    for i in 150:
        if not jumped and charger.rect().position.x - game.squirrel.rect().end.x < 260.0:  # (it is tall and fast)
            game.squirrel.jump(game.boxes, [])
            jumped = true
        game.frame(dt)
        if game.squirrel.game_over or charger.rect().end.x < game.squirrel.x:
            break
    check(jumped and not game.squirrel.game_over and charger.rect().end.x < game.squirrel.x, "a moon jump clears its charge")
    game.new_game()


## The squirrel's space helmet on the moon.
func _test_helmet(game: Node) -> void:
    print("space helmet")
    var worn: Array[int] = []
    for n in range(1, 22):
        game.new_game()
        game.run = n
        game.start_run()
        if game.squirrel.helmet:
            worn.append(n)
    check(worn == [13, 14, 15], "the squirrel wears a space helmet in runs 13-15 only %s" % [worn])
    game.new_game()
    game.run = 13
    _quiet(game)
    var s: Squirrel = game.squirrel
    var tex: Texture2D = s.sprite.texture
    check(tex == Cfg.tex("space_squirrel.png") and s.w == 40.0 and s.h == 40.0 and s.rect().size == Vector2(40, 40), "...drawn with it, its physics box unchanged")
    var base := Cfg.tex("squirrel.png")
    var drawn := Vector2(tex.get_size()) * s.sprite.scale
    var corner := s.sprite.position - drawn / 2.0
    var unit := Vector2(40.0 / base.get_width(), 40.0 / base.get_height())
    check(absf(corner.x) < 0.01 and absf(corner.y + Squirrel.HELMET_PAD_TOP * unit.y) < 0.01 and absf(corner.y + drawn.y - 40.0) < 0.01
        and absf(drawn.x - (base.get_width() + Squirrel.HELMET_PAD_RIGHT) * unit.x) < 0.01,
        "...the squirrel itself the same size and in the same place, the helmet above and ahead of it")
    game.loadout.fists = 1
    game.use_fist()
    game._spawn_ghost()
    game._spawn_ghost()
    check(not game.ghosts.is_empty() and game.ghosts.back().texture == tex, "the Matrix Fist's afterimages wear it too")
    s.reset()
    check(s.helmet and s.sprite.texture == tex, "it is still on after losing a life")
    game.new_game()
    game.run = 14
    game.loadout.armor_ready = true
    game.start_run()
    game._hurt()
    game.armor_hp = 1
    game._hurt()
    check(not game.armored and s.helmet and s.sprite.texture == tex, "...and when the Diver Armor breaks up there")
    game.run = 16
    game.start_run()
    check(not s.helmet and s.sprite.texture == base and s.sprite.position == Vector2(20, 20), "back on Earth it comes off")
    game.new_game()


## The space tank of the moon runs.
func _test_tank(game: Node) -> void:
    print("space tank")
    var dt := 1.0 / 60.0
    check(not Game.kinds_for_run(22).has("space_tank") and Game.kinds_for_run(22).has("croco") and not Game.kinds_for_run(4).has("space_tank"), "no tank off the moon, where the crocodile stays")
    var art: bool = Enemy.private_art_available(Enemy.KINDS["space_tank"])
    game.new_game()
    game.run = 13
    _quiet(game)
    var tank: Enemy = game._spawn_enemy("space_tank")
    check(tank.hp == 7 and not tank.air and absf(tank.rect().end.y - Cfg.SOIL_Y) < 1.0, "a tank drives in on the ground, 7 hp in run 13")
    var shut := tank.rect().size.y
    var states: Array[String] = []
    var frames := {}
    var shot_frames: Array[int] = []
    var tallest := shut
    var crept := false  # moved on its own while stopped
    for i in 400:
        var was := tank.ai_state
        var from := tank.x
        tank.update(5.0, dt, game.squirrel.rect())
        if states.is_empty() or states[-1] != tank.ai_state:
            states.append(tank.ai_state)
        if not frames.has(tank.ai_state):
            frames[tank.ai_state] = {}
        frames[tank.ai_state][tank.frame_idx] = true
        tallest = maxf(tallest, tank.rect().size.y)
        crept = crept or (was != "drive" and tank.ai_state != "drive" and not is_equal_approx(from - tank.x, 5.0))
        if tank.take_shot() == "cannon":
            shot_frames.append(tank.frame_idx)
        if not tank.active:
            break
    check(states == ["drive", "ready", "fire", "pack", "drive"], "it stops, gets ready, fires, packs up and drives on %s" % [states])
    check(not crept, "...standing on the ground while it is stopped")
    check(shot_frames == [Enemy.TANK_FIRE[1]], "one fireball, with the blast %s" % [shot_frames])
    check(tallest > shut + 20.0 and is_equal_approx(tank.rect().size.y, shut), "it stands taller with its lid up, and shuts again (%.0f / %.0f px)" % [tallest, shut])
    if art:
        check(frames["drive"].keys().all(func(f): return f <= 2) and frames["drive"].size() == 3, "3 driving frames %s" % [frames["drive"].keys()])
        check(frames["ready"].keys() == [3, 4, 5, 6] and frames["fire"].keys() == [7, 8, 9] and frames["pack"].keys() == [10, 11, 12], "then 4 getting ready, 3 firing, 3 packing up")
    var idle := Enemy.create("space_tank", 600.0, 400.0)
    for i in 120:
        idle.update(0.0, dt)
    check(idle.ai_state == "drive" and idle.take_shot() == "", "it does not stop with nobody to shoot at")
    idle.free()
    # its fireball: level, lethal to a squirrel on the ground, jumped over, shot down
    for jumps in [false, true]:
        game.new_game()
        game.run = 13
        _quiet(game)
        var gunner := Enemy.create("space_tank", 420.0, Cfg.SOIL_Y - 92.0)
        game._fire_enemy_shot(gunner, "cannon")
        var ball: EnemyShot = game.enemy_shots[game.enemy_shots.size() - 1]
        var height := ball.y
        var jumped := false
        for i in 60:
            if jumps and not jumped and ball.x - game.squirrel.rect().end.x < 110.0:
                game.squirrel.jump(game.boxes, [])
                jumped = true
            game.frame(dt)
            if game.squirrel.game_over:
                break
        if jumps:
            check(not game.squirrel.game_over and ball.hurt_player == false, "...and a jump clears it")
        else:
            check(ball.kind == "cannon" and ball.w < 26.0 and is_equal_approx(ball.y, height) and ball.vx < 0.0 and game.squirrel.game_over, "the cannon's small fireball flies level and is lethal")
        gunner.free()
    var level := EnemyShot.create("cannon", 400.0, 465.0)
    game.layers["shots"].add_child(level)
    game.enemy_shots.append(level)
    game._shot_hits_enemy_shots(Shot.create("acorn", level.x - 5.0, level.y))
    check(not level.active, "...an acorn shoots it down")
    # one jump takes the squirrel over the fireball and the tank behind it
    game.new_game()
    game.run = 13
    _quiet(game)
    var foe: Enemy = game._spawn_enemy("space_tank")
    var leapt := false
    var passed := false
    for i in 300:
        for es: EnemyShot in game.enemy_shots:
            if not leapt and es.kind == "cannon" and es.x - game.squirrel.rect().end.x < 90.0:
                game.squirrel.jump(game.boxes, [])
                leapt = true
        game.frame(dt)
        passed = passed or (is_instance_valid(foe) and foe.rect().end.x < game.squirrel.x)
        if passed or game.squirrel.game_over:
            break
    check(leapt and passed and not game.squirrel.game_over, "one moon jump clears the fireball and the tank behind it")
    game.new_game()


## Frames until the screen fade is over.
func _through_fade(game: Node) -> void:
    for i in 200:
        if game.fade_dir == 0:
            return
        _water_frame(game)


## The dive levels (10b-12b): falling into the water in the Diver Armor.
func _test_underwater(game: Node) -> void:
    print("underwater levels")
    var dt := 1.0 / 60.0
    _water_world(game, 10)
    game.loadout.armor_ready = true
    _quiet(game)
    game._clear(game.clouds)
    game.armor_hp = 3
    game.acorns = 7
    var lives: int = game.loadout.lives
    game.spawn_terrain_piece("puddle", 62.0)
    _water_frame(game)
    check(game.croc == null and game.fade_dir == 1 and not game.squirrel.game_over, "the diver falls in the water: no crocodile, the screen fades")
    var clock: float = game.run_time
    _through_fade(game)
    game.next_narwhal = 1e9  # (an empty sea while the swimming is tried; no walkers in 10b)
    game.next_chest = 1e9
    game.next_piranha = 1e9
    check(game.underwater and game.background.underwater and game.squirrel.swimming and game.phase == "run", "...and it dives into the underwater level")
    check(game.loadout.lives == lives and game.armored and game.armor_hp == 3 and game.acorns == 7, "...keeping its lives, armor and acorns")
    check(absf(game.run_time - clock) < 0.1 and game.water.is_empty() and game.announce_text == "DIVE!", "...on the same clock, the water holes left above")
    check(game._hud_state()["underwater"] and game.run == 10, "it is still run 10 (shown as 10b)")
    var y0: float = game.squirrel.y
    for i in 20:
        game.frame(dt)
    check(game.squirrel.y > y0 and game.squirrel.velocity_y <= Squirrel.SWIM_MAX_SINK + 0.001, "left alone, it sinks slowly")
    for i in 400:
        game.frame(dt)
    check(is_equal_approx(game.squirrel.y, game.squirrel.ground_y) and not game.squirrel.is_jumping, "...down to the sea bed")
    game.do_jump()
    for i in 10:
        game.frame(dt)
    var risen: float = game.squirrel.y
    check(risen < game.squirrel.ground_y - 20.0, "the jump key is a swimming stroke upward")
    game.do_jump()
    for i in 10:
        game.frame(dt)
    check(game.squirrel.y < risen - 20.0, "...which can be repeated in mid water")
    var highest: float = game.squirrel.y
    for i in 240:
        if i % 8 == 0:
            game.do_jump()
        game.frame(dt)
        highest = minf(highest, game.squirrel.y)
    check(is_equal_approx(highest, Squirrel.SWIM_TOP), "...but not out of the water")
    var shots_before: int = game.shots.size()
    game.do_throw()
    check(game.weapon == "harpoon" and game.shots.size() > shots_before, "the harpoon gun works down there")
    game.loadout.fists = 1
    check(not game.use_fist() and game.loadout.fists == 1, "the Matrix Fist does not")
    game.run_time = Game.RUN_SECONDS - 0.01
    game.frame(dt)
    game.frame(dt)
    check(game.phase == "run_complete" and game._hud_state()["banner_text"].begins_with("RUN 10b COMPLETE"), "the end of the clock completes run 10b")
    for i in 400:
        game.frame(dt)
        if game.phase == "shop":
            break
    check(game.phase == "shop", "...then comes the shop")
    game._begin_next_run()
    check(game.run == 11 and not game.underwater and not game.background.underwater and not game.squirrel.swimming and not game.armored, "...and run 11, back on land")
    check(not game.squirrel.is_swimmer() and game.squirrel.sprite.texture == Cfg.tex("squirrel.png"), "...the squirrel is its plain self again")

    game.new_game()  # (not quiet: everything is due to appear)
    game.run = 11
    game.start_run()
    game.armored = true
    game.armor_hp = 3
    game._enter_underwater()
    var met := 0
    var kinds := {}
    for i in 1500:
        game.invuln_timer = 1.0
        game.frame(dt)
        for e: Enemy in game.enemies:
            kinds[e.kind] = true
        met += game.boxes.size() + game.trees.size() + game.water.size() + game.planks.size() + game.clouds.size() + game.rainbows.size() + game.life_pickups.size() + game.torches.size()
    check(game.underwater and met == 0 and kinds.size() == 2 and kinds.has("narwhal") and kinds.has("sea_mecha") and not game.squirrel.game_over, "only narwhals and sea bed walkers come along in 11b %s" % [kinds.keys()])
    var in_sea := {}
    for n: int in [10, 12]:
        _water_world(game, n)
        game.armored = true
        game.armor_hp = 3
        game._enter_underwater()
        var found := {}
        for i in 1500:
            game.invuln_timer = 1.0
            game.frame(dt)
            for e: Enemy in game.enemies:
                found[e.kind] = true
        in_sea[n] = found
    check(in_sea[10].keys() == ["narwhal"] and in_sea[12].has("sea_mecha") and in_sea[12].has("narwhal"), "...10b has narwhals only, 12b both")
    check(in_sea[12].has("piranha") and not kinds.has("piranha"), "...and piranhas swim in 12b only")
    _test_narwhal(game)
    _test_sea_mecha(game)
    _test_chests(game)
    _test_piranha(game)

    _water_world(game, 12)
    game.armored = true
    game.armor_hp = 3
    game.spawn_terrain_piece("puddle", 62.0)
    _water_frame(game)
    _through_fade(game)
    check(game.underwater and game._hud_state()["is_boss_run"] and game.boss == null, "run 12b is a boss run")
    _test_octopus(game)

    _water_world(game, 10)
    game.spawn_terrain_piece("puddle", 62.0)
    _water_frame(game)
    check(game.croc != null and game.fade_dir == 0 and not game.underwater, "without the armor the crocodile still has its meal")
    OS.set_environment("START_WITH_ARMOR", "1")
    game.new_game()
    check(game.armored and game.weapon == "harpoon", "START_WITH_ARMOR=1 starts the game in the Diver Armor")
    OS.set_environment("START_WITH_ARMOR", "")
    game.new_game()
    check(not game.armored, "...and not without it")
    Lang.current = "fr"
    check(Lang.t("DIVE!") == "PLONGÉE !" and Lang.t("RUN %db COMPLETE", [10]) == "MANCHE 10b TERMINÉE", "the dive is translated")
    Lang.current = "en"


## A quiet dive level of run 10 with the diver at height `at_y`.
func _sea(game: Node, at_y: float) -> void:
    _water_world(game, 10)
    game.armored = true
    game.armor_hp = 3
    game._enter_underwater()
    game.next_narwhal = 1e9
    game.next_sea_mecha = 1e9
    game.next_chest = 1e9
    game.next_piranha = 1e9
    game.squirrel.y = at_y


## A narwhal coming at a diver who swims as told: `swim` is called with the frame number and the
## narwhal. Returns the armor lost and the states the narwhal went through.
func _meet_narwhal(game: Node, at_y: float, from_y: float, swim: Callable) -> Dictionary:
    _sea(game, at_y)
    var n: Enemy = game._spawn_enemy("narwhal", from_y)
    var states: Array[String] = []
    for i in 260:
        swim.call(i, n)
        game.frame(1.0 / 60.0)
        if states.is_empty() or states.back() != n.ai_state:
            states.append(n.ai_state)
        if not game.enemies.has(n):
            break
    return {"lost": 3 - game.armor_hp, "states": states}


## The narwhal, the opponent of the dive levels.
func _test_narwhal(game: Node) -> void:
    print("narwhal")
    _sea(game, 300.0)
    var n: Enemy = game._spawn_enemy("narwhal", 200.0)
    check(n.hp == 4 and n.sprite != null and not game.squirrel.game_over, "a narwhal has 4 hp in run 10, and a picture")
    var hold := func(_i: int, _n: Enemy) -> void:
        game.squirrel.y = 330.0
        game.squirrel.velocity_y = -Squirrel.SWIM_SINK
    var still := _meet_narwhal(game, 330.0, 170.0, hold)
    check(still["states"] == ["swim", "aim", "charge"], "it swims in, aims, then charges %s" % [still["states"]])
    check(still["lost"] == 1, "a diver who holds the same depth is hit once (%d)" % still["lost"])
    var dodged: Array[int] = []
    for start: float in [200.0, 330.0, 460.0]:
        var stroked := [false]
        var dodge := func(i: int, whale: Enemy) -> void:
            if whale.ai_state != "charge":
                game.squirrel.y = start
                game.squirrel.velocity_y = 0.0
            elif start > 250.0:  # swim up and over it
                if not stroked[0] or i % 8 == 0:
                    game.do_jump()
                    stroked[0] = true
        dodged.append(_meet_narwhal(game, start, start - 40.0, dodge)["lost"])
    check(dodged == [0, 0, 0], "once it charges, swimming out of its way avoids it (top, middle, bed: %s)" % [dodged])
    _sea(game, 300.0)
    var target: Enemy = game._spawn_enemy("narwhal", 280.0)
    game.acorns = 10
    var coins: int = game.loadout.coins
    for i in 200:
        game.squirrel.y = 300.0
        game.squirrel.velocity_y = 0.0
        game.invuln_timer = 1.0
        if i % 12 == 0 and not target.defeated and target.x > 150.0:
            game.do_throw()
        game.frame(1.0 / 60.0)
    check(target.defeated and game.loadout.coins == coins + 8, "four harpoons defeat it, for 8 coins")
    _sea(game, 300.0)
    game.armor_hp = 1
    game._hurt()
    check(not game.armored and game.squirrel.swimming and game.underwater, "if the armor breaks down there, the squirrel swims on")
    var sq: Squirrel = game.squirrel
    var seen_kicks := {}
    for i in 80:
        game.invuln_timer = 1.0
        game.frame(1.0 / 60.0)
        seen_kicks[sq.sprite.texture] = true
    check(sq.is_swimmer() and not sq.diver and seen_kicks.size() == 2, "...in a wetsuit with fins and an oxygen bottle, kicking its legs (%d pictures)" % seen_kicks.size())
    check(absf(sq.sprite.scale.x * sq.sprite.texture.get_width() - Squirrel.SWIM_DRAW_W) < 0.5 and sq.muzzle_x() > sq.x + sq.w, "...drawn at its size, an acorn leaving from its nose")
    game.invuln_timer = 0.0
    game.health = 1
    game._hurt()
    for i in 300:
        game.frame(1.0 / 60.0)
        if not game.squirrel.game_over:
            break
    check(not game.squirrel.game_over and game.squirrel.swimming and game.underwater, "...and after losing a life it is back in the water")


## A quiet 12b whose clock has just run out, with the diver at height `at_y`.
func _octopus_fight(game: Node, at_y: float) -> void:
    _water_world(game, 12)
    game.armored = true
    game.armor_hp = 9
    game._enter_underwater()
    game.next_narwhal = 1e9
    game.next_sea_mecha = 1e9
    game.next_chest = 1e9
    game.next_piranha = 1e9
    game.squirrel.y = at_y
    game.run_time = Game.RUN_SECONDS - 0.01
    game.frame(1.0 / 60.0)
    game.frame(1.0 / 60.0)


## One frame with the diver held at height `at_y`.
func _hold(game: Node, at_y: float) -> void:
    game.squirrel.y = at_y
    game.squirrel.velocity_y = -Squirrel.SWIM_SINK
    game.frame(1.0 / 60.0)


## The octopus, boss of 12b.
func _test_octopus(game: Node) -> void:
    print("octopus boss (12b)")
    _octopus_fight(game, 300.0)
    var o: Enemy = game.boss
    check(o != null and o.kind == "boss_octopus" and o.hp == 24 and game.underwater and game.phase == "run", "the octopus swims in at the end of 12b, 24 hp")
    game.hud.refresh(game._hud_state())
    check(game.hud.run_label.text.begins_with("RUN 12b") and game.hud.run_label.text.ends_with("BOSS"), "...the HUD reads RUN 12b, BOSS (%s)" % game.hud.run_label.text)
    check(game.acorns >= Game.BOSS_AMMO and game.announce_text == "WARNING: BOSS!" and o.get_parent() == game.layers["front"], "...with a warning, and acorns topped up")
    var art := Enemy.private_art_available(Enemy.KINDS["boss_octopus"])
    check((o.sprite != null) == art, "...drawn with its art when installed, else by the game")
    game.next_narwhal = 0.0
    game.next_sea_mecha = 0.0
    var states: Array[String] = []
    var calm := {}
    var attack := {}
    var inks := {}
    var others := 0
    for i in 900:
        game.invuln_timer = 1.0
        _hold(game, 300.0)
        if states.is_empty() or states.back() != o.boss_state:
            states.append(o.boss_state)
        (attack if o.boss_state in ["ink", "lunge"] else calm)[o.frame_idx] = true
        for es: EnemyShot in game.enemy_shots:
            inks[es] = es.kind
        others = maxi(others, game.enemies.size() - 1)
    check(states.slice(0, 8) == ["enter", "hover", "warn", "ink", "hover", "warn", "lunge", "return"], "it arrives, hovers, and takes turns spitting ink and lunging %s" % [states.slice(0, 8)])
    var calm_frames := calm.keys()
    var attack_frames := attack.keys()
    calm_frames.sort()
    attack_frames.sort()
    check(calm_frames == [3, 4, 5] and attack_frames == [0, 1, 2], "frames 4-6 as it arrives and between attacks, 1-3 attacking %s %s" % [calm_frames, attack_frames])
    check(inks.size() >= 3 and inks.values().all(func(k: String) -> bool: return k == "ink"), "an ink attack is three blobs (%d spat)" % inks.size())
    check(others == 0, "the boss fights alone")

    var lost := {}
    for dodge: bool in [false, true]:
        for attack_name: String in ["ink", "lunge"]:
            _octopus_fight(game, 220.0)
            o = game.boss
            for i in 700:  # until the blink before that attack
                game.invuln_timer = 1.0
                _hold(game, 220.0)
                if o.boss_state == "warn" and o._octopus_attacks % 2 == (0 if attack_name == "ink" else 1):
                    break
            game._clear(game.enemy_shots)
            game.invuln_timer = 0.0
            var before: int = game.armor_hp
            var begun := false
            var at := 220.0
            for i in 260:
                if dodge:  # to the bed while it blinks; against ink, up and away once it has all been spat
                    at = 200.0 if attack_name == "ink" and begun and o.boss_state != "ink" else 460.0
                _hold(game, at)
                begun = begun or o.boss_state == attack_name
                if begun and o.boss_state == "hover" and game.enemy_shots.is_empty():  # (its ink has landed)
                    break
            lost["%s %s" % [attack_name, "dodging" if dodge else "still"]] = before - game.armor_hp
    check(lost["ink still"] >= 1 and lost["lunge still"] >= 1, "a diver who stays put is hit by the ink and by the lunge %s" % [lost])
    check(lost["lunge dodging"] == 0 and lost["ink dodging"] < lost["ink still"], "...swimming away avoids them")

    _octopus_fight(game, 300.0)
    game.acorns = Game.BOSS_AMMO
    for i in 200:
        game.invuln_timer = 1.0
        _hold(game, 300.0)
    check(game.rainbows.is_empty(), "with a full stock no acorns drift by")
    game.acorns = 0
    var got := 0
    for i in 600:
        game.invuln_timer = 1.0
        _hold(game, game.rainbows[0].y - 5.0 if not game.rainbows.is_empty() and not game.rainbows[0].collected else 300.0)
        got = maxi(got, game.acorns)
    check(got >= 10, "...short of them, rainbow acorns come to refill the harpoon gun (%d)" % got)
    o = game.boss
    game.acorns = 400
    for i in 1500:
        game.invuln_timer = 1.0
        var box: Rect2 = o.rect()
        _hold(game, clampf(box.get_center().y, Squirrel.SWIM_TOP, game.squirrel.ground_y))
        if i % 12 == 0 and not o.defeated:
            game.do_throw()
        if game.phase != "run":
            break
    check(o.defeated and game.phase == "run_complete" and game.complete_boss and game.complete_life, "harpoons defeat it: boss defeated, one more life")
    for i in 500:
        game.frame(1.0 / 60.0)
        if game.phase == "shop":
            break
    game._begin_next_run()
    check(game.run == 13 and not game.underwater and game.boss == null and game.squirrel.helmet, "...then the shop, and the moon")
    _through_fade(game)


## A walker coming along the sea bed of 11b at a diver who is at `depth.call(walker)`. Returns the
## armor lost, the states it went through, its poses while shooting and its pulses.
func _meet_mecha(game: Node, depth: Callable) -> Dictionary:
    _water_world(game, 11)
    game.armored = true
    game.armor_hp = 6
    game._enter_underwater()
    game.next_narwhal = 1e9
    game.next_sea_mecha = 1e9
    game.next_chest = 1e9
    game.next_piranha = 1e9
    var m: Enemy = game._spawn_enemy("sea_mecha")
    var states: Array[String] = []
    var poses: Array[int] = []
    var pulses := {}
    var grounded := true
    for i in 300:
        game.squirrel.y = depth.call(m)
        game.squirrel.velocity_y = -Squirrel.SWIM_SINK
        game.frame(1.0 / 60.0)
        if not game.enemies.has(m):
            break
        if states.is_empty() or states.back() != m.ai_state:
            states.append(m.ai_state)
        if m.ai_state == "shoot" and not poses.has(m.frame_idx):
            poses.append(m.frame_idx)
        if m.ai_state == "walk":
            grounded = grounded and m.frame_idx < 3
        grounded = grounded and is_equal_approx(m.y + m.h, Cfg.SOIL_Y)
        for es: EnemyShot in game.enemy_shots:
            pulses[es] = es.kind
    return {"lost": 6 - game.armor_hp, "states": states, "poses": poses, "pulses": pulses.values(), "grounded": grounded}


## A quiet 12b with the diver at height `at_y`.
func _piranha_sea(game: Node, at_y: float) -> void:
    _water_world(game, 12)
    game.armored = true
    game.armor_hp = 10
    game._enter_underwater()
    for key in ["next_narwhal", "next_piranha", "next_sea_mecha", "next_chest"]:
        game.set(key, 1e9)
    game.squirrel.y = at_y


## The piranha of 12b: it opens its mouth to bite, and a bite costs 2 points.
func _test_piranha(game: Node) -> void:
    print("piranha (12b)")
    _piranha_sea(game, 300.0)
    var p: Enemy = game._spawn_enemy("piranha", 300.0)
    check(p.hp == 4 and p.ai_state == "swim" and p.frame_idx == 0 and not p.jaws_active(), "a piranha has 4 hp in run 12, swims with its mouth shut and does not bite yet")
    check(p.bite_damage() == 2, "its bite costs 2 points")
    p.x = game.squirrel.x + game.squirrel.w + 150.0
    p.ai_timer = 0.0  # (ready to bite: its first wait is random)
    p.prev_x = p.x
    var states: Array[String] = [p.ai_state]
    var frames := {}
    for i in 150:
        game.squirrel.y = 300.0
        game.squirrel.velocity_y = -Squirrel.SWIM_SINK
        game.frame(1.0 / 60.0)
        if states.is_empty() or states[-1] != p.ai_state:
            states.append(p.ai_state)
        frames[p.frame_idx] = true
    check(states.slice(0, 3) == ["swim", "open", "swim"], "it swims, opens its mouth and snaps it shut %s" % [states])
    check(frames.has(0) and frames.has(1), "...showing both pictures, mouth closed and open")
    check(game.armor_hp == 8, "the bite takes 2 armor points (armor %d)" % game.armor_hp)
    _piranha_sea(game, 300.0)
    var closed: Enemy = game._spawn_enemy("piranha", 300.0)
    closed.ai_timer = 99.0  # never opens
    closed.x = game.squirrel.x + 20.0
    closed.prev_x = closed.x + 40.0
    for i in 30:
        game.squirrel.y = 300.0
        game.squirrel.velocity_y = -Squirrel.SWIM_SINK
        game.frame(1.0 / 60.0)
    check(game.armor_hp == 10 and closed.ai_state == "swim", "a closed mouth does no harm")
    _piranha_sea(game, 440.0)
    var chaser: Enemy = game._spawn_enemy("piranha", 160.0)
    var y0 := chaser.y
    for i in 40:
        game.squirrel.y = 440.0
        game.squirrel.velocity_y = -Squirrel.SWIM_SINK
        game.frame(1.0 / 60.0)
    check(chaser.y > y0 + 30.0, "it drifts down to the diver's depth (%.0f -> %.0f)" % [y0, chaser.y])
    _water_world(game, 12)
    game.health = 3
    game._hurt(2)
    check(game.health == 1 and not game.squirrel.game_over, "without the armor, 2 points leave 1 of 3 health")
    game.invuln_timer = 0.0
    game._hurt(2)
    check(game.squirrel.game_over, "...and a second bite is the end")
    _piranha_sea(game, 300.0)
    var hunted: Enemy = game._spawn_enemy("piranha", 300.0)
    game.acorns = 10
    game.weapon = "harpoon"
    for i in 60:
        game.squirrel.y = 300.0
        game.squirrel.velocity_y = 0.0
        game.invuln_timer = 1.0
        if i % 10 == 0 and not hunted.defeated and hunted.x > 150.0:
            game.do_throw()
        game.frame(1.0 / 60.0)
    check(hunted.defeated, "harpoons defeat it (4 hp)")
    _piranha_sea(game, 300.0)
    game.next_piranha = 0.0
    var seen := 0
    for i in 600:
        game.invuln_timer = 1.0
        game.squirrel.y = 300.0
        game.frame(1.0 / 60.0)
        for e: Enemy in game.enemies:
            if e.kind == "piranha":
                seen += 1
                break
    check(seen > 0, "they turn up in 12b")


## The walker on the sea bed of 11b and 12b.
func _test_sea_mecha(game: Node) -> void:
    print("sea bed walker")
    var high := _meet_mecha(game, func(_m: Enemy) -> float: return 240.0)
    check(high["states"].slice(0, 4) == ["walk", "aim", "shoot", "walk"] and high["grounded"], "it walks the sea bed, stops to aim and shoot, walks on %s" % [high["states"]])
    check(high["poses"] == [3, 4, 5] and high["pulses"] == ["pulse"], "...frames 1-3 walking, 4-6 shooting, one pulse")
    check(high["lost"] == 1, "its pulse finds a diver who stays where it aimed, high up (%d)" % high["lost"])
    var moved := [false]
    var dodge := func(m: Enemy) -> float:
        moved[0] = moved[0] or m.ai_state != "walk"
        return 320.0 if moved[0] else 220.0
    check(_meet_mecha(game, dodge)["lost"] == 0, "...and misses one who swims away while it blinks")
    var bed := _meet_mecha(game, func(m: Enemy) -> float: return 460.0 if m.ai_state == "walk" and m.x < 330.0 else 240.0 if m.x > 330.0 else 460.0)
    check(bed["lost"] >= 1, "walking into a diver on the bed costs armor")
    _water_world(game, 11)
    game.armored = true
    game.armor_hp = 3
    game._enter_underwater()
    game.next_narwhal = 1e9
    game.next_sea_mecha = 1e9
    game.next_chest = 1e9
    game.next_piranha = 1e9
    var m: Enemy = game._spawn_enemy("sea_mecha")
    check(m.hp == 5 and m.sprite != null, "a walker has 5 hp in run 11, and a picture")
    game.weapon = "harpoon"
    game.acorns = 20
    var coins: int = game.loadout.coins
    for i in 220:
        game.squirrel.y = 440.0
        game.squirrel.velocity_y = 0.0
        game.invuln_timer = 1.0
        if i % 10 == 0 and not m.defeated and m.x < Cfg.SCREEN_W:
            game.do_throw()
        game.frame(1.0 / 60.0)
    check(m.defeated and game.loadout.coins == coins + 12, "five harpoons from low down defeat it, for 12 coins")


## Swim on the sea bed until the chest has gone by, or for 400 frames. Returns the most acorns popping
## out seen at once.
func _swim_past(game: Node, chest: TreasureChest, at_y: float) -> int:
    var popped := 0
    for i in 400:
        _hold(game, at_y)
        popped = maxi(popped, game.popups.size())
        if not game.chests.has(chest):
            break
    return popped


## The treasure chests of the dive levels.
func _test_chests(game: Node) -> void:
    print("treasure chests")
    _sea(game, 250.0)
    game.next_chest = 0.0
    _hold(game, 250.0)
    check(game.chests.size() == 1 and is_equal_approx(game.chests[0].y + game.chests[0].h, Cfg.SOIL_Y) and not game.chests[0].collected, "a full treasure chest stands on the sea bed")
    var chest: TreasureChest = game.chests[0]
    var heaped: Texture2D = chest.picture
    check(heaped != null and heaped == TreasureChest.art(TreasureChest.FULL), "...holding its picture")
    game.next_chest = 1e9
    game.next_piranha = 1e9
    game.acorns = 3
    _swim_past(game, chest, 250.0)
    check(game.acorns == 3 and not game.chests.has(chest), "swimming over it takes nothing, and it scrolls away")
    _sea(game, 250.0)
    var bed: float = game.squirrel.ground_y
    chest = TreasureChest.new()
    chest.place(500.0, Cfg.SOIL_Y - chest.h)
    game.layers["planks"].add_child(chest)
    game.chests.append(chest)
    game.acorns = 3
    var coins: int = game.loadout.coins
    var seen := [false]
    var popped := 0
    for i in 400:
        _hold(game, bed)
        popped = maxi(popped, game.popups.size())
        if chest.collected and not seen[0]:
            seen[0] = true
            check(game.acorns == 3 + Game.ACORNS_PER_CHEST and Game.ACORNS_PER_CHEST == 12, "touching it gives 12 acorns (%d)" % game.acorns)
        if not game.chests.has(chest):
            break
    check(seen[0] and game.acorns == 15 and popped == Game.CHEST_POPUPS and game.loadout.coins == coins, "...once only, with acorns popping out, and no coins")
    check(chest.collected and chest.picture == TreasureChest.art(TreasureChest.EMPTY) and chest.picture != heaped, "...and it is left empty")
    _sea(game, 250.0)
    game.armor_hp = 1
    game._hurt()
    game.invuln_timer = 0.0
    game._spawn_chest()
    chest = game.chests[0]
    game.acorns = 0
    _swim_past(game, chest, bed)
    check(not game.armored and game.acorns == 12, "...also for a squirrel whose armor has broken")
    for n: int in [10, 11, 12]:
        _water_world(game, n)
        game.armored = true
        game.armor_hp = 3
        game._enter_underwater()
        game.run_time = 3.0  # about as soon as the first water hole can be fallen into
        var met := {}
        for i in 3600:
            game.invuln_timer = 1.0
            game.frame(1.0 / 60.0)
            for t: TreasureChest in game.chests:
                met[t] = true
            if game.phase != "run" or game.boss_spawned:
                break
        check(met.size() >= 4 and met.size() <= 5, "run %db has 4 or 5 chests (%d)" % [n, met.size()])
    _octopus_fight(game, 250.0)
    game.next_chest = 0.0
    for i in 60:
        game.invuln_timer = 1.0
        _hold(game, 250.0)
    check(game.boss != null and game.chests.is_empty(), "no chests turn up in the octopus fight")
    _water_world(game, 10)
    game.next_chest = 0.0
    for i in 60:
        _water_frame(game)
    check(not game.underwater and game.chests.is_empty(), "...nor on land")
    _sea(game, 250.0)
    game._spawn_chest()
    game._begin_next_run()
    check(game.chests.is_empty() and not game.underwater, "a chest does not follow into the next run")


## A quiet run `run_number` with nothing but the squirrel and the clouds taken away (water tests).
func _water_world(game: Node, run_number: int) -> void:
    game.new_game()
    game.run = run_number
    _quiet(game)
    game._clear(game.clouds)


## One frame of a water test: no new clouds drifting in.
func _water_frame(game: Node) -> void:
    game._clear(game.clouds)
    game.frame(1.0 / 60.0)


## Cross terrain `piece` jumping at the given frames. Returns {"dry": never fell in and got past it,
## "high": stood on a tier 2 plank}.
func _cross(game: Node, piece: String, jumps: Array) -> Dictionary:
    _water_world(game, 10)
    var start := 330.0
    game.spawn_terrain_piece(piece, start)
    var frames := int((start + Game.terrain_length(piece)) / game.scroll_speed) + 40
    var high := false
    for i in frames:
        if jumps.has(i):
            game.do_jump()
        _water_frame(game)
        if game.squirrel.game_over:
            return {"dry": false, "high": high}
        high = high or (game.squirrel.velocity_y == 0.0 and absf(game.squirrel.y + game.squirrel.h - Plank.TOPS[2]) < 1.0)
    return {"dry": true, "high": high}


## Look for jump timings (up to three) that cross `piece`; with `by_level_2`, over its level 2
## platform. Returns {"dry", "high", "jumps"}.
func _find_way(game: Node, piece: String, by_level_2: bool) -> Dictionary:
    var any_dry := false
    for a in range(0, 130, 3):
        if _cross(game, piece, [a])["dry"]:
            any_dry = true
            if not by_level_2:
                return {"dry": true, "high": false, "jumps": [a]}
        for b in range(a + 12, a + 70, 3):
            var two := _cross(game, piece, [a, b])
            if two["dry"] and (two["high"] or not by_level_2):
                return {"dry": true, "high": two["high"], "jumps": [a, b]}
            if by_level_2 and two["high"]:  # up there: a third jump to get past what grows on it
                for c in range(b + 16, b + 90, 4):
                    if _cross(game, piece, [a, b, c])["dry"]:
                        return {"dry": true, "high": true, "jumps": [a, b, c]}
    return {"dry": any_dry, "high": false, "jumps": []}


## Run 12 with its boss just arrived, nothing else on screen.
func _alien_world(game: Node) -> Enemy:
    _water_world(game, 12)
    game.run_time = Game.RUN_SECONDS
    _water_frame(game)
    return game.boss


## Step (the squirrel blinking, so nothing hurts it) until the alien is in `state`. False if never.
func _until(game: Node, boss: Enemy, state: String) -> bool:
    for i in 900:
        if boss.boss_state == state:
            return true
        game.invuln_timer = 1.0
        _water_frame(game)
    return false


## The alien in its flying machine, boss of run 12.
func _test_alien(game: Node) -> void:
    print("alien boss (run 12)")
    var boss := _alien_world(game)
    check(boss != null and boss.kind == "boss_alien" and boss.flies() and boss.hp == 24, "the alien flies in at the end of run 12, 24 hp")
    check(_until(game, boss, "low"), "it comes in low")
    var low_bottom := boss.rect().end.y
    check(low_bottom < Cfg.SOIL_Y and low_bottom > Cfg.SOIL_Y - 20.0 and boss.rect().end.x <= Cfg.SCREEN_W, "...hovering just above the ground (%.0f px)" % (Cfg.SOIL_Y - low_bottom))
    game.acorns = 5
    game.weapon = "acorn"
    var before := boss.hp
    game.do_throw()
    for i in 90:
        game.invuln_timer = 1.0
        _water_frame(game)
    check(boss.hp == before - 1, "an acorn thrown from the ground hits it while it is low")

    # a whole minute of it: what it does, and where
    boss = _alien_world(game)
    var states: Array[String] = []
    var bombs := 0
    var bombs_low := 0
    var highest_bottom := 0.0   # lowest the body gets while it is high up (bombing or flying back)
    var wrong_frames := 0
    var leftmost := 9999.0
    var known := {}
    var landings: Array[float] = []
    for i in 3000:
        game.invuln_timer = 1.0
        _water_frame(game)
        if states.is_empty() or states[-1] != boss.boss_state:
            states.append(boss.boss_state)
        if boss.boss_state in ["bomb", "return"]:
            highest_bottom = maxf(highest_bottom, boss.rect().end.y)
        if (boss.boss_state == "bomb") != (boss.frame_idx >= 3):
            wrong_frames += 1
        leftmost = minf(leftmost, boss.x)
        for es: EnemyShot in game.enemy_shots:
            if not known.has(es.get_instance_id()):
                known[es.get_instance_id()] = true
                if es.kind == "bomb":
                    bombs += 1
                    if boss.boss_state != "bomb":
                        bombs_low += 1
                elif es.kind == "flames":
                    landings.append(es.x)
    check(states.slice(0, 7) == ["enter", "low", "climb", "bomb", "return", "sink", "low"], "it flies low, climbs, bombs, comes back and sinks again %s" % [states.slice(0, 7)])
    var jump_reach: float = game.squirrel.ground_y + 20.0 - 133.2
    check(highest_bottom < jump_reach - 50.0, "high up it is out of reach from the ground, even with a jump (its body ends at y %.0f)" % highest_bottom)
    check(bombs >= 6 and bombs_low == 0, "it drops bombs only on its bombing runs (%d)" % bombs)
    check(wrong_frames == 0, "frames 1-3 while flying, 4-6 while dropping bombs")
    check(landings.size() >= 6 and landings.min() > 150.0, "its bombs leave fire on the ground, all ahead of the squirrel (nearest %.0f)" % (landings.min() if not landings.is_empty() else 0.0))
    check(leftmost > 150.0, "the machine itself never reaches the squirrel (leftmost %.0f)" % leftmost)

    # the fire: it hurts, but every patch can be jumped over, angry alien included
    for angry: bool in [false, true]:
        boss = _alien_world(game)
        boss.enraged = angry
        game.invuln_timer = 0.0
        var jumped := 0
        var hurt := false
        for i in 3000:
            game.run_time = Game.RUN_SECONDS
            var front: float = game.squirrel.x + game.squirrel.w
            for es: EnemyShot in game.enemy_shots:
                if es.kind == "flames" and es.x - front < 30.0 and es.x > front - 10.0 and game.squirrel.y >= game.squirrel.ground_y - 0.5:
                    game.do_jump()
                    jumped += 1
                    break
            _water_frame(game)
            if game.squirrel.game_over or game.invuln_timer > 0.0:
                hurt = true
                break
        check(not hurt and jumped >= 6, "jumping each fire gets through the %sfight (%d jumps)" % ["angry " if angry else "", jumped])
    boss = _alien_world(game)
    game.invuln_timer = 0.0
    var burnt := false
    for i in 900:
        _water_frame(game)
        if game.squirrel.game_over:
            burnt = true
            break
    check(burnt, "standing still, the squirrel gets burnt")

    # a bomb can be shot down: no fire then
    boss = _alien_world(game)
    check(_until(game, boss, "low"), "...")
    game._clear(game.enemy_shots)
    var bomb := EnemyShot.create("bomb", 300.0, 470.0)
    game.layers["shots"].add_child(bomb)
    game.enemy_shots.append(bomb)
    bomb.gravity = 0.0
    bomb.vx = 0.0
    bomb.y = game.squirrel.ground_y + 10.0
    game.acorns = 5
    game.do_throw()
    for i in 60:
        game.invuln_timer = 1.0
        _water_frame(game)
    check(not game.enemy_shots.has(bomb) and not game.enemy_shots.any(func(es): return es.kind == "flames"), "an acorn shoots a bomb down, and no fire is left")

    # beating it ends the run
    boss = _alien_world(game)
    _until(game, boss, "low")
    game._damage_enemy(boss, boss.hp)
    for i in 200:
        game.invuln_timer = 1.0
        _water_frame(game)
    check(game.phase == "run_complete" and game.complete_boss, "beating the alien completes run 12")
    game.new_game()


## `n` frames with nothing around.
func _gust_frames(game: Node, n: int) -> void:
    for i in n:
        game.frame(1.0 / 60.0)


## A fresh quiet run with the Acorn Gust, `weapon` in hand and `ammo` acorns.
func _gust_world(game: Node, weapon: String, ammo: int) -> void:
    game.new_game()
    game.loadout.gust = true
    _quiet(game)
    game.weapon = weapon
    game.acorns = ammo


func _test_acorn_gust(game: Node) -> void:
    print("acorn gust")
    game.new_game()
    var p: Loadout = game.loadout
    var row := func() -> Dictionary:
        return game._shop_rows().filter(func(r: Dictionary) -> bool: return r["id"] == Shop.GUST_ROW)[0]
    check(not p.gust, "a new game has no Acorn Gust")
    p.coins = 99
    check(not row.call()["enabled"] and Shop.activate(p, Shop.GUST_ROW) == "Not enough coins." and not p.gust and p.coins == 99, "the Acorn Gust cannot be had for 99 coins")
    p.coins = 130
    check(row.call()["enabled"] and row.call()["status"] == "100 coins", "...it costs 100")
    check(Shop.activate(p, Shop.GUST_ROW) == "Bought Acorn Gust!" and p.gust and p.coins == 30 and p.equipped == "acorn", "buying it keeps the weapon in hand")
    p.coins = 500
    check(Shop.activate(p, Shop.GUST_ROW) == "You already have the Acorn Gust." and p.coins == 500 and not row.call()["enabled"] and row.call()["status"] == "OWNED", "...and is bought only once")
    game.start_run()
    game.start_run()
    check(game.loadout.gust, "...and stays for the following runs")

    _gust_world(game, "acorn", 10)
    game.do_throw()
    check(game.shots.size() == 1 and game.acorns == 9, "one throw: the first acorn leaves at once")
    _gust_frames(game, 4)
    check(game.shots.size() == 1, "...the next one is not simultaneous")
    _gust_frames(game, 5)
    check(game.shots.size() == 2 and game.acorns == 8, "...it follows shortly")
    _gust_frames(game, 30)
    check(game.shots.size() == 3 and game.acorns == 7 and game.gust_queue.is_empty(), "3 acorns in a row, 3 ammo, then it stops")
    check(game.shots[0].x > game.shots[1].x and game.shots[1].x > game.shots[2].x, "...one behind the other")
    var hud: Dictionary = game._hud_state()
    check(hud["gust"] and hud["weapon_ammo"] == 3, "the HUD shows what a gust costs")

    _gust_world(game, "spread", 20)
    game.do_throw()
    check(game.shots.size() == 3, "with Triple Acorn: a fan at once")
    _gust_frames(game, 30)
    check(game.shots.size() == 9 and game.acorns == 11, "...three fans in a row: 9 acorns for 9 ammo")
    check(game._hud_state()["weapon_ammo"] == 9, "...as the HUD says")

    _gust_world(game, "spread", 4)
    game.do_throw()
    _gust_frames(game, 30)
    check(game.shots.size() == 4 and game.acorns == 0 and game.gust_queue.is_empty(), "short of ammo: a fan, a single acorn, and no third volley")

    _gust_world(game, "homing", 10)
    game.do_throw()
    _gust_frames(game, 30)
    check(game.shots.size() == 3 and game.acorns == 4, "the Homing Acorn gusts too")

    _gust_world(game, "chestnut", 10)
    game.do_throw()
    _gust_frames(game, 30)
    check(game.shots.size() == 3 and game.acorns == 7, "with chestnuts equipped the throw key gusts plain acorns")

    for other: String in ["boomerang", "pinecone"]:
        _gust_world(game, other, 10)
        game.do_throw()
        _gust_frames(game, 20)
        check(game.shots.size() == 1 and game.gust_queue.is_empty() and not game._hud_state()["gust"], "%s is thrown once" % other)

    game.new_game()
    game.loadout.gust = true
    game.loadout.armor_ready = true
    _quiet(game)
    game.acorns = 10
    game.do_throw()
    _gust_frames(game, 20)
    check(game.armored and game.shots.size() == 1 and game.acorns == 9, "the diver's harpoon is fired once")

    _gust_world(game, "acorn", 10)
    game.do_throw()
    game.do_throw()
    _gust_frames(game, 30)
    check(game.shots.size() == 6 and game.acorns == 4, "two quick presses: two whole gusts")

    _gust_world(game, "acorn", 10)
    game.do_throw()
    game.pause()
    _gust_frames(game, 30)
    check(game.shots.size() == 1, "a paused game holds the gust")
    game.resume()
    _gust_frames(game, 30)
    check(game.shots.size() == 3, "...which goes on afterwards")

    _gust_world(game, "acorn", 10)
    game.do_throw()
    game.squirrel.game_over = true
    _gust_frames(game, 30)
    check(game.shots.size() <= 1 and game.acorns == 9 and game.gust_queue.is_empty(), "being knocked out cuts the gust short")

    _gust_world(game, "acorn", 10)
    game.do_throw()
    game.start_run()
    check(game.gust_queue.is_empty(), "nothing is left over for the next run")
    game.new_game()
    check(not game.loadout.gust, "a new game loses the Acorn Gust")
    Lang.current = "fr"
    check(Lang.t("Acorn Gust") == "Rafale de glands" and Lang.t("%s + Gust", ["Gland"]) == "Gland + rafale" and row.call()["detail"].begins_with("Pour toute"), "the Acorn Gust is translated")
    Lang.current = "en"


## A fresh quiet run with the Bee Protectors bought `times` times.
func _bee_world(game: Node, times: int) -> void:
    game.new_game()
    game.loadout.coins = Weapons.BEE_PRICE * times
    for i in times:
        game.loadout.buy_bees()
    _quiet(game)


## A skunk tough enough to outlast several touches.
func _tough(e: Enemy) -> Enemy:
    e.hp = 20
    e.max_hp = 20
    return e


## An opponent put right on bee `i`.
func _on_bee(game: Node, kind: String, i: int) -> Enemy:
    var e: Enemy = game._spawn_enemy(kind)
    var by: Vector2 = game.bees.bee_position(i) - e.rect().get_center()
    e.x += by.x
    e.y += by.y
    e.prev_x = e.x
    return e


func _test_bee_protectors(game: Node) -> void:
    print("bee protectors")
    game.new_game()
    var p: Loadout = game.loadout
    var row := func() -> Dictionary:
        return game._shop_rows().filter(func(r: Dictionary) -> bool: return r["id"] == Shop.BEE_ROW)[0]
    _quiet(game)
    check(p.bee_level == 0 and p.bees_alive() == 0 and not game.bees.visible, "a new game has no bees")
    p.coins = 119
    check(not row.call()["enabled"] and Shop.activate(p, Shop.BEE_ROW) == "Not enough coins." and p.coins == 119, "the Bee Protectors cannot be had for 119 coins")
    p.coins = 250
    check(row.call()["status"] == "120 coins" and Shop.activate(p, Shop.BEE_ROW) == "Bought Bee Protectors!" and p.coins == 130, "...they cost 120")
    check(p.bee_level == 1 and p.bee_life_text() == "10/10/10" and p.bees_alive() == 3, "3 bees of 10 life points each")
    check(row.call()["enabled"] and row.call()["name"].contains("10/10/10"), "...and can be bought again")
    check(Shop.activate(p, Shop.BEE_ROW) == "Bought Bee Protectors!" and p.bee_level == 2 and p.bee_life_text() == "20/20/20", "a second purchase: 10 more life points each, 2 damage")
    p.bee_hp.assign([3, 0, 10])
    p.coins = 120
    p.buy_bees()
    check(p.bee_level == 3 and p.bee_life_text() == "13/10/20", "buying again tops the wounded up and brings a fallen bee back")

    _bee_world(game, 1)
    check(game.bees.visible and game.bees.alive == [true, true, true], "the bees come out with the run")
    game.squirrel.y = 200.0  # high up: the whole circle is clear of the ground
    game._update_bees(0.0)
    var mid: Vector2 = game.squirrel.rect().get_center()
    var at: Array = [game.bees.bee_position(0), game.bees.bee_position(1), game.bees.bee_position(2)]
    check(at.all(func(v: Vector2) -> bool: return absf(v.distance_to(mid) - BeeGuard.RADIUS) < 0.01), "they are on a circle round the squirrel")
    check(range(3).all(func(i: int) -> bool: return absf(absf((at[i] - mid).angle_to(at[(i + 1) % 3] - mid)) - TAU / 3.0) < 0.001), "...120 degrees apart")
    game._update_bees(0.25)
    check(game.bees.bee_position(0).distance_to(at[0]) > 20.0 and absf(game.bees.bee_position(0).distance_to(mid) - BeeGuard.RADIUS) < 0.01, "...and fly round")
    _bee_world(game, 1)
    var lowest := 0.0
    for i in 90:
        game.frame(1.0 / 60.0)
        for k in 3:
            lowest = maxf(lowest, game.bees.bee_rect(k).end.y)
    check(lowest <= Cfg.SOIL_Y + 0.01 and game.bees.visible, "on the ground they skim it instead of digging in")

    _bee_world(game, 1)
    game.loadout.bee_hp.assign([10, 0, 0])
    var skunk := _tough(_on_bee(game, "skunk", 0))
    var hp := skunk.hp
    game._update_bees(0.0)
    check(game.loadout.bee_hp[0] == 9 and skunk.hp == hp - 1, "a touch costs the bee 1 point and the opponent 1")
    game._update_bees(0.0)
    check(game.loadout.bee_hp[0] == 9 and skunk.hp == hp - 1, "...once, not at every tick")
    game.bees._time += BeeGuard.REHIT
    game._update_bees(0.0)
    check(game.loadout.bee_hp[0] == 8 and skunk.hp == hp - 2, "...again if the contact lasts")

    _bee_world(game, 3)
    game.loadout.bee_hp.assign([10, 0, 0])
    skunk = _tough(_on_bee(game, "skunk", 0))
    hp = skunk.hp
    game._update_bees(0.0)
    check(game.loadout.bee_hp[0] == 9 and skunk.hp == hp - 3, "bought three times: 3 damage, the bee still loses 1")

    _bee_world(game, 1)
    game.loadout.bee_hp.assign([1, 0, 0])
    var bird := _on_bee(game, "bird", 0)
    game._update_bees(0.0)
    check(bird.defeated and game.score == 1 and game.loadout.coins == Enemy.KINDS["bird"]["coins"], "a bee's kill pays like any other")
    check(game.loadout.bees_alive() == 0 and not game.bees.alive[0], "a bee without life points is gone")
    bird = _on_bee(game, "bird", 0)
    game._update_bees(0.0)
    check(not bird.defeated and not game.bees.visible, "...and protects no more")

    _bee_world(game, 1)
    game.loadout.bee_hp.assign([10, 0, 0])
    bird = _on_bee(game, "bird", 0)
    game.ridden = bird
    game._update_bees(0.0)
    check(not bird.defeated and game.loadout.bee_hp[0] == 10, "the bird being ridden is left alone")
    game.ridden = null
    var mole := _on_bee(game, "mole", 0)
    mole.underground = true
    bird.active = false
    game._update_bees(0.0)
    check(game.loadout.bee_hp[0] == 10, "a mole underground is out of reach")

    _bee_world(game, 1)  # in real frames: an opponent walking in is met by the bees
    skunk = _tough(game._spawn_enemy("skunk"))
    skunk.x = 180.0
    skunk.prev_x = skunk.x
    hp = skunk.hp
    for i in 60:
        game.invuln_timer = 1.0
        game.frame(1.0 / 60.0)
    var lost: int = 30 - (game.loadout.bee_hp[0] + game.loadout.bee_hp[1] + game.loadout.bee_hp[2])
    check(lost > 0 and hp - skunk.hp == lost, "a skunk walking through the bees loses what they lose (%d)" % lost)

    var wounds: String = game.loadout.bee_life_text()
    game.start_run()
    check(game.loadout.bee_life_text() == wounds and game.bees.visible, "the bees keep their wounds for the next run")
    var turn: float = game.bees.angle
    game.pause()
    game.frame(1.0 / 60.0)
    check(game.bees.angle == turn, "a paused game holds them")
    game.resume()
    game.squirrel.game_over = true
    game.frame(1.0 / 60.0)
    check(not game.bees.visible, "they are hidden while the squirrel is knocked out")
    var hud: Dictionary = game._hud_state()
    check(hud["bees"] == 3 and hud["bee_life"] == wounds, "the HUD shows their life points")
    game.new_game()
    check(game.loadout.bee_level == 0 and game.loadout.bees_alive() == 0 and not game.bees.visible, "a new game loses them")
    Lang.current = "fr"
    check(Lang.t("Bee Protectors") == "Abeilles protectrices" and row.call()["detail"].begins_with("3 abeilles"), "the Bee Protectors are translated")
    game.loadout.coins = 120
    game.loadout.buy_bees()
    check(row.call()["detail"].begins_with("Tes abeilles"), "...also once owned")
    Lang.current = "en"


## Run 12 with one spaceman at `x`, about to act: `jump` says whether its first move is a jump.
func _spaceman_world(game: Node, x: float, jump: bool) -> Enemy:
    _water_world(game, 12)
    var man: Enemy = game._spawn_enemy("spaceman")
    man.x = x
    man.prev_x = x
    man._jump_next = jump
    man.ai_timer = 0.0
    man.sync()
    return man


## Step a spaceman world (the squirrel blinking) until the spaceman has fired. Returns the bolt.
func _first_bolt(game: Node) -> EnemyShot:
    for i in 200:
        game.invuln_timer = 1.0
        _water_frame(game)
        for es: EnemyShot in game.enemy_shots:
            if es.kind == "bolt":
                return es
    return null


## A platform of `kind` and `tier` at `x`.
func _plank(game: Node, kind: String, tier: int, x: float) -> Plank:
    var pl := Plank.new()
    pl.setup(kind, tier, x)
    game.layers["planks"].add_child(pl)
    game.planks.append(pl)
    return pl


## Put the spaceman on `pl`, its middle `inside` px from the platform's left end.
func _perch(man: Enemy, pl: Plank, inside: float) -> void:
    man.x += pl.x + inside - man.rect().get_center().x
    man.prev_x = man.x
    man.y = pl.y - man.h
    man.perch = pl
    man.ai_timer = 999.0
    man.sync()


## Step (the squirrel blinking) until the spaceman is on its feet again: on `top` (a y). False if never.
func _lands_on(game: Node, man: Enemy, top: float) -> bool:
    var flew := false
    for i in 120:
        game.invuln_timer = 1.0
        _water_frame(game)
        if man.ai_state == "jump":
            flew = true
        elif flew:
            return absf(man.y + man.h - top) < 0.5
    return false


## The spaceman and the platforms.
func _test_spaceman_platforms(game: Node) -> void:
    print("the spaceman on the platforms")
    for tier: int in [1, 2]:
        var man := _spaceman_world(game, 680.0, false)
        man.ai_timer = 999.0
        var pl := _plank(game, "long", tier, 450.0)
        var up := _lands_on(game, man, Plank.TOPS[tier])
        check(up and man.perch == pl, "it jumps up onto a level %d platform ahead and lands on it (feet at y %.0f)" % [tier, man.y + man.h])
        man.ai_timer = 999.0
        var inside: float = man.rect().get_center().x - pl.x
        for i in 20:
            game.invuln_timer = 1.0
            _water_frame(game)
        check(man.perch == pl and absf(man.y + man.h - pl.y) < 0.5 and man.rect().get_center().x - pl.x < inside - 10.0, "...stays up there and walks along it")

    var walker := _spaceman_world(game, 600.0, false)
    var low := _plank(game, "long", 1, 400.0)
    _perch(walker, low, 12.0)
    check(_lands_on(game, walker, Cfg.SOIL_Y) and walker.perch == null, "off the end of a platform it floats down to the ground")

    walker = _spaceman_world(game, 600.0, false)
    low = _plank(game, "long", 1, 300.0)
    var high := _plank(game, "long", 2, 500.0)
    _perch(walker, high, 12.0)
    check(_lands_on(game, walker, Plank.TOPS[1]) and walker.perch == low, "...or onto the platform below")

    walker = _spaceman_world(game, 600.0, false)
    low = _plank(game, "long", 1, 450.0)
    _perch(walker, low, 150.0)
    _water_frame(game)
    game._drop(game.planks, low)
    check(_lands_on(game, walker, Cfg.SOIL_Y), "if its platform goes, it comes down")

    check(walker.get_parent() == game.layers["front"], "it is drawn in front of the clouds (level 2 reaches into them)")

    # it fights from up there
    walker = _spaceman_world(game, 600.0, false)
    low = _plank(game, "long", 2, 470.0)
    _perch(walker, low, 180.0)
    walker.ai_timer = 0.0
    var bolt := _first_bolt(game)
    check(bolt != null and walker.perch == low and walker.ai_state == "run" and bolt.vy > 1.0, "from a platform it shoots down at the squirrel")

    # the lake with its platforms: over the water by way of them
    _water_world(game, 12)
    game.spawn_terrain_piece("lake", 450.0)
    game._clear(game.enemies)
    var crosser: Enemy = game._spawn_enemy("spaceman")
    crosser.x = 860.0
    crosser.prev_x = crosser.x
    crosser.ai_timer = 999.0
    var tops: Array[float] = []
    var wet := 0
    for i in 130:
        game.invuln_timer = 1.0
        _water_frame(game)
        if not crosser.active or not game.enemies.has(crosser):
            break
        crosser.ai_timer = 999.0
        if crosser.perch != null:
            if tops.is_empty() or tops[-1] != crosser.perch.y:
                tops.append(crosser.perch.y)
        elif crosser.ai_state != "jump" and game.water_at(crosser.rect().get_center().x) != null:
            wet += 1
    check(not tops.is_empty() and tops[0] == Plank.TOPS[2] and wet == 0, "at the lake it goes by the platforms, dry (stood at y %s)" % [tops])
    game.new_game()


## The spaceman of run 12, in the mole's place.
func _test_spaceman(game: Node) -> void:
    print("the spaceman (run 12)")
    var cast: Array = Game.kinds_for_run(12)
    check(cast.has("spaceman") and not cast.has("mole"), "run 12: the spaceman instead of the mole %s" % [cast])
    check(Game.kinds_for_run(3).has("mole") and Game.kinds_for_run(21).has("mole") and not Game.kinds_for_run(3).has("spaceman") \
        and not Game.kinds_for_run(10).has("spaceman") and not Game.kinds_for_run(11).has("spaceman"), "elsewhere the mole stays, and no spaceman")

    # walking, with its art and drawn without it
    for drawn: bool in [false, true]:
        var walker := _spaceman_world(game, 700.0, false)
        if drawn:
            walker.cfg = Enemy.KINDS["spaceman"]
            if walker.sprite != null:
                walker.sprite.free()
                walker.sprite = null
        walker.ai_timer = 999.0
        var strides := {}
        for i in 60:
            game.invuln_timer = 1.0
            _water_frame(game)
            strides[walker.frame_idx] = true
        var seen_frames: Array = strides.keys()
        seen_frames.sort()
        check(seen_frames == [0, 1, 2, 3], "walking loops frames 1-4%s %s" % [" (drawn)" if drawn else "", seen_frames])

    # attacking: stops and blinks, runs, a bolt per stride
    var man := _spaceman_world(game, 600.0, false)
    check(man.hp == 4 and man.frame_idx == 0 and absf(man.y + man.h - Cfg.SOIL_Y) < 0.5, "it walks on the ground, as tough as the mole was (%d hp)" % man.hp)
    var states: Array[String] = []
    var run_frames := {}
    var shot_frames: Array[int] = []
    var known := {}
    for i in 110:
        game.invuln_timer = 1.0
        _water_frame(game)
        if states.is_empty() or states[-1] != man.ai_state:
            states.append(man.ai_state)
        if man.ai_state == "run":
            run_frames[man.frame_idx] = true
        for es: EnemyShot in game.enemy_shots:
            if es.kind == "bolt" and not known.has(es.get_instance_id()):
                known[es.get_instance_id()] = true
                shot_frames.append(man.frame_idx)
    check(states.slice(0, 3) == ["aim", "run", "walk"], "it warns, runs and walks on %s" % [states])
    check(run_frames.keys() == [8, 9, 10, 11], "running shows frames 9-12 %s" % [run_frames.keys()])
    check(shot_frames == [9, 9], "...and fires with the blaster levelled, once a stride %s" % [shot_frames])

    # its bolts hurt, can be jumped over and can be shot down
    man = _spaceman_world(game, 600.0, false)
    var bolt := _first_bolt(game)
    game._drop(game.enemies, man)  # (only the bolt from here)
    game.invuln_timer = 0.0
    var health: int = game.health
    for i in 90:
        _water_frame(game)
    check(bolt != null and game.health == health - 1, "a bolt hurts a squirrel that stands still")
    man = _spaceman_world(game, 600.0, false)
    bolt = _first_bolt(game)
    game._drop(game.enemies, man)
    game.invuln_timer = 0.0
    health = game.health
    var jumped := false
    for i in 90:
        if not jumped and bolt.x - (game.squirrel.x + game.squirrel.w) < 80.0:
            game.do_jump()
            jumped = true
        _water_frame(game)
    check(jumped and game.health == health and not game.squirrel.game_over, "...and misses one that jumps")
    man = _spaceman_world(game, 600.0, false)
    bolt = _first_bolt(game)
    game._drop(game.enemies, man)
    game.acorns = 5
    game.weapon = "acorn"
    bolt.vx = 0.0
    bolt.vy = 0.0
    bolt.x = 300.0
    bolt.y = game.squirrel.y + 22.0
    game.do_throw()
    for i in 40:
        game.invuln_timer = 1.0
        _water_frame(game)
    check(not game.enemy_shots.has(bolt), "an acorn shoots a bolt down")

    # jumping: floaty, with a shot on the way
    man = _spaceman_world(game, 700.0, true)
    var air_ticks := 0
    var highest := 0.0
    var air_frames := {}
    var air_bolts := 0
    var ground_bolts := 0
    var aimed_down := false
    known = {}
    for i in 100:
        game.invuln_timer = 1.0
        _water_frame(game)
        if man.ai_state == "jump":
            air_ticks += 1
            air_frames[man.frame_idx] = true
            highest = maxf(highest, man.base_y - man.y)
        for es: EnemyShot in game.enemy_shots:
            if es.kind == "bolt" and not known.has(es.get_instance_id()):
                known[es.get_instance_id()] = true
                if man.ai_state == "jump" and man.y < man.base_y - 50.0:
                    air_bolts += 1
                    aimed_down = es.vy > 0.5 and es.vx < 0.0
                else:
                    ground_bolts += 1
        if air_ticks > 0 and man.ai_state != "jump":
            break
    var squirrel_ticks := 2.0 * -Cfg.JUMP_STRENGTH / Cfg.GRAVITY
    check(air_ticks > squirrel_ticks * 1.5 and highest > 100.0 and highest < 135.0, "its jump floats: %d ticks in the air (the squirrel's: %d), %.0f px high" % [air_ticks, int(squirrel_ticks), highest])
    check(air_frames.keys() == [4, 5, 6, 7], "jumping shows frames 5-8 %s" % [air_frames.keys()])
    check(air_bolts == 1 and ground_bolts == 0 and aimed_down, "it shoots once in mid-air, down at the squirrel")
    check(absf(man.y - man.base_y) < 0.5 and man.ai_state == "walk", "and lands back on its feet")

    # over the water: a puddle, and the wide lake
    for piece: Array in [["puddle", 500.0], ["lake", 450.0]]:
        _water_world(game, 12)
        game.spawn_terrain_piece(piece[0], piece[1])
        game._clear(game.enemies)  # (the lake's plant)
        game._clear(game.planks)   # (the water alone; the platforms come further down)
        var hole: WaterHole = game.water[0]
        man = game._spawn_enemy("spaceman")
        man.x = hole.x + hole.w + 30.0 - man.hit_dx()
        man.prev_x = man.x
        man.ai_timer = 999.0  # no move of its own: only the water makes it jump
        man.sync()
        var leapt := false
        var landed := false
        var wet := false
        for i in 150:
            game.invuln_timer = 1.0
            _water_frame(game)
            if man.ai_state == "jump":
                leapt = true
            elif leapt:
                landed = true
                break
            else:
                wet = wet or hole.covers(man.rect().get_center().x)
        check(leapt and landed and not wet and man.rect().end.x <= hole.x + 1.0, "it leaps over the %s (%d px of water) and lands beyond it (%.0f px to spare)" % [piece[0], int(hole.w), hole.x - man.rect().end.x])

    # a few whole runs: it turns up, attacks, jumps, and never stands on water
    var seen := {}
    var did := {"jump": 0, "run": 0, "bolt": 0, "over_water": 0, "perched": 0}
    var wading := 0
    known = {}
    for attempt in 4:
        game.new_game()
        game.run = 12
        game.start_run()
        var before := {}
        for i in 3300:
            game.run_time = 0.0
            game.squirrel.reset()
            game.squirrel.y = 20.0
            game.invuln_timer = 1.0
            game.frame(1.0 / 60.0)
            for e: Enemy in game.enemies:
                if e.kind != "spaceman":
                    continue
                var id := e.get_instance_id()
                seen[id] = true
                if before.get(id, "") != e.ai_state and did.has(e.ai_state):
                    did[e.ai_state] += 1
                before[id] = e.ai_state
                if e.perch != null:
                    if not known.has(["perch", id, e.perch.get_instance_id()]):
                        known[["perch", id, e.perch.get_instance_id()]] = true
                        did["perched"] += 1
                    continue
                var under: WaterHole = game.water_at(e.rect().get_center().x)
                if under != null:
                    if e.ai_state != "jump":
                        wading += 1
                    elif not known.has([id, under.get_instance_id()]):
                        known[[id, under.get_instance_id()]] = true
                        did["over_water"] += 1
            for es: EnemyShot in game.enemy_shots:
                if es.kind == "bolt" and not known.has(es.get_instance_id()):
                    known[es.get_instance_id()] = true
                    did["bolt"] += 1
    check(seen.size() >= 12 and did["jump"] >= 4 and did["run"] >= 4 and did["bolt"] >= 8 and did["perched"] >= 6, "over 4 runs: %d spacemen, %s" % [seen.size(), did])
    check(wading == 0, "none ever walks on the water (%d ticks)" % wading)
    game.new_game()


## A crocodile of run `run_number` at `x`, with a puddle of water at `water_x` (< 0: none).
func _croco_world(game: Node, run_number: int, x: float, water_x: float) -> Enemy:
    _water_world(game, run_number)
    if water_x >= 0.0:
        game.spawn_terrain_piece("puddle", water_x)
    var croc: Enemy = game._spawn_enemy("croco")
    croc.x = x
    croc.prev_x = x
    croc.sync()
    return croc


## The crocodiles of runs 10-12, in the skunk's place: they swim.
func _test_swimmer(game: Node) -> void:
    print("swimming crocodiles (runs 10-12)")
    for wr in [10, 11, 12]:
        var cast: Array = Game.kinds_for_run(wr)
        check(cast.has("croco") and not cast.has("skunk"), "run %d: crocodiles instead of skunks %s" % [wr, cast])
    check(Game.kinds_for_run(1).has("skunk") and Game.kinds_for_run(25).has("skunk") and not Game.kinds_for_run(25).has("croco"), "elsewhere the skunk stays")

    # into the puddle, across, and out again
    var croc := _croco_world(game, 10, 720.0, 600.0)  # (done before the water reaches the squirrel)
    var hole: WaterHole = game.water[0]
    var swam := 0
    var deepest := 0.0
    var shows := 0.0       # lowest point of what shows and can be hit, once afloat
    var clipped := true
    var leapt := false
    var out := false
    for i in 130:
        game.invuln_timer = 1.0
        _water_frame(game)
        if croc.ai_state == "swim":
            swam += 1
            deepest = maxf(deepest, croc.y - croc.base_y)
            clipped = clipped and croc.sprite.region_enabled
            if croc.swim_depth >= 1.0:
                shows = maxf(shows, croc.rect().end.y)
        elif swam > 0:
            out = true
            break
        leapt = leapt or croc.ai_state == "air"
    check(swam > 25 and not leapt, "it swims across the puddle instead of leaping over it (%d ticks)" % swam)
    check(deepest > 24.0 and clipped and absf(shows - Enemy.SWIM_WATERLINE) < 0.5, "afloat it sits low, and nothing shows below the water (%.0f px lower)" % deepest)
    check(out and absf(croc.y - croc.base_y) < 0.5 and not croc.sprite.region_enabled and croc.hitbox == croc.cfg["hit"] and croc.rect().get_center().x < hole.x + hole.w / 2.0, "it climbs out on the other bank, whole again")

    # an acorn thrown from the ground still hits it in the water
    croc = _croco_world(game, 10, 320.0, 300.0)
    _water_frame(game)
    var hp := croc.hp
    check(croc.ai_state == "swim" and hp == 5, "one that starts in the water swims at once (%d hp)" % hp)
    game.acorns = 5
    game.weapon = "acorn"
    game.do_throw()
    for i in 30:
        game.invuln_timer = 1.0
        _water_frame(game)
    check(croc.hp == hp - 1, "an acorn thrown from the ground hits it as it swims")
    croc = _croco_world(game, 10, 400.0, 380.0)
    _water_frame(game)
    game._damage_enemy(croc, croc.hp)
    _water_frame(game)
    check(croc.defeated and croc.swim_depth == 0.0 and not croc.sprite.region_enabled, "beaten in the water, it comes out of it as it drops")

    # it can turn up in the water itself, which no other walker does
    _water_world(game, 10)
    game.spawn_terrain_piece("puddle", Cfg.SPAWN_X - 20.0)
    game.next_croco = 0.0
    game.next_beaver = 0.0
    game.run_kinds.append("beaver")
    game._spawn_ground_enemies()
    var kinds: Array = game.enemies.map(func(e): return e.kind)
    check(kinds == ["croco"], "a crocodile appears even with water at the edge of the screen, the others wait %s" % [kinds])

    # ashore it still leaps
    croc = _croco_world(game, 10, 700.0, -1.0)
    var hopped := false
    for i in 100:
        game.invuln_timer = 1.0
        _water_frame(game)
        hopped = hopped or croc.ai_state == "air"
    check(hopped, "away from the water it still leaps")

    # whole runs: they do get in the water, and are never left walking on it
    var seen := {}
    var swimmers := {}
    var walking_on_water := 0
    for attempt in 4:
        game.new_game()
        game.run = 10 + attempt % 3
        game.start_run()
        for i in 3300:
            game.run_time = 0.0
            game.squirrel.reset()
            game.squirrel.y = 20.0
            game.invuln_timer = 1.0
            game.frame(1.0 / 60.0)
            for e: Enemy in game.enemies:
                if e.kind != "croco":
                    continue
                seen[e.get_instance_id()] = true
                if e.ai_state == "swim":
                    swimmers[e.get_instance_id()] = true
                elif e.ai_state != "air" and game.water_at(e.rect().get_center().x) != null:
                    walking_on_water += 1
    check(seen.size() >= 20 and swimmers.size() >= seen.size() / 4, "over 4 runs: %d crocodiles, %d of them swam" % [seen.size(), swimmers.size()])
    check(walking_on_water == 0, "none is ever left walking on the water (%d ticks)" % walking_on_water)
    game.new_game()


## Runs 10-12: water holes, platforms and the crocodile.
func _test_water(game: Node) -> void:
    var dt := 1.0 / 60.0
    print("water runs (10-12)")
    check(not Game.is_water_run(1) and not Game.is_water_run(9) and Game.is_water_run(10) and Game.is_water_run(11) and Game.is_water_run(12) and not Game.is_water_run(13) and not Game.is_water_run(25), "only runs 10, 11 and 12 have water")
    check(Game.is_boss_run(12) and Enemy.create_boss(12 / 3 - 1, 0.0, 0.0).kind == "boss_alien", "run 12 ends with the alien boss")
    for wr in [9, 10, 11, 12, 13]:
        game.new_game()
        game.run = wr
        game.start_run()
        var saw := {"water": false, "t1": false, "t2": false, "tree": false, "box": false, "skunk": false, "croco": false}
        var rows := {}
        var clash := 0
        var dry_spawns := true
        var known := {}
        for i in 3300:
            game.run_time = 0.0  # stay in the run
            game.squirrel.reset()
            game.squirrel.y = 20.0  # up out of everything's way, so the world never stops
            game.invuln_timer = 1.0
            game.frame(dt)
            saw["water"] = saw["water"] or not game.water.is_empty()
            for cl in game.clouds:
                rows[cl.y] = true
            for pl in game.planks:
                saw["t%d" % pl.tier] = true
            saw["tree"] = saw["tree"] or not game.trees.is_empty()
            saw["box"] = saw["box"] or not game.boxes.is_empty()
            for k: String in ["skunk", "croco"]:
                saw[k] = saw[k] or game.enemies.any(func(e): return e.kind == k)
            for b in game.boxes:
                for pl in game.planks:
                    if b.x < pl.x + pl.w and b.x + b.w > pl.x:
                        clash += 1
            for e in game.enemies:
                if not known.has(e.get_instance_id()):
                    known[e.get_instance_id()] = true
                    if not e.air and e.kind != "croco" and game.water_at(e.rect().get_center().x) != null:  # (it swims)
                        dry_spawns = false
        if Game.is_water_run(wr):
            check(saw["water"] and saw["t1"] and saw["t2"], "run %d has water holes and platforms on both levels" % wr)
            check(rows.keys() == [Cfg.WATER_CLOUD_ROW], "run %d has a single cloud row %s" % [wr, rows.keys()])
            check(not saw["tree"] and saw["box"] and saw["croco"] and not saw["skunk"], "run %d has no trees and no skunks, but its boxes and crocodiles" % wr)
            check(clash == 0 and dry_spawns, "run %d: no box in the way of the platforms, nobody appears in the water (%d clashes)" % [wr, clash])
        elif Game.is_moon_run(wr):
            check(not saw["water"] and not saw["tree"] and saw["box"], "run %d (moon) has no water and no trees, but its boxes" % wr)
            check(rows.is_empty(), "run %d (moon) has no clouds" % wr)
        else:
            check(not saw["water"] and not saw["t1"] and not saw["t2"] and saw["tree"], "run %d has plain ground and its trees" % wr)
            check(rows.size() == 2 and rows.has(150.0) and rows.has(250.0), "run %d keeps both cloud rows" % wr)

    print("the single cloud row")
    _water_world(game, 11)
    var step := Plank.new()
    step.setup("long", 2, 40.0)
    game.layers["planks"].add_child(step)
    game.planks.append(step)
    game.squirrel.y = Plank.TOPS[2] - game.squirrel.h
    game.squirrel.sync()
    game._spawn_cloud(180.0, Cfg.WATER_CLOUD_ROW)
    game.do_jump()
    var on_cloud := false
    for i in 45:
        game.frame(dt)
        on_cloud = on_cloud or (game.squirrel.velocity_y == 0.0 and absf(game.squirrel.y + game.squirrel.h - Cfg.WATER_CLOUD_ROW) < 5.0)
    check(on_cloud, "a jump from a level 2 platform reaches it")
    check(Plank.TOPS[1] - 133.2 > Cfg.WATER_CLOUD_ROW and Cfg.WATER_CLOUD_ROW < 250.0, "...a jump from level 1 does not, and it sits higher than the usual lower row")
    _water_world(game, 11)
    game.next_life = 0.0
    game.life_spawned = false
    for i in 300:
        game.squirrel.reset()
        game.squirrel.y = 20.0
        game.invuln_timer = 1.0
        game.frame(dt)
        if not game.life_pickups.is_empty():
            break
    check(not game.life_pickups.is_empty() and absf(game.life_pickups[0].y + 40.0 - Cfg.WATER_CLOUD_ROW) < 12.0, "the 1UP heart rides on it")
    _water_world(game, 11)
    for i in 900:
        game.squirrel.reset()
        game.squirrel.y = 20.0
        game.invuln_timer = 1.0
        game.frame(dt)
        if not game.rainbows.is_empty():
            break
    check(not game.rainbows.is_empty() and absf(game.rainbows[0].y + 30.0 - Cfg.WATER_CLOUD_ROW) < 20.0, "rainbow acorns ride on it too")

    print("platform heights")
    var ground_peak := 500.0 - 133.2
    check(ground_peak < Plank.TOPS[1] and ground_peak > Plank.TOPS[2] and Plank.TOPS[1] - 133.2 < Plank.TOPS[2], "a jump reaches level 1 from the ground, level 2 only from level 1")
    for level in [1, 2]:
        _water_world(game, 10)
        var pl := Plank.new()
        pl.setup("long", level, 200.0)
        game.layers["planks"].add_child(pl)
        game.planks.append(pl)
        game.do_jump()
        var stood := false
        for i in 70:
            _water_frame(game)
            stood = stood or absf(game.squirrel.y + game.squirrel.h - Plank.TOPS[level]) < 1.0
        check(stood == (level == 1), "jumping from the ground %s a level %d platform" % ["lands on" if level == 1 else "does not reach", level])
    _water_world(game, 10)
    var low := Plank.new()
    low.setup("long", 1, 20.0)
    var top := Plank.new()
    top.setup("long", 2, 170.0)
    for pl in [low, top]:
        game.layers["planks"].add_child(pl)
        game.planks.append(pl)
    game.squirrel.y = Plank.TOPS[1] - game.squirrel.h
    game.do_jump()
    for i in 40:
        _water_frame(game)
    check(absf(game.squirrel.y + game.squirrel.h - Plank.TOPS[2]) < 1.0, "from a level 1 platform a jump lands on level 2")
    for i in 100:
        _water_frame(game)
    check(game.squirrel.y == game.squirrel.ground_y and not game.squirrel.game_over, "when the platform has gone by, the squirrel drops back down")

    print("every stretch of terrain can be crossed")
    for piece in Game.TERRAIN:
        var idle := _cross(game, piece, [])
        check(not idle["dry"], "%s: doing nothing ends badly" % piece)
        var needs_high: bool = Game.TERRAIN[piece]["planks"].any(func(pd): return pd[2] == 2)
        var found := _find_way(game, piece, needs_high)
        check(found["dry"], "%s can be crossed dry and unbitten" % piece)
        if needs_high:
            check(found["high"], "%s: its level 2 platform can be reached by way of level 1, and left again (jumps at %s)" % [piece, found["jumps"]])

    print("falling into the water")
    _water_world(game, 10)
    game.loadout.health_level = 2
    game.health = game.loadout.max_health()
    var lives_before: int = game.loadout.lives
    game.spawn_terrain_piece("puddle", 100.0)
    var fell := false
    for i in 30:
        _water_frame(game)
        if game.croc != null:
            fell = true
            break
    check(fell and game.squirrel.game_over, "walking into a water hole: the squirrel falls in and a crocodile appears")
    check(game.health == 3 and game.loadout.lives == lives_before - 1, "it costs a whole life, whatever the health (%d lives)" % game.loadout.lives)
    var hole_x: float = game.water[0].x
    for i in 55:
        _water_frame(game)
    check(game.croc != null and game.croc.chomped and not game.squirrel.visible and game.water[0].x == hole_x, "the crocodile eats it (the world holds still)")
    for i in 90:
        _water_frame(game)
        if game.croc == null:
            break
    check(game.croc == null and not game.squirrel.game_over and game.squirrel.visible, "then the squirrel is back")
    check(game.squirrel.y == game.squirrel.ground_y and game.water_at(game.squirrel.x + 20.0) == null and game.water.is_empty() and game.health == 3, "...on dry land, with its health refilled")
    for i in 30:
        _water_frame(game)
    check(game.loadout.lives == lives_before - 1 and not game.squirrel.game_over, "only one life was lost")
    _water_world(game, 11)
    game.spawn_terrain_piece("puddle", 62.0)
    game.invuln_timer = 2.0
    _water_frame(game)
    check(game.croc != null and game.squirrel.game_over, "a blinking (invulnerable) squirrel drowns just the same")
    _water_world(game, 10)
    game.loadout.lives = 1
    game.spawn_terrain_piece("puddle", 62.0)
    for i in 260:
        _water_frame(game)
    check(game.loadout.lives == 0 and game.squirrel.game_over and game._hud_state()["show_menu"], "on the last life it is game over")
    game.new_game()
    check(game.croc == null and game.water.is_empty() and game.squirrel.visible, "a new game clears the water and the crocodile")
    _water_world(game, 10)
    var raft := Plank.new()
    raft.setup("long", 1, 20.0)
    game.layers["planks"].add_child(raft)
    game.planks.append(raft)
    game.spawn_terrain_piece("puddle", 20.0)
    game.squirrel.y = Plank.TOPS[1] - game.squirrel.h
    for i in 15:
        _water_frame(game)
    check(game.croc == null and not game.squirrel.game_over, "on a platform above the water it is safe")
    _water_world(game, 12)
    game.run_time = Game.RUN_SECONDS - 0.01
    _water_frame(game)
    _water_frame(game)
    game.armored = true
    game.armor_hp = 1
    game.spawn_terrain_piece("puddle", 62.0)
    for i in 5:
        _water_frame(game)
    check(game.boss != null and game.fade_dir == 0 and not game.underwater and game.croc == null and not game.squirrel.game_over, "once the boss is there the diver only wades across")
    game._hurt()
    _water_frame(game)
    check(not game.armored and game.croc == null, "...even if the armor breaks half way")
    _water_world(game, 10)
    game.loadout.fists = 1
    game.spawn_terrain_piece("puddle", 75.0)
    game.use_fist()
    for i in 5:
        _water_frame(game)
    check(game.fist_active and game.croc == null, "the Matrix Fist is not interrupted by the water")

    print("carnivorous plants")
    _water_world(game, 10)
    var floor_plant: Enemy = game._spawn_enemy("plant")
    floor_plant.x = 420.0
    floor_plant.prev_x = 420.0
    var states: Array[String] = []
    var frames_seen := {}
    for i in 90:
        _water_frame(game)
        if states.is_empty() or states.back() != floor_plant.ai_state:
            states.append(floor_plant.ai_state)
        frames_seen[floor_plant.frame_idx] = true
        if game.squirrel.game_over:
            break
    check(floor_plant.kind == "plant" and states.slice(0, 3) == ["wait", "warn", "bite"], "a plant waits, warns, then bites as the squirrel comes by %s" % [states])
    check(game.squirrel.game_over and game.loadout.lives == 2, "walking into its bite costs the life")
    check(frames_seen.has(0) and frames_seen.size() >= 3, "...with its head lunging and its jaws opening")
    var clear_jumps: Array[int] = []
    for a in range(0, 70):
        _water_world(game, 10)
        var hopped: Enemy = game._spawn_enemy("plant")
        hopped.x = 330.0
        hopped.prev_x = 330.0
        for i in 110:
            if i == a:
                game.do_jump()
            _water_frame(game)
        if not game.squirrel.game_over:
            clear_jumps.append(a)
    check(clear_jumps.size() >= 8, "it can be jumped over, with time to spare (%d frames of timing)" % clear_jumps.size())
    _water_world(game, 10)
    game.loadout.health_level = 2
    game.health = 3
    var biter: Enemy = game._spawn_enemy("plant")
    biter.x = 200.0
    biter.prev_x = 200.0
    for i in 70:
        _water_frame(game)
    check(game.health == 2 and not game.squirrel.game_over, "one bite costs one health point (health %d)" % game.health)
    _water_world(game, 10)
    var resting: Enemy = game._spawn_enemy("plant")
    resting.x = 30.0
    resting.ai_state = "rest"
    resting._show_frame(1)
    _water_frame(game)
    check(not resting.jaws_active() and not game.squirrel.game_over, "a plant resting after its bite is harmless")
    _water_world(game, 10)
    game.acorns = 20
    var target: Enemy = game._spawn_enemy("plant")
    target.x = 300.0
    var shots_taken := 0
    while target.hittable() and shots_taken < 12:
        game.do_throw()
        shots_taken += 1
        for i in 14:
            game.invuln_timer = 1.0
            _water_frame(game)
        target.x = 300.0
    check(target.defeated and shots_taken == target.max_hp, "acorns kill it (%d of them in run 10)" % shots_taken)
    _water_world(game, 10)
    game.spawn_terrain_piece("garden", 300.0)
    var potted: Enemy = game.enemies[0]
    for i in 20:
        _water_frame(game)
    check(potted.kind == "plant" and potted.air and absf(potted.y + potted.h - Plank.TOPS[1]) < 0.1 and potted.x > game.planks[0].x and potted.x + potted.w <= game.planks[0].x + game.planks[0].w, "a plant grows on a platform and travels with it")
    check(not game._platforms().has(potted), "nobody can stand on a plant")
    for wr in [9, 10, 13]:
        game.new_game()
        game.run = wr
        game.start_run()
        var on_floor := {}
        var on_planks := {}
        var in_water := 0
        for i in 3300:
            game.run_time = 0.0
            game.squirrel.reset()
            game.squirrel.y = 20.0
            game.invuln_timer = 1.0
            game.frame(dt)
            for e in game.enemies:
                if e.kind == "plant":
                    (on_planks if e.air else on_floor)[e.get_instance_id()] = true
                    if not e.air and (game.water_at(e.x + 5.0) != null or game.water_at(e.x + e.w - 5.0) != null):
                        in_water += 1
        if Game.is_water_run(wr):
            check(on_floor.size() >= 2 and on_planks.size() >= 2 and in_water == 0, "run %d has plants on the floor (%d) and on platforms (%d), none in the water" % [wr, on_floor.size(), on_planks.size()])
        else:
            check(on_floor.is_empty() and on_planks.is_empty(), "run %d has no plants" % wr)

    print("opponents and the boss on the water runs")
    _water_world(game, 11)
    game.spawn_terrain_piece("puddle", 400.0)
    var swimmer: Enemy = game._spawn_enemy("beaver")
    swimmer.x = 520.0
    var highest := 0.0
    for i in 60:
        game.invuln_timer = 1.0
        _water_frame(game)
        if swimmer.active:
            highest = maxf(highest, swimmer.base_y - swimmer.y)
    check(highest > Game.WATER_LEAP * 0.8, "a ground opponent jumps over the water (%.0f px)" % highest)
    _water_world(game, 12)
    game.next_terrain = 0.0
    game.run_time = Game.RUN_SECONDS
    game.spawn_terrain_piece("puddle", 900.0)
    _water_frame(game)
    check(game.boss != null and game.boss.kind == "boss_alien", "run 12 ends with the boss")
    game.next_terrain = 0.0
    for i in 20:
        game.invuln_timer = 1.0
        _water_frame(game)
    check(game.water.is_empty() and game.planks.is_empty(), "the boss is fought on solid ground")
    game.new_game()


func _initialize() -> void:
    # the tests expect a plain new game, whatever the shell has set
    OS.unset_environment("START_AT")
    OS.unset_environment("START_WITH_HEALTH_POINTS")
    # never touch the real save file
    Profile.save_path = "user://smoke_test.cfg"
    DirAccess.remove_absolute(ProjectSettings.globalize_path(Profile.save_path))
    var scene: PackedScene = load("res://scenes/main.tscn")
    var game := scene.instantiate()
    root.add_child(game)
    await process_frame
    Lang.current = "en"  # the tests read English text whatever the OS language is
    var dt := 1.0 / 60.0

    print("start state")
    check(game.squirrel.y == 460.0, "squirrel stands on the ground (y=460)")
    check(game.acorns == 3 and game.score == 0, "3 acorns, 0 points")
    check(game.clouds.size() > 6, "two cloud rows pre-filled (%d clouds)" % game.clouds.size())

    print("jump physics")
    game.do_jump()
    var min_y: float = game.squirrel.y
    var frames := 0
    while frames < 200:
        game.frame(dt)
        min_y = minf(min_y, game.squirrel.y)
        frames += 1
        if game.squirrel.y >= 460.0 and frames > 5:
            break
    var rise := 460.0 - min_y
    check(rise > 130.0 and rise < 145.0, "jump rises ~140px (got %.1f)" % rise)
    check(game.squirrel.y == 460.0, "lands back on the ground after %d frames" % frames)

    print("throwing")
    var before: int = game.acorns
    game.do_throw()
    check(game.acorns == before - 1 and game.shots.size() == 1, "throw costs one acorn")
    var skunk := Enemy.create("skunk", 400.0, 420.0)
    game.layers["ground"].add_child(skunk)
    game.enemies.append(skunk)
    for i in 40:
        game.frame(dt)
    check(skunk.defeated and game.score == 1, "acorn defeats a skunk (+1 point)")
    check(game.shots.is_empty(), "acorn is consumed on hit")

    print("two-hp enemy")
    var beaver := Enemy.create("beaver", 500.0, 460.0)
    game.layers["ground"].add_child(beaver)
    game.enemies.append(beaver)
    game.acorns = 5
    game.do_throw()
    for i in 30:
        game.frame(dt)
    check(not beaver.defeated and beaver.hp == 1, "beaver survives the first acorn")
    game.do_throw()
    for i in 30:
        game.frame(dt)
    check(beaver.defeated, "beaver falls after the second acorn")

    print("underground mole is harmless and unhittable")
    var mole := Enemy.create("mole", 600.0, 440.0)
    check(mole.underground and not mole.hittable(), "new mole starts underground")

    print("spawning + box collection")
    game.new_game()
    var saw_box := false
    var saw_tree := false
    var saw_skunk := false
    for i in 1400:
        game.squirrel.game_over = false
        game.squirrel.reset()  # immortal run: just exercise the spawner
        game.frame(dt)
        saw_box = saw_box or not game.boxes.is_empty()
        saw_tree = saw_tree or not game.trees.is_empty()
        saw_skunk = saw_skunk or game.enemies.any(func(e): return e.kind == "skunk")
    check(saw_box and saw_tree and saw_skunk, "boxes, trees and skunks spawn over time")

    print("bump a box from below")
    game.new_game()
    var box := Box.new()
    box.place(60.0, 330.0)  # right above the squirrel's jump path
    game.layers["boxes"].add_child(box)
    game.boxes.append(box)
    game.next_box = 1e9
    game.next_tree = 1e9
    game.next_skunk = 1e9
    game.next_bird = 1e9
    game.next_beaver = 1e9  # (a beaver is part of run 1 now)
    game.do_jump()
    for i in 40:
        game.frame(dt)
    check(box.collected, "jumping into a box collects it")
    check(game.acorns >= 4 and game.acorns <= 6, "box gave 1-3 acorns (acorns=%d)" % game.acorns)
    check(game.loadout.coins >= 1, "box also gave a coin (coins=%d)" % game.loadout.coins)

    print("falling off a cloud")
    game.new_game()
    _quiet(game)
    var cloud_a := Cloud.new()
    cloud_a.setup(0.0, 300.0)
    var cloud_b := Cloud.new()
    cloud_b.setup(0.0, 300.0)
    game.layers["clouds"].add_child(cloud_a)
    game.layers["clouds"].add_child(cloud_b)
    var bounces := 0
    var runs := 0
    for overlap in range(1, 40, 2):  # every way of reaching the end of a cloud
        for gap in [Cfg.CLOUD_SPACING, Cfg.CLOUD_SPACING - 20.0, 30.0]:
            cloud_a.x = game.squirrel.x + float(overlap) - cloud_a.w
            cloud_b.x = cloud_a.x + cloud_a.w + gap
            game.squirrel.y = 300.0 - game.squirrel.h
            game.squirrel.velocity_y = 0.0
            game.squirrel.is_jumping = false
            var last_y: float = game.squirrel.y
            for i in 60:
                cloud_a.x -= Cfg.SCROLL_SPEED
                cloud_b.x -= Cfg.SCROLL_SPEED
                game.squirrel.update([], [cloud_a, cloud_b])
                if game.squirrel.y < last_y - 0.01:
                    bounces += 1
                    break
                last_y = game.squirrel.y
            runs += 1
    check(bounces == 0, "falling off a cloud's end never snaps the squirrel back up onto the next cloud (%d of %d cases)" % [bounces, runs])
    game.squirrel.y = 100.0  # now a normal fall from above still lands on a cloud
    game.squirrel.velocity_y = 0.0
    cloud_b.x = game.squirrel.x - 20.0
    cloud_a.x = 5000.0
    for i in 60:
        game.squirrel.update([], [cloud_a, cloud_b])
    check(absf(game.squirrel.y + game.squirrel.h - 300.0) < 1.0, "...but a fall from above still lands on top of a cloud")
    game.new_game()

    print("riding a bird")
    game.new_game()
    _quiet(game)
    game.run = 18  # a late run: birds still never drop anything
    var ride_bird := Enemy.create("bird", 40.0, 300.0)
    ride_bird.scale_for_run(game.run)
    game.layers["air"].add_child(ride_bird)
    game.enemies.append(ride_bird)
    game.squirrel.y = 262.0
    game.squirrel.velocity_y = 0.0
    var ride_carried := true
    var ride_locked_x := -1.0
    var ride_drift := 0.0
    var ride_sq_x := -1.0
    var ride_sq_drift := 0.0
    for i in 300:
        game.frame(dt)
        if game.ridden == ride_bird:
            if ride_locked_x < 0.0:
                ride_locked_x = ride_bird.x
                ride_sq_x = game.squirrel.x
            ride_drift = maxf(ride_drift, absf(ride_bird.x - ride_locked_x))
            ride_sq_drift = maxf(ride_sq_drift, absf(game.squirrel.x - ride_sq_x))
            ride_carried = ride_carried and absf(game.squirrel.y + game.squirrel.h - ride_bird.rect().position.y) < 2.0
    check(game.ridden == ride_bird and ride_bird.ridden and ride_bird.sprite.flip_h, "landing on a bird makes it carry the squirrel, turned to face right")
    check(ride_locked_x >= 0.0 and ride_drift < 0.01 and ride_sq_drift < 0.01, "while riding, the bird flies at the speed of the scrolling: no horizontal move on screen (bird %.2f px, squirrel %.2f px)" % [ride_drift, ride_sq_drift])
    check(ride_carried and game.enemy_shots.is_empty() and not game.squirrel.game_over, "the squirrel stays on the bird (it follows the wave) and the bird never bombs its rider")
    game.do_jump()
    for i in 5:
        game.frame(dt)
    var ride_x_after := ride_bird.x
    for i in 30:
        game.frame(dt)
    check(game.ridden == null and not ride_bird.ridden and not ride_bird.sprite.flip_h and ride_bird.x < ride_x_after - 20.0, "jumping off: the bird turns back to the left and flies on (x %.0f -> %.0f)" % [ride_x_after, ride_bird.x])
    # shot while carrying: the squirrel falls instead of floating
    game.new_game()
    _quiet(game)
    var ride_bird2 := Enemy.create("bird", 40.0, 300.0)
    game.layers["air"].add_child(ride_bird2)
    game.enemies.append(ride_bird2)
    game.squirrel.y = 262.0
    for i in 120:
        game.frame(dt)
    var ride_was: bool = game.ridden == ride_bird2
    ride_bird2.hit(5)
    for i in 80:
        game.frame(dt)
    check(ride_was and game.ridden == null and absf(game.squirrel.y - game.squirrel.ground_y) < 1.0, "a defeated bird drops its rider to the ground")
    game.new_game()

    # however the squirrel lands on a bird (its beak or its tail), the ride must start and last
    var ride_fail := 0
    var ride_cases := 0
    for bx in range(60, 420, 6):
        for by in [330.0, 380.0]:
            game.new_game()
            _quiet(game)
            var rb := Enemy.create("bird", float(bx), by)
            game.layers["air"].add_child(rb)
            game.enemies.append(rb)
            game.do_jump()
            var landed := false
            var x0: float = game.squirrel.x
            for i in 160:
                game.frame(dt)
                if game.ridden == rb:
                    landed = true
            if not landed:
                continue  # it never came down on the bird: nothing to ride
            ride_cases += 1
            if not (game.ridden == rb and absf(game.squirrel.x - x0) < 0.01):
                ride_fail += 1
                print("    ride failed for the bird starting at x=%d y=%d" % [bx, by])
    check(ride_cases > 5 and ride_fail == 0, "once it lands on a bird, the squirrel keeps riding it (%d of %d cases failed)" % [ride_fail, ride_cases])
    print("standing on a tree")
    game.new_game()
    game.next_box = 1e9
    game.next_tree = 1e9
    game.next_skunk = 1e9
    game.next_bird = 1e9
    game.next_beaver = 1e9  # (a beaver is part of run 1 now)
    var t2 := TreeProp.new()
    t2.place(300.0, 425.0)
    game.layers["trees"].add_child(t2)
    game.trees.append(t2)
    # jump just before reaching the tree so we are above it when it arrives
    var landed := false
    var rode := 0
    var jumped := false
    for i in 600:
        if not jumped and t2.rect().position.x - (game.squirrel.x + game.squirrel.w) < 70.0:
            game.do_jump()
            jumped = true
        game.frame(dt)
        if game.squirrel.game_over:
            break
        var tr: Rect2 = t2.rect()
        if jumped and absf((game.squirrel.y + game.squirrel.h) - tr.position.y) < 1.0 and game.squirrel.x < tr.end.x and game.squirrel.x + game.squirrel.w > tr.position.x:
            landed = true
            rode += 1
    check(not game.squirrel.game_over, "jumping onto a tree does not kill")
    check(landed and rode > 10, "squirrel stays on top of the tree (%d frames)" % rode)
    check(game.squirrel.y == 460.0, "squirrel drops to the ground once the tree has passed")

    print("standing on an opponent")
    game.new_game()
    game.next_box = 1e9
    game.next_tree = 1e9
    game.next_skunk = 1e9
    game.next_bird = 1e9
    game.next_beaver = 1e9  # (a beaver is part of run 1 now)
    var sk := Enemy.create("skunk", 300.0, 380.0)
    game.layers["ground"].add_child(sk)
    game.enemies.append(sk)
    var on_skunk := 0
    var jumped2 := false
    for i in 600:
        if not jumped2 and sk.rect().position.x - (game.squirrel.x + game.squirrel.w) < 70.0:
            game.do_jump()
            jumped2 = true
        game.frame(dt)
        if game.squirrel.game_over:
            break
        var kr: Rect2 = sk.rect()
        if jumped2 and absf((game.squirrel.y + game.squirrel.h) - kr.position.y) < 1.0 and game.squirrel.x < kr.end.x and game.squirrel.x + game.squirrel.w > kr.position.x:
            on_skunk += 1
    check(not game.squirrel.game_over, "jumping onto an opponent does not kill")
    check(on_skunk > 10, "squirrel stays on top of the opponent (%d frames)" % on_skunk)
    check(game.squirrel.y == 460.0, "squirrel drops to the ground after the opponent has passed")

    print("menu")
    var ids: Array = game.menu_items().map(func(i: Dictionary) -> String: return i["id"])
    check(ids.has("quit") and ids.has("restart") and ids.has("language"), "game-over menu: restart, language, controls, quit")

    print("game over and menu")
    game.new_game()
    game.loadout.lives = 1  # the last life: dying ends the game
    var tree := TreeProp.new()
    tree.place(300.0, 425.0)
    game.layers["trees"].add_child(tree)
    game.trees.append(tree)
    game.next_box = 1e9
    game.next_tree = 1e9
    game.next_skunk = 1e9
    game.next_bird = 1e9
    game.next_beaver = 1e9  # (a beaver is part of run 1 now)
    var n := 0
    while not game.squirrel.game_over and n < 600:
        game.frame(dt)
        n += 1
    check(game.squirrel.game_over, "walking into a tree ends the game (frame %d)" % n)
    var scroll_at_death: float = game.scroll_offset
    for i in 30:
        game.frame(dt)
    check(game.scroll_offset == scroll_at_death, "world freezes on game over")
    check(not game.hud.overlay.visible and game.hud.banner.visible, "GAME OVER banner shown first")
    for i in 180:
        game.frame(dt)
    check(game.hud.overlay.visible, "menu appears after 3 s")
    game.new_game()
    game.frame(dt)
    check(not game.squirrel.game_over and game.score == 0 and game.acorns == 3, "restart resets the run")


    print("economy: coins from kills")
    _quiet(game)
    game.loadout.coins = 0
    var sk2 := Enemy.create("skunk", 400.0, 430.0)
    game.layers["ground"].add_child(sk2)
    game.enemies.append(sk2)
    game.do_throw()
    for i in 120:
        game.frame(dt)
        if sk2.defeated:
            break
    check(sk2.defeated and game.loadout.coins == Enemy.KINDS["skunk"]["coins"] and game.loadout.coins >= 3, "defeating a skunk pays %d coins" % game.loadout.coins)

    print("weapons")
    _quiet(game)
    game.weapon = "spread"
    game.acorns = 5
    game.do_throw()
    check(game.shots.size() == 3 and game.acorns == 2, "triple acorn fires 3 shots for 3 ammo")
    game.new_game()
    game.weapon = "pinecone"
    game.acorns = 1
    game.do_throw()
    check(game.shots.size() == 1 and game.shots[0].kind == "acorn" and game.acorns == 0, "too little ammo falls back to a plain acorn")
    game.acorns = 0
    game.do_throw()
    check(game.shots.size() == 1, "no ammo at all: nothing is thrown")

    _test_acorn_gust(game)
    _test_bee_protectors(game)

    # boomerang: out and back, never leaves the screen, removed on return
    game.new_game()
    _quiet(game)
    game.weapon = "boomerang"
    game.acorns = 2
    game.do_throw()
    var boom: Shot = game.shots[0]
    var far := 0.0
    var ticks := 0
    while boom.active and ticks < 300:
        game.frame(dt)
        far = maxf(far, boom.x)
        ticks += 1
    check(far - 90.0 > 250.0 and not boom.active, "boomerang flies out %.0f px then returns and is removed" % (far - 90.0))
    # a piercing shot hits each enemy once per leg
    var beav := Enemy.create("beaver", 300.0, 420.0)
    game.layers["ground"].add_child(beav)
    game.enemies.append(beav)
    var b2 := Shot.create("boomerang", 300.0, 440.0)
    game._shot_hits_enemies(b2)
    game._shot_hits_enemies(b2)
    check(beav.hp == 1 and not beav.defeated, "boomerang hits once on the way out")
    b2.hit_ids.clear()  # what the return leg does
    game._shot_hits_enemies(b2)
    check(beav.defeated, "...and again on the way back")

    # the exploding chestnut burns trees: close ones go, far ones stay, and a pinecone leaves them alone
    game.new_game()
    _quiet(game)
    var tr_near := TreeProp.new()
    tr_near.place(400.0, 425.0)
    var tr_far := TreeProp.new()
    tr_far.place(700.0, 425.0)
    for tr in [tr_near, tr_far]:
        game.layers["trees"].add_child(tr)
        game.trees.append(tr)
    var coins_before_burn: int = game.loadout.coins
    var burn_nut := Shot.create("chestnut", 410.0, 430.0)
    game._add_shot(burn_nut)
    burn_nut.detonate()
    game._update_shots()
    check(not tr_near.active and tr_far.active and game.loadout.coins == coins_before_burn + Game.TREE_COINS, "an exploding chestnut burns the trees close by (and pays %d), not the far ones" % Game.TREE_COINS)
    var tr_pine := TreeProp.new()
    tr_pine.place(400.0, 425.0)
    game.layers["trees"].add_child(tr_pine)
    game.trees.append(tr_pine)
    var pine_bomb := Shot.create("pinecone", 410.0, 430.0)
    game._add_shot(pine_bomb)
    pine_bomb.detonate()
    game._update_shots()
    check(tr_pine.active, "...but a pinecone blast leaves trees alone")
    # a chestnut that reaches a tree blows up on it
    game.new_game()
    _quiet(game)
    var tr_hit := TreeProp.new()
    tr_hit.place(300.0, 425.0)
    game.layers["trees"].add_child(tr_hit)
    game.trees.append(tr_hit)
    var rolling_nut := Shot.create("chestnut", game.squirrel.x + game.squirrel.w, game.squirrel.y + 20.0)
    game._add_shot(rolling_nut)
    var nut_ticks := 0
    while tr_hit.active and nut_ticks < 200:
        game._update_shots()
        nut_ticks += 1
    check(not tr_hit.active and nut_ticks < 200, "a chestnut that reaches a tree blows up on it and burns it (tick %d)" % nut_ticks)
    # pinecone bomb: area damage, spares far-away enemies
    game.new_game()
    _quiet(game)
    var near1 := Enemy.create("skunk", 400.0, 380.0)
    var near2 := Enemy.create("skunk", 450.0, 380.0)
    var far1 := Enemy.create("skunk", 700.0, 380.0)
    for en in [near1, near2, far1]:
        game.layers["ground"].add_child(en)
        game.enemies.append(en)
    var bomb := Shot.create("pinecone", 410.0, 430.0)
    game._add_shot(bomb)
    bomb.detonate()
    game._update_shots()
    check(near1.defeated and near2.defeated and not far1.defeated, "pinecone blast hits nearby enemies only")
    # a pinecone thrown at ground opponents explodes only on reaching one, and deals 5 to each one close by
    game.new_game()
    _quiet(game)
    var pn1 := Enemy.create("beaver", 480.0, 460.0)
    var pn2 := Enemy.create("beaver", 540.0, 460.0)
    var pn_far := Enemy.create("beaver", 700.0, 460.0)
    for en in [pn1, pn2, pn_far]:
        en.hp = 8
        en.max_hp = 8
        game.layers["ground"].add_child(en)
        game.enemies.append(en)
    var rolling := Shot.create("pinecone", game.squirrel.x + game.squirrel.w, game.squirrel.y + 20.0)
    game._add_shot(rolling)
    var rolled := 0
    while rolled < 300 and not rolling.exploding:
        game._update_shots()
        rolled += 1
    check(rolling.exploding and rolled > 20 and pn1.hp == 3 and pn2.hp == 3 and pn_far.hp == 8, "the pinecone bounces until it reaches an opponent, then deals 5 to those close by (hp %d, %d, far %d)" % [pn1.hp, pn2.hp, pn_far.hp])

    # a piercing shot (the boomerang's trait) hits everything in line and survives
    game.new_game()
    _quiet(game)
    var r1 := Enemy.create("skunk", 400.0, 400.0)
    var r2 := Enemy.create("skunk", 440.0, 400.0)
    for en in [r1, r2]:
        game.layers["ground"].add_child(en)
        game.enemies.append(en)
    var beam := Shot.create("acorn", 420.0, 440.0)
    beam.w = 50.0
    beam.damage = 2
    beam.pierce = true
    game._shot_hits_enemies(beam)
    check(r1.defeated and r2.defeated and beam.active, "a piercing shot hits everything in line and keeps going")

    # homing acorn curves up to an enemy that is not on its path
    game.new_game()
    _quiet(game)
    var high := Enemy.create("bird", 500.0, 250.0)
    game.layers["air"].add_child(high)
    game.enemies.append(high)
    var hom := Shot.create("homing", 140.0, 470.0)
    for i in 200:
        hom.update(game.squirrel, game.enemies)
        game._shot_hits_enemies(hom)
        if not hom.active:
            break
    check(high.defeated, "homing acorn steers into an enemy above its path")

    # bouncing chestnut stays above the ground line
    var nut := Shot.create("chestnut", 140.0, 470.0)
    var lowest := 0.0
    for i in 200:
        nut.update(game.squirrel, [])
        lowest = maxf(lowest, nut.y + nut.h)
    check(lowest <= Cfg.SOIL_Y + 0.01, "chestnut bounces on the ground line")
    var boom_nut := Shot.create("chestnut", 140.0, 470.0)
    var ticks_to_boom := 0
    while not boom_nut.exploding and ticks_to_boom < 600:
        boom_nut.update(game.squirrel, [])
        ticks_to_boom += 1
    check(boom_nut.exploding and boom_nut.bounce_count == Shot.CHESTNUT_BOUNCES and boom_nut.blast_radius == 75.0, "the chestnut explodes on its 3rd bounce (%d ticks)" % ticks_to_boom)
    var boom_frames := Shot.explosion_art()
    check(boom_frames.size() == 0 or boom_frames.size() == 9, "the explosion animation has all 9 frames or none (%d)" % boom_frames.size())
    var want_ticks := float(Shot.CHESTNUT_BLAST_TICKS) if boom_frames.size() == 9 else (float(Shot.MUSHROOM_BLAST_TICKS) if Shot.mushroom_art().size() == 10 else float(Shot.BLAST_TICKS))
    check(boom_nut.blast_ticks == want_ticks, "...and lasts as long as its animation needs (%.0f ticks)" % want_ticks)
    check(Shot.mushroom_art().size() == 0 or Shot.mushroom_art().size() == 10, "the mushroom-cloud animation has all 10 frames or none (%d)" % Shot.mushroom_art().size())
    check(Shot.ground_art().size() == 0 or Shot.ground_art().size() == 9, "the ground-burst animation has all 9 frames or none (%d)" % Shot.ground_art().size())
    var landing := Shot.create("pinecone", 300.0, 480.0)  # falls to the ground... and bounces on, never exploding there
    var bounces_seen := 0
    for i in 400:
        landing.update(game.squirrel, [])
        if landing.bounced:
            bounces_seen += 1
            landing.bounced = false
        if not landing.active:
            break
    check(bounces_seen >= 3 and not landing.exploding, "a pinecone bounces along the ground, never exploding there (%d bounces)" % bounces_seen)
    check(Shot.create("pinecone", 0.0, 0.0).damage == 5, "the pinecone explosion deals 5 damage")
    var airburst := Shot.create("pinecone", 300.0, 300.0)
    airburst.detonate()
    check(airburst.burst == ("mushroom" if Shot.mushroom_art().size() == 10 else "ring"), "one that hits something in the air plays the mushroom cloud (%s)" % airburst.burst)
    var pine := Shot.create("pinecone", 300.0, 440.0)
    check(pine.blast_ticks == (float(Shot.MUSHROOM_BLAST_TICKS) if Shot.mushroom_art().size() == 10 else float(Shot.BLAST_TICKS)), "the pinecone uses the mushroom cloud when it is installed")
    game.new_game()
    _quiet(game)
    var v1 := Enemy.create("skunk", 400.0, 430.0)
    var v2 := Enemy.create("skunk", 440.0, 430.0)
    var v3 := Enemy.create("skunk", 700.0, 430.0)
    for en in [v1, v2, v3]:
        game.layers["ground"].add_child(en)
        game.enemies.append(en)
    var contact_nut := Shot.create("chestnut", 405.0, 480.0)
    game._add_shot(contact_nut)
    game._shot_hits_enemies(contact_nut)
    check(contact_nut.exploding and contact_nut.active and not v1.defeated, "a chestnut that hits an enemy explodes instead of vanishing")
    game._update_shots()
    check(v1.defeated and v2.defeated and not v3.defeated, "the explosion hurts everything close by, and only that")
    game.new_game()
    _quiet(game)
    var tough1 := Enemy.create("beaver", 400.0, 420.0)
    var tough2 := Enemy.create("beaver", 450.0, 420.0)
    var tough_far := Enemy.create("beaver", 700.0, 420.0)
    for en in [tough1, tough2, tough_far]:
        en.hp = 5
        en.max_hp = 5
        game.layers["ground"].add_child(en)
        game.enemies.append(en)
    var dmg_nut := Shot.create("chestnut", 410.0, 470.0)
    game._add_shot(dmg_nut)
    dmg_nut.detonate()
    game._update_shots()
    check(dmg_nut.damage == 2 and tough1.hp == 3 and tough2.hp == 3 and tough_far.hp == 5, "the chestnut explosion deals 2 damage to each opponent close by (hp %d, %d), none far away (%d)" % [tough1.hp, tough2.hp, tough_far.hp])

    print("hitboxes ignore empty sprite area")
    var sk3 := Enemy.create("skunk", 0.0, 0.0)
    check(sk3.rect().size.y < 45.0 and absf(sk3.rect().end.y - 80.0) < 0.5, "skunk hitbox is ~38 px tall, feet still on the ground (%.0f px)" % sk3.rect().size.y)
    for kind in ["beaver", "croco", "mole", "bird", "ptero"]:
        var en := Enemy.create(kind, 0.0, 0.0)
        check(en.rect().size.y < en.h and en.rect().size.x < en.w, "%s hitbox is tighter than its sprite" % kind)

    print("shop")
    game.new_game()
    var pr: Loadout = game.loadout
    check(pr.coins == 0 and pr.owned == ["acorn"] and pr.health_level == 0, "a new game starts with no coins, weapons or upgrades")
    pr.coins = 40
    check(Shop.activate(pr, "spread").begins_with("Bought") and pr.coins == 25 and pr.equipped == "spread", "buy + auto-equip a weapon")
    check(Shop.activate(pr, "homing") == "Not enough coins." and pr.coins == 25 and not pr.owns("homing"), "too expensive: nothing changes")
    pr.carried_acorns = 3
    check(Shop.activate(pr, "acorn") == "Bought Acorn x10!" and pr.equipped == "acorn" and pr.coins == 20 and pr.acorns_for_next_run() == 13, "the Acorn row sells 10 acorns for 5 coins (and equips the acorn)")
    pr.coins = 25
    pr.carried_acorns = 3
    check(Shop.activate(pr, Shop.HEALTH_ROW) == "Health up!" and pr.coins == 5 and pr.health_level == 1, "buy More health")
    game.start_run()
    check(game.acorns == 3 and game.loadout.coins == 5 and game.health == 2, "next run keeps purchases; every life now starts with 2 health points")
    game.cycle_weapon()
    check(game.weapon == "spread", "Q cycles through owned weapons")
    game.cycle_weapon()
    check(game.weapon == "acorn", "...and wraps around")
    game.new_game()
    check(game.loadout.coins == 0 and not game.loadout.owns("spread") and game.acorns == 3, "restarting wipes coins, weapons and upgrades")

    print("acorns carry over between runs")
    game.new_game()
    _quiet(game)
    check(game.acorns == 3 and game.loadout.carried_acorns == 3, "a new game starts with 3 acorns")
    game.acorns = 11
    game.run_time = Game.RUN_SECONDS - 0.01
    game.frame(dt)
    check(game.phase == "run_complete" and game.loadout.carried_acorns == 11, "finishing a run keeps its acorns (11)")
    game.run += 1
    game.start_run()
    check(game.acorns == 11, "the next run starts with the same 11 acorns")
    game.acorns = 1
    game.run_time = Game.RUN_SECONDS - 0.01
    game.frame(dt)
    game.run += 1
    game.start_run()
    check(game.acorns == 3, "running low: a run never starts with fewer than the minimum (3)")
    game.acorns = 20
    game.run_time = Game.RUN_SECONDS - 0.01
    game.frame(dt)
    game.new_game()
    check(game.acorns == 3 and game.loadout.carried_acorns == 3, "a new game forgets the old acorns")
    Lang.current = "fr"
    check(Lang.t("More health") == "Plus de santé" and Lang.t("Each life starts with %d health points (level %d/%d). A hit costs 1 point.", [2, 1, 5]).begins_with("Chaque vie"), "the More health text is translated")
    Lang.current = "en"

    print("run lifecycle")
    game.new_game()
    _quiet(game)
    check(game.run == 1 and game.phase == "run" and game.run_time == 0.0, "game starts in run 1")
    game.run_time = 30.0
    game.frame(dt)
    check(absf(game.hud.progress_fill.size.x - 400.0) < 10.0, "progress line is half full at 30 s (%.0f px)" % game.hud.progress_fill.size.x)
    check(game.hud.coin_label.text == "0" and game.hud.coin_icon.visible, "gold coin icon next to the coin counter")
    game.run_time = Game.RUN_SECONDS - 0.01
    game.frame(dt)
    check(game.phase == "run_complete" and game.loadout.coins == Game.RUN_BONUS_PER_RUN, "60 s ends the run and pays a completion bonus")
    check(game.hud.banner.visible and game.hud.banner.text.contains("RUN 1 COMPLETE"), "RUN COMPLETE banner")
    var saw_fade := false
    var n2 := 0
    while game.phase != "shop" and n2 < 600:
        game.frame(dt)
        saw_fade = saw_fade or game.fade > 0.5
        n2 += 1
    check(game.phase == "shop" and saw_fade, "fades to black, then the shop opens (%d ticks)" % n2)
    for i in 40:
        game.frame(dt)
    check(game.fade == 0.0 and game.hud.overlay.visible, "fades back in on the shop screen")
    var rows: Array = game._shop_rows()
    check(rows[rows.size() - 1]["id"] == Shop.NEXT_RUN_ROW, "last shop row starts the next run")
    game.loadout.coins = 40
    game.shop_selection = 1
    var enter := InputEventAction.new()
    enter.action = "ui_accept"
    enter.pressed = true
    game._menu_input(enter)
    check(game.loadout.owns("spread"), "ENTER in the shop buys the selected weapon")
    game.shop_selection = rows.size() - 1
    game._input(enter)
    var n3 := 0
    while not (game.phase == "run" and game.run == 2 and game.fade_dir == 0) and n3 < 600:
        game.frame(dt)
        n3 += 1
    check(game.run == 2 and game.phase == "run" and game.run_time < 0.1, "leaving the shop starts run 2")
    check(game.scroll_speed > Cfg.SCROLL_SPEED and game.gap_factor < 1.0, "run 2 is harder (speed %.2f, gap x%.2f)" % [game.scroll_speed, game.gap_factor])
    check(game.loadout.owns("spread") and game.weapon == "spread", "purchases carry into the next run")

    print("boss run")
    game.new_game()
    game.run = 3
    game.start_run()
    _quiet(game)
    game.run_time = Game.RUN_SECONDS - 0.01
    game.frame(dt)
    check(game.boss_spawned and game.boss != null and game.phase == "run", "run 3 ends with a boss, not a fade")
    check(game.acorns >= Game.BOSS_AMMO and game.hud.boss_bg.visible, "boss arrives with ammo and a health bar")
    var boss: Enemy = game.boss
    var hp0 := boss.hp
    game._damage_enemy(boss, 1)
    check(boss.hp == hp0 - 1 and not boss.defeated, "the boss takes hits")
    var fired := false
    var charged := false
    for i in 600:
        game.frame(dt)
        fired = fired or game.enemy_shots.size() > 0
        charged = charged or boss.boss_state == "charge"
        if game.squirrel.game_over:
            break
    check(fired, "the boss spits fireballs while it stands")
    # (the fireball kills a motionless squirrel, so it is cleared here to watch the charge)
    game.new_game()
    game.run = 3
    game.start_run()
    _quiet(game)
    game.run_time = Game.RUN_SECONDS - 0.01
    game.frame(dt)
    boss = game.boss
    for i in 600:
        game._clear(game.enemy_shots)
        game.frame(dt)
        charged = charged or boss.boss_state == "charge"
        if boss.boss_state == "charge":
            break
    check(charged, "the boss then blinks and charges")
    game.new_game()
    game.run = 3
    game.start_run()
    _quiet(game)
    game.run_time = Game.RUN_SECONDS - 0.01
    game.frame(dt)
    game._damage_enemy(game.boss, 999)
    var coins_before: int = game.loadout.coins
    var bystander := Enemy.create("croco", game.boss.x + 20.0, 420.0)  # near the boss's blasts: must not be hurt by them
    game.layers["ground"].add_child(bystander)
    game.enemies.append(bystander)
    var by_hp := bystander.hp
    var max_blast := 0.0
    var big_flash := false
    for i in 110:  # ~1.8 s after the kill the game is still running
        game.frame(dt)
        big_flash = big_flash or game.flash > 0.9
        for sh: Shot in game.shots:
            if sh.exploding:
                max_blast = maxf(max_blast, sh.blast_radius)
    var still_running: bool = game.phase == "run" and game.fade_dir == 0
    for i in 20:
        game.frame(dt)
    check(game.boss_blasts_fired == Game.BOSS_BLASTS.size() and max_blast > 75.0 and big_flash and bystander.hp == by_hp, "the boss goes down in a string of explosions bigger than a chestnut's (%d blasts, radius %.0f), with a flash, and they hurt nobody" % [game.boss_blasts_fired, max_blast])
    check(still_running, "the game keeps running for ~2 s after the boss is defeated")
    check(game.phase == "run_complete" and game.complete_boss, "...then defeating the boss completes the run")
    check(game.loadout.coins >= coins_before + Game.RUN_BONUS_PER_RUN * 3 and game.score >= 10, "boss pays coins and 10 points")
    check(not Game.is_boss_run(1) and not Game.is_boss_run(2) and Game.is_boss_run(3) and Game.is_boss_run(6), "every 3rd run is a boss run")


    print("smarter enemies: movement")
    var tgt := Rect2(50.0, 460.0, 40.0, 40.0)  # the squirrel
    var bird := Enemy.create("bird", 600.0, 300.0)
    var y_lo := 1e9
    var y_hi := -1e9
    for i in 180:
        bird.update(0.0, dt, tgt)
        y_lo = minf(y_lo, bird.y)
        y_hi = maxf(y_hi, bird.y)
    check(y_hi - y_lo > 50.0, "birds fly in a sine wave (%.0f px)" % (y_hi - y_lo))

    var charger := Enemy.create("beaver", 500.0, 420.0)
    var seen: Array[String] = []
    var fastest := 0.0
    for i in 300:
        var cx0 := charger.x
        charger.update(3.0, dt, tgt)
        if seen.is_empty() or seen[seen.size() - 1] != charger.ai_state:
            seen.append(charger.ai_state)
        fastest = maxf(fastest, cx0 - charger.x)
    check(seen == ["cruise", "telegraph", "go"], "beaver: walks, blinks, then charges %s" % [seen])
    check(fastest > 8.0, "...and the charge is fast (%.1f px/tick)" % fastest)

    var diver := Enemy.create("ptero", 650.0, 100.0)
    var dived := false
    for i in 240:
        diver.update(3.0, dt, tgt)
        dived = dived or (diver.ai_state == "go" and diver.vy > 0.0)
    check(dived and diver.y > 250.0, "pterodactyl telegraphs then dives at the squirrel (y=%.0f)" % diver.y)

    var hopper := Enemy.create("croco", 600.0, 420.0)
    var hop_top := 1e9
    for i in 240:
        hopper.update(0.0, dt, tgt)
        hop_top = minf(hop_top, hopper.y)
    check(hop_top < 420.0 - 30.0, "croco leaps (%.0f px high)" % (420.0 - hop_top))

    var digger := Enemy.create("mole", 600.0, 440.0)
    var up_at := -1.0
    for i in 400:
        digger.update(3.0, dt, tgt)
        if not digger.underground:
            up_at = digger.rect().position.x - tgt.end.x
            break
    check(up_at > 0.0 and up_at < 200.0, "mole tunnels toward the squirrel and surfaces just ahead (%.0f px)" % up_at)


    print("new opponents (milestone 3)")
    var art_kinds: Array = []  # kinds that exist only as licensed local-only art
    for k: String in ["bee", "owl", "raccoon"]:
        if Enemy.is_available(k):
            art_kinds.append(k)
        else:
            print("  note %s: local-only art absent - it does not spawn (tested without it)" % k)
    check(Enemy.is_available("skunk") and Enemy.is_available("beaver") and Enemy.is_available("croco"), "the original opponents are always available")
    for k: String in ["bee", "owl", "raccoon"]:
        if not Enemy.is_available(k):
            game.new_game()
            game.run = 18  # (the run with the owl, the bee swarm and the raccoon)
            game.start_run()
            _quiet(game)
            game.set("next_" + k, 0.0)
            game._spawn_ground_enemies()
            game._spawn_flyers()
            check(game.enemies.filter(func(e: Enemy) -> bool: return e.kind == k).is_empty(), "%s: no art installed -> never spawned (and no crash)" % k)
    var roster := []
    if art_kinds.has("owl"):
        roster.append(["owl", 5, 1, 4])
    if art_kinds.has("bee"):
        roster.append(["bee", 17, 3, 16])
    if art_kinds.has("raccoon"):
        roster.append(["raccoon", 16, 1, 15])
    for entry in roster:
        var nm: String = entry[0]
        var from_run: int = entry[1]
        var counts: Array[int] = []
        for r: int in [entry[3], from_run]:
            game.new_game()
            game.run = r
            game.start_run()
            _quiet(game)
            game.set("next_" + nm, 0.0)
            game._spawn_ground_enemies()
            game._spawn_flyers()
            counts.append(game.enemies.filter(func(e: Enemy) -> bool: return e.kind == nm).size())
        check(counts[0] == 0 and counts[1] == entry[2], "%s: absent in run %d, appears in run %d (x%d)" % [nm, entry[3], from_run, counts[1]])
    var shaped: Array = []
    shaped.append_array(art_kinds)
    for nm: String in shaped:
        var en := Enemy.create(nm, 0.0, 0.0)
        var ratio_ok := true
        for f: String in en.cfg["frames"]:
            var tx: Texture2D = Cfg.tex(f)
            ratio_ok = ratio_ok and absf(float(tx.get_width()) / tx.get_height() / (en.w / en.h) - 1.0) < 0.06
        check(ratio_ok and en.rect().size.x < en.w and en.rect().size.y < en.h, "%s: artwork undistorted (max frame ratio), tight hitbox" % nm)

    if art_kinds.has("raccoon"):
        var rc := Enemy.create("raccoon", 600.0, 425.0)
        var rc_target := Rect2(250.0, 460.0, 40.0, 40.0)  # the squirrel, within throwing range (scrolling is off here)
        var rc_seen: Array[String] = []
        var rc_shots := 0
        var rc_frames: Dictionary = {}
        for i in 420:
            rc.update(0.0, dt, rc_target)
            if rc_seen.is_empty() or rc_seen[rc_seen.size() - 1] != rc.ai_state:
                rc_seen.append(rc.ai_state)
            rc_frames[rc.frame_idx] = true
            if rc.take_shot() == "nut":
                rc_shots += 1
            rc.take_sound()
            if rc_seen.size() >= 6:
                break
        check(rc_seen.slice(0, 6) == ["cruise", "stand", "wind", "release", "rest", "cruise"], "raccoon: prowls, stands up, takes a nut, throws it, eats %s" % [rc_seen.slice(0, 6)])
        check(rc_shots >= 1 and rc_frames.has(Enemy.FRAME_SIT) and rc_frames.has(Enemy.FRAME_HOLD) and rc_frames.has(Enemy.FRAME_RAISE) and rc_frames.has(Enemy.FRAME_EAT), "...with a different picture for each step (%d nut thrown)" % rc_shots)
        var tall := Enemy.create("raccoon", 600.0, 425.0)
        var walk_h: float = tall.rect().size.y
        tall.hitbox = tall.cfg["hit_stand"]
        check(tall.rect().size.y > walk_h and tall.rect().size.y < 60.0, "its hitbox is taller while it stands (%.0f -> %.0f px): still easy to jump over" % [walk_h, tall.rect().size.y])
    # a nut lob lands where the squirrel was
    game.new_game()
    _quiet(game)
    var throw_src := Enemy.create("skunk", 600.0, 400.0)  # (any enemy: only its position matters)
    game.layers["air"].add_child(throw_src)
    game.enemies.append(throw_src)
    game._fire_enemy_shot(throw_src, "nut")
    var lob: EnemyShot = game.enemy_shots[game.enemy_shots.size() - 1]
    var thrower_box := throw_src.rect()
    check(lob.rect().get_center().x < thrower_box.position.x and lob.rect().get_center().y > thrower_box.position.y and lob.rect().get_center().y < thrower_box.end.y, "the nut leaves in FRONT of the thrower (left of it, at paw height), not from its head or back")
    var y_start: float = lob.y
    var x_start: float = lob.x
    var always_level := true
    var always_left := true
    var last_x: float = lob.x
    for i in 60:
        lob.update(dt)
        always_level = always_level and absf(lob.y - y_start) < 0.001
        always_left = always_left and lob.x < last_x
        last_x = lob.x
    check(always_level and always_left and lob.vy == 0.0 and lob.vx < 0.0, "...and flies in a horizontal straight line (no arc), %.0f px in 60 ticks" % (x_start - lob.x))
    var lethal_nut := EnemyShot.create("nut", game.squirrel.x + 20.0, game.squirrel.y + 20.0, Vector2.ZERO)
    game.layers["shots"].add_child(lethal_nut)
    game.enemy_shots.append(lethal_nut)
    game.frame(dt)
    check(game.squirrel.game_over or game.invuln_timer > 0.0, "a nut that hits the squirrel is lethal (like any projectile)")
    game.new_game()
    _quiet(game)
    var shot_nut := EnemyShot.create("nut", 400.0, 470.0, Vector2(-1.0, 0.0))
    game.layers["shots"].add_child(shot_nut)
    game.enemy_shots.append(shot_nut)
    var acorn_vs_nut := Shot.create("acorn", 395.0, 470.0)
    game._shot_hits_enemy_shots(acorn_vs_nut)
    check(not shot_nut.active, "an acorn knocks a nut out of the air")

    if art_kinds.has("owl"):
        var owl_e := Enemy.create("owl", 600.0, 270.0)
        var owl_lo := 1e9
        var owl_hi := -1e9
        var owl_pics: Dictionary = {}
        for i in 360:
            owl_e.update(0.0, dt, tgt)
            owl_lo = minf(owl_lo, owl_e.y)
            owl_hi = maxf(owl_hi, owl_e.y)
            owl_pics[owl_e.frame_idx] = true
        check(owl_hi - owl_lo > 150.0, "owl: slow wide swoops (%.0f px)" % (owl_hi - owl_lo))
        check(owl_pics.has(0) and owl_pics.has(3) and owl_pics.has(6), "...blinking now and then and getting drowsy (%d pictures used)" % owl_pics.size())

    if art_kinds.has("bee"):
        var bee_e := Enemy.create("bee", 600.0, 300.0)
        var bee_lo := 1e9
        var bee_hi := -1e9
        for i in 120:
            bee_e.update(0.0, dt, tgt)
            bee_lo = minf(bee_lo, bee_e.y)
            bee_hi = maxf(bee_hi, bee_e.y)
        check(bee_hi - bee_lo > 80.0 and bee_e.hp == 1, "bee: fast zigzag, one hit kills (%.0f px)" % (bee_hi - bee_lo))

    print("smarter enemies: no shields")
    game.new_game()
    _quiet(game)
    var sb := Enemy.create("beaver", 300.0, 420.0)
    sb.scale_for_run(30)
    sb.hp = 3
    game.layers["ground"].add_child(sb)
    game.enemies.append(sb)
    check(not ("shielded" in sb) and not sb.cfg.has("can_shield"), "no opponent can carry a shield, however late the run")
    var front := Shot.create("acorn", 300.0, 440.0)
    game._shot_hits_enemies(front)
    check(sb.hp == 2 and not front.active, "an acorn from the front hurts")
    var boom2 := Shot.create("boomerang", 280.0, 440.0)
    game._shot_hits_enemies(boom2)
    check(sb.hp == 1 and not boom2.returning, "a boomerang from the front hurts and flies on")

    var armored := Enemy.create("beaver", 0.0, 0.0)
    armored.scale_for_run(7)
    check(armored.hp == 4 and armored.max_hp == 4 and armored.speed_mult > 1.2, "later runs: armor (+hp) and speed (hp %d)" % armored.hp)
    armored.hit(1)
    check(not armored.enraged, "...not angry yet")
    armored.hit(1)
    check(armored.enraged and armored.flash > 0.0, "...enraged (faster) below half hp, with a hit flash")
    var calm := Enemy.create("beaver", 0.0, 0.0)
    calm.scale_for_run(3)
    calm.hp = 4
    calm.max_hp = 4
    calm.hit(3)
    check(not calm.enraged, "no enraged enemies before run 4, however wounded")
    var wounded_boss := Enemy.create_boss(0, 0.0, 0.0)
    wounded_boss.scale_for_run(3)
    wounded_boss.hit(wounded_boss.hp - 1)
    check(not wounded_boss.enraged, "...bosses included (run 3)")
    var angry := Enemy.create("beaver", 0.0, 0.0)
    angry.scale_for_run(4)
    angry.hit(angry.hp - 1)  # one hp left of three
    check(angry.enraged, "from run 4 a wounded enemy gets enraged")

    print("smarter enemies: shooting")
    var sk_a := Enemy.create("skunk", 0.0, 0.0)
    sk_a.scale_for_run(2)
    var sk_b := Enemy.create("skunk", 0.0, 0.0)
    sk_b.scale_for_run(3)
    var bd_a := Enemy.create("bird", 0.0, 0.0)
    bd_a.scale_for_run(4)
    var bd_b := Enemy.create("bird", 0.0, 0.0)
    bd_b.scale_for_run(30)
    var pt_a := Enemy.create("ptero", 0.0, 0.0)
    pt_a.scale_for_run(4)
    var pt_b := Enemy.create("ptero", 0.0, 0.0)
    pt_b.scale_for_run(5)
    check(not sk_a.can_shoot and sk_b.can_shoot and not bd_a.can_shoot and not bd_b.can_shoot and not pt_a.can_shoot and pt_b.can_shoot, "nobody shoots in the first runs: skunk 3+, ptero 5+; a bird never drops anything, whatever the run")
    game.new_game()
    game.run = 3
    game.start_run()
    _quiet(game)
    var gs := Enemy.create("skunk", 600.0, 430.0)
    gs.scale_for_run(3)
    gs.shoot_cd = 0.0
    game.layers["ground"].add_child(gs)
    game.enemies.append(gs)
    var sprayed := false
    for i in 600:
        game.frame(dt)
        if game.enemy_shots.size() > 0:
            sprayed = game.enemy_shots[0].kind == "gas"
            break
    check(sprayed, "a skunk sprays a gas cloud from run 3")
    game.new_game()
    _quiet(game)
    var gas := EnemyShot.create("gas", game.squirrel.x + 20.0, game.squirrel.y + 20.0)
    game.layers["shots"].add_child(gas)
    game.enemy_shots.append(gas)
    game.frame(dt)
    check(game.squirrel.game_over, "touching a projectile is lethal")
    game.new_game()
    _quiet(game)
    var gas2 := EnemyShot.create("gas", 400.0, 470.0)
    game.layers["shots"].add_child(gas2)
    game.enemy_shots.append(gas2)
    var acorn_shot := Shot.create("acorn", 395.0, 470.0)
    game._shot_hits_enemy_shots(acorn_shot)
    check(not gas2.active and not acorn_shot.active, "an acorn shoots down a projectile")

    print("Matrix Fist")
    check(is_equal_approx(Game.fist_time_scale(0.0), 1.0) and is_equal_approx(Game.fist_time_scale(1.0), Game.FIST_SLOW)
        and is_equal_approx(Game.fist_time_scale(3.0), Game.FIST_SLOW) and is_equal_approx(Game.fist_time_scale(4.0), 1.0)
        and Game.fist_time_scale(0.5) < 1.0 and Game.fist_time_scale(0.5) > Game.FIST_SLOW and Game.fist_time_scale(3.5) < 1.0 and Game.fist_time_scale(3.5) > Game.FIST_SLOW and is_equal_approx(Game.fist_time_scale(4.0), 1.0), "time curve: slow down 0-1 s, hold, back to normal 3-4 s")
    game.new_game()
    _quiet(game)
    check(not game.use_fist(), "no charge: nothing happens")
    game.loadout.coins = 100
    check(Shop.activate(game.loadout, Shop.FIST_ROW).begins_with("Bought") and game.loadout.fists == 3 and game.loadout.coins == 100 - Weapons.FIST_PRICE, "one Matrix Fist purchase gives 3 charges")
    var fr: Array = game._shop_rows().filter(func(r: Dictionary) -> bool: return r["id"] == Shop.FIST_ROW)
    check(fr[0]["name"].contains("owned 3"), "the shop shows how many you own")
    game.frame(dt)
    check(game.hud.fist_icon.visible and game.hud.fist_label.text.begins_with("x3"), "the HUD shows a fist with the count")
    var victim := Enemy.create("beaver", 420.0, 420.0)
    victim.hp = 3
    victim.max_hp = 3
    game.layers["ground"].add_child(victim)
    game.enemies.append(victim)
    check(game.use_fist() and game.loadout.fists == 2 and game.fist_active, "F spends a charge and starts the sequence")
    var min_ts := 1.0
    var max_x := 0.0
    var ghosts_seen := 0
    var tint_seen := 0.0
    var defeated_at := -1.0
    var invuln_ok := true
    var min_sq_y := 1e9
    var max_dim := 0.0
    for i in 330:
        game.frame(dt)
        min_sq_y = minf(min_sq_y, game.squirrel.y)
        max_dim = maxf(max_dim, game.hud.matrix_dim.color.a)
        min_ts = minf(min_ts, Cfg.time_scale)
        max_x = maxf(max_x, game.squirrel.x)
        ghosts_seen = maxi(ghosts_seen, game.ghosts.size())
        tint_seen = maxf(tint_seen, game.hud.matrix_tint.color.a)
        if victim.defeated and defeated_at < 0.0:
            defeated_at = game.fist_t if game.fist_active else 5.0
        invuln_ok = invuln_ok and not game.squirrel.game_over
    check(absf(min_ts - Game.FIST_SLOW) < 0.01, "the world slows to %.0f%% speed" % (min_ts * 100.0))
    check(max_x > 650.0, "the squirrel dashes across the whole screen (to x=%.0f)" % max_x)
    check(ghosts_seen >= 3, "with a ghost trail (%d afterimages)" % ghosts_seen)
    check(victim.defeated and defeated_at >= 0.0 and defeated_at < Game.FIST_TURN_AT, "the dash starts at second 0 and punches it for 3 damage on the way out (t=%.2f)" % defeated_at)
    check(absf(game.squirrel.x - Squirrel.START_X) < 0.5 and not game.fist_active and Cfg.time_scale == 1.0, "back in place at normal speed after 4 s")
    check(tint_seen > 0.1 and game.hud.matrix_tint.color.a < 0.01, "matrix tint fades in and out")
    check(invuln_ok, "no damage taken during the sequence")
    check(min_sq_y >= game.squirrel.ground_y - 0.5, "the squirrel never rises above a ground target (min y %.1f)" % min_sq_y)
    check(max_dim > 0.3 and game.hud.matrix_dim.color.a < 0.01, "the light dims (%.2f) and comes back at the end" % max_dim)

    # it doesn't stop at the first thing: everything on the way is hit, on both legs
    game.new_game()
    _quiet(game)
    game.loadout.fists = 1
    var first := Enemy.create("skunk", 250.0, 420.0)
    var tough := Enemy.create("beaver", 450.0, 420.0)
    tough.hp = 6
    tough.max_hp = 6
    var wood := TreeProp.new()
    wood.place(600.0, 425.0)
    var shooter := Enemy.create("bird", 700.0, 380.0)
    for en in [first, tough, shooter]:
        game.layers["air" if en.air else "ground"].add_child(en)
        game.enemies.append(en)
    game.layers["trees"].add_child(wood)
    game.trees.append(wood)
    game.use_fist()
    var hp_at_turn := -1
    var all_out := false
    for i in 330:
        game.frame(dt)
        if hp_at_turn < 0 and game.fist_t >= Game.FIST_TURN_AT:
            hp_at_turn = tough.hp
            all_out = first.defeated and not wood.active
    check(all_out, "the dash goes past the first enemy: skunk beaten and tree smashed on the way out")
    check(hp_at_turn == 3, "a tough enemy takes 3 damage per leg, not per tick (hp %d at the turnaround)" % hp_at_turn)
    check(tough.defeated, "...and the return leg hits everything again (3 + 3 = dead)")
    check(not game.squirrel.game_over and Cfg.time_scale == 1.0, "the squirrel is back, unharmed")

    # a flying target: the squirrel dashes up to its height, then comes back down
    game.new_game()
    _quiet(game)
    game.loadout.fists = 1
    var flyer := Enemy.create("bird", 420.0, 300.0)
    game.layers["air"].add_child(flyer)
    game.enemies.append(flyer)
    game.use_fist()
    var flyer_min_y := 1e9
    for i in 330:
        game.frame(dt)
        flyer_min_y = minf(flyer_min_y, game.squirrel.y)
    check(flyer.defeated and flyer_min_y < 400.0 and absf(game.squirrel.y - game.squirrel.ground_y) < 1.0, "it flies up to a bird's height (y %.0f), punches it and lands back" % flyer_min_y)

    # trees can be smashed too
    game.new_game()
    _quiet(game)
    game.loadout.fists = 1
    var smash := TreeProp.new()
    smash.place(420.0, 425.0)
    game.layers["trees"].add_child(smash)
    game.trees.append(smash)
    game.use_fist()
    var coins0: int = game.loadout.coins
    for i in 330:
        game.frame(dt)
    check(not smash.active or not game.trees.has(smash), "the fist smashes a tree")
    check(game.loadout.coins == coins0 + Game.TREE_COINS and not game.squirrel.game_over, "...for a couple of coins, without harm")
    game.new_game()
    _quiet(game)
    game.loadout.fists = 1
    game.use_fist()
    for i in 30:
        game.frame(dt)
    var t_before: float = game.fist_t
    game.pause()
    for i in 30:
        game.frame(dt)
    check(game.fist_t == t_before, "pausing freezes the sequence")
    game.resume()
    game.new_game()
    check(Cfg.time_scale == 1.0 and not game.fist_active, "a new game resets the slow-motion")


    print("lives")
    game.new_game()
    _quiet(game)
    game.frame(dt)
    var shown: Array = game.hud.life_icons.filter(func(i: TextureRect) -> bool: return i.visible)
    check(game.loadout.lives == 3 and shown.size() == 3, "3 lives at the start, shown as 3 small squirrels")
    var killer := TreeProp.new()
    killer.place(200.0, 425.0)
    game.layers["trees"].add_child(killer)
    game.trees.append(killer)
    var n5 := 0
    while not game.squirrel.game_over and n5 < 300:
        game.frame(dt)
        n5 += 1
    check(game.squirrel.game_over and game.loadout.lives == 2, "a hit costs one life (%d left)" % game.loadout.lives)
    check(not game.hud.overlay.visible and not game.hud.banner.visible, "no game-over screen while lives remain")
    var run_t: float = game.run_time
    var n6 := 0
    while game.squirrel.game_over and n6 < 200:
        game.frame(dt)
        n6 += 1
    check(not game.squirrel.game_over and game.squirrel.x == Squirrel.START_X and game.run == 1 and game.run_time == run_t, "it gets back up and the run goes on (%d ticks)" % n6)
    check(game.invuln_timer > 2.0, "with a short invulnerability")
    game.frame(dt)
    check(game.trees.is_empty(), "the thing that killed it was cleared away")
    var again := TreeProp.new()
    again.place(160.0, 425.0)
    game.layers["trees"].add_child(again)
    game.trees.append(again)
    for i in 60:
        game.frame(dt)
    check(not game.squirrel.game_over and game.loadout.lives == 2, "invulnerable right after the respawn")

    print("earning lives")
    game.new_game()
    _quiet(game)
    game.loadout.lives = 5
    var heart := LifePickup.new()
    heart.place_on(game.squirrel.x, game.squirrel.y)
    game.layers["rainbow"].add_child(heart)
    game.life_pickups.append(heart)
    game.frame(dt)
    check(game.loadout.lives == 6 and not heart.active, "a 1UP heart gives a life")
    var heart2 := LifePickup.new()
    heart2.place_on(game.squirrel.x, game.squirrel.y)
    game.layers["rainbow"].add_child(heart2)
    game.life_pickups.append(heart2)
    var c_before: int = game.loadout.coins
    game.frame(dt)
    check(game.loadout.lives == Weapons.MAX_LIVES and game.loadout.coins == c_before + 10, "at the maximum (6) a heart pays 10 coins instead")
    print("health")
    game.new_game()
    _quiet(game)
    var hl: Loadout = game.loadout
    check(game.health == 1 and hl.max_health() == 1 and Weapons.START_HEALTH == 1, "each life starts with 1 health point")
    check(not Weapons.DEFS.has("pouch") and Shop.rows(hl, 2, false).filter(func(r: Dictionary) -> bool: return r["id"] == Shop.HEALTH_ROW).size() == 1, "the shop sells More health (no pouch any more)")
    hl.coins = 5
    check(hl.health_upgrade_price() == 20 and not hl.buy_health() and hl.max_health() == 1, "More health: too expensive, nothing changes")
    hl.coins = 1000
    var health_spent := 0
    for price in Weapons.HEALTH_UPGRADE_PRICES:
        check(hl.health_upgrade_price() == price and hl.buy_health(), "level costs %d" % price)
        health_spent += price
    check(Weapons.HEALTH_UPGRADE_PRICES == [20, 50, 90, 140, 200], "More health costs 20, 50, 90, 140 and 200 coins")
    check(hl.max_health() == 6 and hl.health_upgrade_price() == -1 and not hl.buy_health() and hl.coins == 1000 - health_spent, "5 levels: up to 6 health points, then MAX")
    check(Shop.activate(hl, Shop.HEALTH_ROW).contains("maximum"), "...with a message")
    # at 1 health point a hit is lethal, as it always was
    game.new_game()
    _quiet(game)
    game._hurt()
    check(game.squirrel.game_over and game.health == 0, "1 health point: one hit kills")
    # with 2 health points a hit leaves 1 and a blinking grace
    game.new_game()
    game.loadout.coins = 100
    Shop.activate(game.loadout, Shop.HEALTH_ROW)
    _quiet(game)
    check(game.health == 2, "More health: the next run starts with 2 health points")
    for tx in [300.0, 340.0]:  # two trees right behind each other: one contact costs one point, not two
        var ht := TreeProp.new()
        ht.place(tx, 425.0)
        game.layers["trees"].add_child(ht)
        game.trees.append(ht)
    for i in 200:
        game.frame(dt)
    check(not game.squirrel.game_over and game.health == 1 and game.loadout.lives == Weapons.START_LIVES, "a tree costs 1 health point (no death, no life lost)")
    game.hud.refresh(game._hud_state())
    check(game.hud.health_icon.visible and game.hud.health_label.text == "1/2", "the HUD shows the first aid kit and the health (1/2)")
    game.invuln_timer = 0.0
    game._hurt()
    check(game.squirrel.game_over and game.health == 0, "...and the next hit kills")
    for i in 100:
        game.frame(dt)
    check(not game.squirrel.game_over and game.health == 2 and game.loadout.lives == Weapons.START_LIVES - 1, "a new life starts at full health (2)")
    game.health = 1
    game.loadout.lives = 3
    game._complete_run(false)
    game._begin_next_run()
    check(game.health == 2, "every run starts at full health")
    # a box side-hit is a hit like any other
    _quiet(game)
    var hbox := Box.new()
    hbox.place(game.squirrel.x + 30.0, game.squirrel.y - 20.0)  # (its top is above the feet: a side-hit, not a landing)
    game.layers["boxes"].add_child(hbox)
    game.boxes.append(hbox)
    for i in 30:
        game.frame(dt)
    check(not game.squirrel.game_over and game.health == 1, "a box's side costs 1 health point")
    # the Diver Armor keeps its own health; the squirrel's is untouched underneath
    game.loadout.armor_ready = true
    _quiet(game)
    game._hurt()
    check(game.armored and game.armor_hp == Weapons.ARMOR_HP - 1 and game.health == 2, "in the armor, hits cost armor points, not health")

    print("START_AT")
    check(Game.first_run() == 1, "START_AT unset: a new game starts at run 1")
    OS.set_environment("START_AT", "9")
    game.new_game()
    check(Game.first_run() == 9 and game.run == 9 and Game.is_boss_run(game.run), "START_AT=9: a new game starts at run 9")
    for bad in ["", "abc", "0", "-4", "2.5"]:
        OS.set_environment("START_AT", bad)
        check(Game.first_run() == 1, "START_AT=\"%s\" is ignored: run 1" % bad)
    OS.unset_environment("START_AT")
    game.new_game()
    check(game.run == 1, "...and unsetting it brings run 1 back")

    print("START_WITH_HEALTH_POINTS")
    check(Game.first_health() == Weapons.START_HEALTH and game.health == 1, "START_WITH_HEALTH_POINTS unset: 1 health point per life")
    OS.set_environment("START_WITH_HEALTH_POINTS", "4")
    game.new_game()
    check(game.health == 4 and game.loadout.max_health() == 4, "START_WITH_HEALTH_POINTS=4: a new game starts with 4 health points")
    game._hurt()
    check(game.health == 3 and not game.squirrel.game_over, "...a hit takes one of them")
    var hp_lives: int = game.loadout.lives
    for i in 3:
        game.invuln_timer = 0.0
        game._hurt()
    game._begin_game_over_if_needed()
    for i in 200:
        game.frame(1.0 / 60.0)
        if game.loadout.lives < hp_lives and not game.squirrel.game_over:
            break
    check(game.loadout.lives == hp_lives - 1 and game.health == 4, "...and the next life starts with 4 again")
    game.loadout.coins = 100
    check(game.loadout.buy_health() and game.loadout.max_health() == 5, "...the shop's \"More health\" still adds to it")
    for bad in ["", "abc", "0", "-4", "2.5"]:
        OS.set_environment("START_WITH_HEALTH_POINTS", bad)
        check(Game.first_health() == 1, "START_WITH_HEALTH_POINTS=\"%s\" is ignored: 1" % bad)
    OS.unset_environment("START_WITH_HEALTH_POINTS")
    game.new_game()
    check(game.health == 1, "...and unsetting it brings 1 back")

    print("opponents per run")
    var opk_none_avail := func(_k: String) -> bool: return false
    var opk_all_avail := func(_k: String) -> bool: return true
    var opk_by_run := {  # the table of the design (the bird is everywhere, the pterodactyl from run 2)
        1: ["skunk"], 2: ["skunk", "beaver"], 3: ["skunk", "beaver", "mole"], 4: ["skunk", "mole", "croco"],
        5: ["skunk", "mole", "owl"], 6: ["skunk", "mole", "croco", "owl"], 16: ["skunk", "owl", "raccoon"],
        17: ["skunk", "owl", "bee"], 18: ["skunk", "owl", "bee", "raccoon"],
    }
    for r: int in opk_by_run:
        var opk_want: Array = opk_by_run[r].duplicate()
        opk_want.append("bird")
        if r >= 2:
            opk_want.append("ptero")
        var opk_got: Array = Game.kinds_for_run(r, opk_all_avail)
        opk_want.sort()
        opk_got.sort()
        check(opk_got == opk_want, "run %d: %s" % [r, opk_want])
        var opk_again: Array = Game.kinds_for_run(r + 18, opk_all_avail)
        opk_again.sort()
        check(opk_again == opk_want, "run %d starts a new cycle, like run %d %s" % [r + 18, r, opk_want])
    for r in range(1, 7):  # the water and the moon runs come once only: their slots are plain runs the second time
        var opk_slot: Array = Game.kinds_for_run(r + 27, opk_all_avail)
        var opk_first: Array = Game.kinds_for_run(r, opk_all_avail)
        opk_slot.sort()
        opk_first.sort()
        check(opk_slot == opk_first and not Game.is_water_run(r + 27) and not Game.is_moon_run(r + 27), "run %d (a water or moon slot of the cycle) is a plain run like run %d" % [r + 27, r])
    var opk_water := {10: ["bird", "croco"], 11: ["beaver", "bird", "croco", "ptero"], 12: ["beaver", "bird", "croco", "ptero", "spaceman"]}
    for r: int in opk_water:
        var opk_cast: Array = Game.kinds_for_run(r, opk_all_avail)
        opk_cast.sort()
        check(opk_cast == opk_water[r], "water run %d: %s" % [r, opk_water[r]])
    check(Game.kinds_for_run(1, opk_all_avail).has("bird") and not Game.kinds_for_run(1, opk_all_avail).has("ptero") and Game.kinds_for_run(2, opk_all_avail).has("ptero"), "bird in every run, pterodactyl from run 2")
    var opk_fb7: Array = Game.kinds_for_run(16, opk_none_avail)
    var opk_fb9: Array = Game.kinds_for_run(18, opk_none_avail)
    opk_fb7.sort()
    opk_fb9.sort()
    check(opk_fb7 == ["bird", "croco", "ptero", "skunk"] and opk_fb9 == ["beaver", "bird", "croco", "ptero", "skunk"], "without the local art the missing ones are replaced (owl by pterodactyl, bee by beaver, raccoon by croco), never twice: %s %s" % [opk_fb7, opk_fb9])
    var opk_plain: Array = Game.kinds_for_run(4)
    opk_plain.sort()
    check(opk_plain == ["bird", "croco", "mole", "ptero", "skunk"], "the default asks Enemy.is_available (the public ones are always there)")
    print("night casts")
    var night_want := {7: ["bird", "phoenix", "ptero", "skunk", "snake"], 8: ["beaver", "bird", "phoenix", "ptero", "snake"], 9: ["beaver", "bird", "phoenix", "ptero", "snake"]}
    for nr: int in night_want:
        var night_got: Array = Game.kinds_for_run(nr, opk_all_avail)
        night_got.sort()
        var night_exp: Array = night_want[nr].duplicate()
        if nr == 7:
            night_exp.erase("snake")  # the snake comes in run 8
        night_exp.sort()
        check(night_got == night_exp, "night run %d: %s" % [nr, night_exp])
    check(not Game.kinds_for_run(8, opk_all_avail).has("skunk") and not Game.kinds_for_run(9, opk_all_avail).has("skunk") and Game.kinds_for_run(7, opk_all_avail).has("skunk"), "no skunk in runs 8 and 9")
    check(not Game.kinds_for_run(9, opk_all_avail).has("mole") and Game.kinds_for_run(3, opk_all_avail).has("mole"), "no mole in run 9 (it stays in run 3)")
    for nr2: int in [7, 8, 9]:
        var night_again: Array = Game.kinds_for_run(nr2 + 18, opk_all_avail)
        var night_first: Array = Game.kinds_for_run(nr2, opk_all_avail)
        night_again.sort()
        night_first.sort()
        check(night_again == night_first and Game.is_night(nr2 + 18) and Game.is_night(nr2 + 36), "run %d is a night run again, with the cast of run %d" % [nr2 + 18, nr2])
    check(Game.cycle_run(1) == 1 and Game.cycle_run(18) == 18 and Game.cycle_run(19) == 1 and Game.cycle_run(36) == 18 and Game.cycle_run(37) == 1, "the content cycles every 18 runs")
    check(not Game.is_night(6) and Game.is_night(7) and Game.is_night(9) and not Game.is_night(10) and not Game.is_night(24) and Game.is_night(25) and Game.is_night(27) and not Game.is_night(28), "runs 7-9 and 25-27 are night runs, the others daylight")
    check(Game.kinds_for_run(10, opk_all_avail).size() == 2 and Game.kinds_for_run(10, opk_all_avail).has("croco") and not Game.kinds_for_run(10, opk_all_avail).has("ptero"), "run 10 is like run 1: the bird, and the crocodile for its skunk")

    print("run order")
    var order_want := {1: "day", 6: "day", 7: "night", 9: "night", 10: "water", 12: "water", 13: "moon", 15: "moon", 16: "day", 18: "day",
        19: "day", 24: "day", 25: "night", 27: "night", 28: "day", 33: "day", 34: "day", 36: "day", 43: "night"}
    for r: int in order_want:
        var setting := "day"
        if Game.is_water_run(r):
            setting = "water"
        elif Game.is_moon_run(r):
            setting = "moon"
        elif Game.is_night(r):
            setting = "night"
        check(setting == order_want[r], "run %d is a %s run" % [r, order_want[r]])
    var order_bosses := {3: "boss_beaver", 6: "boss_boar", 9: "boss_cyclop", 12: "boss_alien", 15: "boss_golem", 18: "boss_virus",
        21: "boss_beaver", 24: "boss_boar", 27: "boss_cyclop", 30: "boss_beaver", 33: "boss_boar", 36: "boss_virus"}
    for r: int in order_bosses:
        check(Game.is_boss_run(r) and Enemy.create_boss(r / 3 - 1, 0.0, 0.0).kind == order_bosses[r], "run %d ends with %s" % [r, order_bosses[r]])

    print("phoenix")
    var phx_art := Enemy.is_available("phoenix")
    var with_phx: Array = Game.kinds_for_run(8, opk_all_avail)
    var without_phx: Array = Game.kinds_for_run(8, opk_none_avail)
    check(with_phx.has("phoenix") and not without_phx.has("phoenix") and not Game.kinds_for_run(6, opk_all_avail).has("phoenix") and not Game.kinds_for_run(10, opk_all_avail).has("phoenix") and Game.kinds_for_run(26, opk_all_avail).has("phoenix"), "the phoenix is in the night runs (7-9, 25-27) only, and only with its art")
    if phx_art:
        check(Enemy.create("phoenix", 0.0, 0.0).cfg["frames"].size() == 17 and Enemy.KINDS["phoenix"]["hp"] == 4, "the phoenix has its 17 frames (ashes, birth, flight)")
        var ph := Enemy.create("phoenix", Cfg.SPAWN_X, Cfg.SOIL_Y - 178.0)
        ph.scale_for_run(8)
        ph.anchor()
        var ph_target := Rect2(50.0, 460.0, 40.0, 40.0)
        check(not ph.hittable() and ph.ai_state == "ashes", "it starts as burning ashes: harmless, acorns pass through")
        var ph_frames := {}
        var ph_born_at := -1
        var ph_fly_at := -1
        var ph_x0 := ph.x
        var ph_shot := ""
        var ph_leave_at := -1
        var ph_hover_x := 0.0
        for i in 1400:
            ph.update(5.0, dt, ph_target)
            ph_frames[ph.frame_idx] = true
            if ph_born_at < 0 and ph.ai_state == "birth":
                ph_born_at = i
            if ph_fly_at < 0 and ph.ai_state == "fly":
                ph_fly_at = i
            if ph.ai_state == "fly" and i == ph_fly_at + 180:
                ph_hover_x = ph.x
            var got := ph.take_shot()
            if got != "" and ph_shot == "":
                ph_shot = got
            if ph_leave_at < 0 and ph.ai_state == "leave":
                ph_leave_at = i
            if not ph.active:
                break
        check(ph_born_at > 0 and ph_x0 - 5.0 * ph_born_at <= Cfg.SCREEN_W - ph.w - Enemy.PHOENIX_HATCH_X + 6.0, "the ashes scroll in with the ground and the phoenix is born once on screen (tick %d)" % ph_born_at)
        check(ph_fly_at - ph_born_at < 40 and ph_fly_at - ph_born_at > 20, "the birth is quick: about half a second from the first flame to the first wing beat (%d ticks)" % (ph_fly_at - ph_born_at))
        check(ph_fly_at > ph_born_at and ph_frames.has(4) and ph_frames.has(8) and ph_frames.has(9) and ph_frames.has(16), "...born over its 5 frames, then it flies over its 8 (frames seen %d)" % ph_frames.size())
        check(absf(ph_hover_x - (Cfg.SCREEN_W - ph.w - 30.0)) < 10.0, "it hovers on the right of the screen (x=%.0f) while the world scrolls on" % ph_hover_x)
        check(ph_shot == "fireball", "it throws fireballs while it hovers")
        check(ph_leave_at > ph_fly_at + 400 and not ph.active, "after a while it flies off to the left and is gone")
        var ph2 := Enemy.create("phoenix", 600.0, 100.0)
        ph2.scale_for_run(8)
        ph2.ai_state = "fly"
        ph2.air = true
        check(ph2.hittable(), "a flying phoenix can be hit")
        check(ph2.hit(ph2.hp) and ph2.defeated, "...and defeated")
        # the fireball flies at the squirrel
        game.new_game()
        _quiet(game)
        var ph3 := Enemy.create("phoenix", 600.0, 200.0)
        ph3.ai_state = "fly"
        ph3.air = true
        game.layers["air"].add_child(ph3)
        game.enemies.append(ph3)
        game._fire_enemy_shot(ph3, "fireball")
        var fb: EnemyShot = game.enemy_shots[game.enemy_shots.size() - 1]
        check(fb.kind == "fireball" and fb.vx < 0.0 and fb.vy > 0.0, "the fireball leaves its beak, aimed down-left at the squirrel")
        for i in 160:
            game.frame(dt)
            if game.squirrel.game_over:
                break
        check(game.squirrel.game_over, "...and a fireball that reaches the squirrel is lethal")
        # the fireball flies at where the squirrel was when the throw STARTED, not where it is when it leaves
        game.new_game()
        _quiet(game)
        var ph4 := Enemy.create("phoenix", 540.0, 200.0)
        ph4.ai_state = "fly"
        ph4.air = true
        ph4.can_shoot = true
        ph4.shoot_cd = 0.0
        game.layers["lit"].add_child(ph4)
        game.enemies.append(ph4)
        var aim_start: Vector2 = game.squirrel.rect().get_center()
        ph4.update(0.0, dt, game.squirrel.rect())
        check(ph4.shoot_telegraph > 0.0 and ph4.shoot_aim == aim_start, "the throw starts: the squirrel's position is noted (%s)" % [ph4.shoot_aim])
        game.squirrel.y -= 120.0  # the squirrel jumps while the phoenix blinks
        var ph_fired := ""
        for i in 60:
            ph4.update(0.0, dt, game.squirrel.rect())
            ph_fired = ph4.take_shot()
            if ph_fired != "":
                break
        check(ph_fired == "fireball", "...the fireball leaves after the warning")
        game._fire_enemy_shot(ph4, "fireball")
        var fb4: EnemyShot = game.enemy_shots[game.enemy_shots.size() - 1]
        var beak4 := Vector2(ph4.x + ph4.w * 0.14, ph4.y + ph4.h * 0.34)
        var want_dir: Vector2 = (aim_start - beak4).normalized()
        var now_dir: Vector2 = (game.squirrel.rect().get_center() - beak4).normalized()
        check(fb4.vx / 5.5 > want_dir.x - 0.01 and fb4.vx / 5.5 < want_dir.x + 0.01 and fb4.vy / 5.5 > want_dir.y - 0.01 and fb4.vy / 5.5 < want_dir.y + 0.01 and absf(want_dir.y - now_dir.y) > 0.1, "...and it flies at the old position, not at where the squirrel is now")
        # spawning: night runs only, one at a time, never during the boss
        game.new_game()
        game.run = 6
        game.start_run()
        game.scroll_offset = 9000.0
        game._spawn_phoenix()
        check(game.enemies.filter(func(e: Enemy) -> bool: return e.kind == "phoenix").is_empty(), "no ashes in a daylight run")
        game.run = 8
        game.start_run()
        game.scroll_offset = 9000.0
        game._spawn_phoenix()
        game.scroll_offset += 9000.0
        game._spawn_phoenix()
        check(game.enemies.filter(func(e: Enemy) -> bool: return e.kind == "phoenix").size() == 1, "a night run sends in burning ashes, one phoenix at a time")
        game.boss_spawned = true
        for e: Enemy in game.enemies.duplicate():
            game._drop(game.enemies, e)
        game.scroll_offset += 9000.0
        game._spawn_phoenix()
        check(game.enemies.filter(func(e: Enemy) -> bool: return e.kind == "phoenix").is_empty(), "...and none during the boss fight")
    else:
        game.new_game()
        game.run = 8
        game.start_run()
        game.scroll_offset = 9000.0
        game._spawn_phoenix()
        check(game.enemies.filter(func(e: Enemy) -> bool: return e.kind == "phoenix").is_empty(), "no phoenix art: it never spawns (and no crash)")
    var halo_fb := EnemyShot.create("fireball", 600.0, 300.0, Vector2(-1.0, 0.0))
    game.layers["shots"].add_child(halo_fb)
    check(halo_fb._halo != null and halo_fb._halo.material is CanvasItemMaterial and (halo_fb._halo.material as CanvasItemMaterial).blend_mode == CanvasItemMaterial.BLEND_MODE_ADD and halo_fb._halo.scale.x * 128.0 > halo_fb.w * 2.5, "the phoenix fireball has a light halo (additive glow, much wider than the ball)")
    var halo_s0 := halo_fb._halo.scale.x
    for i in 8:
        halo_fb.update(dt)
    check(not is_equal_approx(halo_fb._halo.scale.x, halo_s0), "...that pulses as it flies")
    game.layers["shots"].remove_child(halo_fb)
    halo_fb.free()
    var no_halo := EnemyShot.create("gas", 600.0, 300.0)
    game.layers["shots"].add_child(no_halo)
    check(no_halo._halo == null, "other projectiles have none")
    game.layers["shots"].remove_child(no_halo)
    no_halo.free()
    var fb2 := EnemyShot.create("fireball", 600.0, 300.0, Vector2(-1.0, 0.0))
    fb2.update(dt)
    check(fb2.vx < 0.0 and fb2.x < 600.0 - fb2.w / 2.0, "a fireball works without its art too")

    print("snake")
    var snake_art := Enemy.is_available("snake")
    var s_all := func(_k: String) -> bool: return true
    var s_none := func(_k: String) -> bool: return false
    check(Game.kinds_for_run(8, s_all).has("snake") and Game.kinds_for_run(9, s_all).has("snake") and not Game.kinds_for_run(7, s_all).has("snake") and not Game.kinds_for_run(10, s_all).has("snake") and not Game.kinds_for_run(6, s_all).has("snake"), "the snake is in runs 8 and 9 only")
    check(not Game.kinds_for_run(8, s_none).has("snake"), "...and only with its art")
    if snake_art:
        var sn := Enemy.create("snake", 600.0, Cfg.SOIL_Y - 53.0)
        check(sn.cfg["frames"].size() == 4 and sn.hp == 2 and sn.rect().size.y <= 125.0 and absf(sn.rect().end.y - Cfg.SOIL_Y) < 1.0, "the snake has its 4 frames, 2 hp, is jumpable (%.0f px) and stands on the ground" % sn.rect().size.y)
        check(sn.rect().size.x < sn.w * 0.5 and is_equal_approx(sn.rect().position.x, sn.x), "only its head and neck are solid (%.0f of %.0f px)" % [sn.rect().size.x, sn.w])
        var sn_frames := {}
        var sn_x0 := sn.x
        for i in 60:
            sn.update(5.0, dt)
            sn_frames[sn.frame_idx] = true
        check(sn_frames.size() == 4 and sn_x0 - sn.x > 60.0 * 5.0, "it slithers through its 4 frames, faster than the ground scrolls (%.0f px in 1 s)" % (sn_x0 - sn.x))
        game.new_game()
        game.run = 8
        game.start_run()
        game.scroll_offset = 9000.0
        game._spawn_ground_enemies()
        check(not game.enemies.filter(func(e: Enemy) -> bool: return e.kind == "snake").is_empty(), "a night run 8 sends in snakes")
        game.run = 7
        game.start_run()
        game.scroll_offset = 9000.0
        game._spawn_ground_enemies()
        check(game.enemies.filter(func(e: Enemy) -> bool: return e.kind == "snake").is_empty(), "...but not run 7")
    else:
        game.new_game()
        game.run = 8
        game.start_run()
        game.scroll_offset = 9000.0
        game._spawn_ground_enemies()
        check(game.enemies.filter(func(e: Enemy) -> bool: return e.kind == "snake").is_empty(), "no snake art: it never spawns (and no crash)")

    # what really spawns in a run: only that run's kinds (the spawn timers are driven by hand)
    for r in [1, 2, 3, 4, 5, 6, 16, 17, 18]:
        game.new_game()
        game.run = r
        game.start_run()
        game.invuln_timer = 1e9
        var allowed := Game.kinds_for_run(r)
        var spawned := {}
        for step in 160:
            game.scroll_offset += 120.0
            game._spawn_ground_enemies()
            game._spawn_birds()
            game._spawn_flyers()
            game._spawn_ptero(true)
            for sp_e: Enemy in game.enemies:
                spawned[sp_e.kind] = true
            for sp_d: Enemy in game.enemies.duplicate():
                game._drop(game.enemies, sp_d)
        var stray: Array = spawned.keys().filter(func(k: String) -> bool: return not allowed.has(k))
        check(stray.is_empty() and spawned.size() == allowed.size(), "run %d spawns only %s (saw %s)" % [r, allowed, spawned.keys()])
    game.new_game()
    game.run = 1
    game.start_run()
    var gap1: float = game.gap_factor
    game.run = 3
    game.start_run()
    var gap3: float = game.gap_factor
    game.run = 4
    game.start_run()
    check(gap1 == 1.0 and gap3 < gap1 and is_equal_approx(game.gap_factor, 1.0), "spawns get denser over three runs, then ease off")

    print("night mode")
    check(not Game.is_night(6) and Game.is_night(7) and Game.is_night(8) and Game.is_night(9) and not Game.is_night(10), "runs 7 to 9 are played at night")
    game.new_game()
    game.run = 6
    game.start_run()
    check(game.background.modulate == Color.WHITE and game.layers["trees"].modulate == Color.WHITE and game.layers["player"].modulate == Color.WHITE, "run 6 is in daylight")
    game.scroll_offset = 5000.0
    game._spawn_torches()
    check(game.torches.is_empty(), "...with no torches")
    game.run = 7
    game.start_run()
    check(game.background.modulate.r < 0.25 and game.background.modulate.b < 0.4, "run 7: the sky is very dark")
    check(game.layers["trees"].modulate.r < 0.6 and game.layers["ground"].modulate.r < 0.6 and game.layers["boxes"].modulate.r < 0.6, "...and so is everything else (darker than the day)")
    check(game.layers["player"].modulate.r > game.layers["trees"].modulate.r and game.layers["shots"].modulate == Color.WHITE and game.layers["popups"].modulate == Color.WHITE, "...except the shots and popups, and the squirrel stays readable")
    game.hud.refresh(game._hud_state())
    check(game.hud.score_label.get_theme_color("font_color") == Color.WHITE, "the HUD text turns white")
    var torch_spawns := 0
    var last_count := 0
    var torch_x := []
    for step in 100:
        game.scroll_offset += 100.0
        game._spawn_torches()
        if game.torches.size() > last_count:
            torch_spawns += 1
            torch_x.append(game.scroll_offset)
        last_count = game.torches.size()
        for tc: Torch in game.torches.duplicate():
            game._drop(game.torches, tc)
        last_count = 0
    var gap_ok := true
    for k in range(1, torch_x.size()):
        gap_ok = gap_ok and torch_x[k] - torch_x[k - 1] >= Game.TORCH_SPACING and torch_x[k] - torch_x[k - 1] <= Game.TORCH_SPACING + 500.0
    check(torch_spawns >= 7 and torch_spawns <= 12 and gap_ok, "a torch is planted on a regular basis (%d over 10000 px, gaps %s)" % [torch_spawns, torch_x])
    game.scroll_offset += 5000.0
    game._spawn_torches()
    var torch: Torch = game.torches[0]
    check(absf(torch.y + torch.h - (Cfg.SOIL_Y + Torch.SINK)) < 0.5 and torch.x == Cfg.SPAWN_X, "a torch stands on the ground, coming in from the right")
    var x0 := torch.x
    torch.update(5.0, 1.0 / 60.0)
    check(torch.x == x0 - 5.0, "it scrolls with the ground")
    var seen_frames := {}
    for i in 40:
        torch.update(0.0, 1.0 / 60.0)
        seen_frames[torch.flame_index] = true
    check(seen_frames.size() == 7, "the flame plays its 7 frames (saw %d)" % seen_frames.size())
    torch.x = -500.0
    torch.update(1.0, 1.0 / 60.0)
    check(not torch.active, "a torch that left the screen is dropped")
    check(not game.is_ancestor_of(torch) or torch.get_parent() == game.layers["torches"], "torches live in their own layer, behind everything")
    game.run = 10
    game.start_run()
    check(game.background.modulate == Color.WHITE and game.torches.is_empty() and game.layers["player"].modulate == Color.WHITE, "run 10 is back to daylight, torches gone")
    game.hud.refresh(game._hud_state())
    check(game.hud.score_label.get_theme_color("font_color") == Color.BLACK, "...and black HUD text")

    print("moon runs")
    check(not Game.is_moon_run(12) and Game.is_moon_run(13) and Game.is_moon_run(14) and Game.is_moon_run(15) and not Game.is_moon_run(16) and not Game.is_moon_run(4) and not Game.is_moon_run(31), "only runs 13, 14 and 15 are on the moon")
    for mr in [13, 14, 15]:
        game.run = mr
        game.start_run()
        game.hud.refresh(game._hud_state())
        check(game.background.moon and game.background.modulate == Color.WHITE and game.hud.score_label.get_theme_color("font_color") == Color.WHITE, "run %d: moon background, white HUD text" % mr)
    game.frame(1.0 / 60.0)
    check(game.background.scroll == game.scroll_offset and game.scroll_offset > 0.0, "it scrolls with the run")
    check((game.background.moon_surface_tex != null) == Background.moon_art_available(), "the moon art is used when it is there (%s)" % Background.moon_art_available())
    if Background.moon_art_available():
        var ground_img: Image = game.background.moon_surface_tex.get_image()
        var level := true  # the ground's top is one straight, solid line
        for gx in ground_img.get_width():
            level = level and ground_img.get_pixel(gx, 0).a == 1.0
        check(game.background.moon_surface_tex.get_width() >= Cfg.SCREEN_W and game.background.moon_sky_tex.get_width() >= Cfg.SCREEN_W and Background.MOON_SURFACE_Y + ground_img.get_height() == Cfg.SCREEN_H and game.background.moon_sky_tex.get_height() > Background.MOON_SURFACE_Y, "...its layers cover the screen")
        check(level and Background.MOON_SURFACE_Y <= Cfg.SOIL_Y and Cfg.SOIL_Y - Background.MOON_SURFACE_Y <= 6.0, "...the ground is cut level, where the characters stand")
    game.run = 13
    _quiet(game)
    check(game.clouds.is_empty() and Game.cloud_rows(13).is_empty(), "no clouds on the moon")
    game.next_tree = 0.0
    game.scroll_offset = 5000.0
    game._spawn_trees()
    check(game.trees.is_empty(), "...and no trees")
    for i in 600:
        game._spawn_rainbow()
    check(game.rainbows.size() == 1 and game.rainbows[0].y == Game.MOON_PICKUP_Y, "a rainbow acorn floats in without a cloud")
    var jump_top: float = Cfg.SOIL_Y - game.squirrel.h - Cfg.MAX_JUMP_HEIGHT
    check(Game.MOON_PICKUP_Y + 30.0 > jump_top and Game.MOON_PICKUP_Y < Cfg.SOIL_Y - game.squirrel.h, "...a jump from the ground reaches it, walking does not")
    game._clear(game.rainbows)
    game.next_life = 0.0
    game._spawn_life_pickup()
    check(game.life_pickups.size() == 1 and game.life_pickups[0].y == Game.MOON_PICKUP_Y, "so does the 1UP heart")
    var moon_casts := {13: ["space_skunk", "space_tank", "spaceman"], 14: ["space_skunk", "space_tank", "spaceman"], 15: ["space_skunk", "space_tank", "spaceman"]}
    for mr: int in moon_casts:
        for has_art: bool in [true, false]:
            var cast: Array = Game.kinds_for_run(mr, func(_k: String) -> bool: return has_art)
            check(not cast.is_empty() and cast.all(func(k: String) -> bool: return not Enemy.KINDS[k]["air"]), "run %d: nothing that flies (local art: %s) %s" % [mr, has_art, cast])
        var full: Array = Game.kinds_for_run(mr, func(_k: String) -> bool: return true)
        full.sort()
        check(full == moon_casts[mr], "run %d: space skunk, spaceman and space tank, no crocodile %s" % [mr, full])
    game.run = 13
    game.start_run()
    var flew := false
    for i in 2400:
        game.run_time = 0.0
        game.squirrel.reset()
        game.invuln_timer = 1.0
        game.frame(1.0 / 60.0)
        flew = flew or game.enemies.any(func(e: Enemy) -> bool: return e.air and not e.defeated)
    check(not flew, "no bird or pterodactyl shows up on the moon")
    game.run = 13
    game.start_run()
    var met := {}
    var gassed := false
    for i in 3000:
        game.run_time = 0.0
        game.squirrel.reset()
        game.invuln_timer = 1.0
        game.frame(1.0 / 60.0)
        for e: Enemy in game.enemies:
            met[e.kind] = true
        gassed = gassed or game.enemy_shots.any(func(es: EnemyShot) -> bool: return es.kind == "gas")
    check(met.has("space_skunk") and met.has("spaceman") and met.has("space_tank") and not met.has("skunk") and not met.has("mole") and not met.has("croco"), "space skunks, spacemen and tanks come in, no skunk, mole or crocodile %s" % [met.keys()])
    check(gassed, "the space skunk lets off its gas")
    var ss := Enemy.create("space_skunk", 400.0, 400.0)
    check(ss.cfg["frames"].size() == 3 and ss.sprite != null and absf(ss.rect().end.y - (400.0 + 0.96 * ss.h)) < 0.5 and ss.hp == Enemy.KINDS["skunk"]["hp"], "it has its 3 helmeted frames and is as tough as a skunk")
    ss.free()
    game.run = 16
    check(Game.kinds_for_run(16).has("skunk") and not Game.kinds_for_run(16).has("space_skunk") and not Game.kinds_for_run(16).has("spaceman"), "run 16 has the plain skunk again")
    # a spaceman's jump on the moon: higher, longer, and its poses spread over the whole of it
    game.run = 13
    _quiet(game)
    var sm := Enemy.create("spaceman", 700.0, Cfg.SOIL_Y - 80.0)
    sm.leap()
    var sm_top := 0.0
    var sm_air := 0
    var sm_last_pose_at := 0
    while sm.ai_state == "jump" and sm_air < 600:
        sm.update(0.0, 1.0 / 60.0, Rect2())
        sm_air += 1
        sm_top = maxf(sm_top, sm.base_y - sm.y)
        if sm_last_pose_at == 0 and sm.frame_idx == Enemy.SPACE_JUMP_FIRST + 3:
            sm_last_pose_at = sm_air
    check(sm_air > Enemy.SPACE_AIR_TICKS * 1.7 and sm_top > 200.0 and sm_last_pose_at > sm_air * 0.65, "the spaceman floats too: %d px, %d ticks, coming-down pose from tick %d" % [sm_top, sm_air, sm_last_pose_at])
    sm.free()
    # [highest the feet get above the ground, ticks in the air] for a jump in run `jr`
    var squirrel_jump := func(jr: int) -> Array:
        game.run = jr
        _quiet(game)
        game._clear(game.clouds)
        game.do_jump()
        var peak := 0.0
        var air_ticks := 0
        while air_ticks < 400 and (air_ticks == 0 or game.squirrel.velocity_y != 0.0):
            game.squirrel.update([], [])
            peak = maxf(peak, game.squirrel.ground_y - game.squirrel.y)
            air_ticks += 1
        return [peak, air_ticks]
    var croco_jump := func(jr: int) -> Array:
        game.run = jr
        _quiet(game)
        var croc := Enemy.create("croco", 700.0, Cfg.SOIL_Y - 80.0)
        croc.ai_timer = 0.0
        var peak := 0.0
        var air_ticks := 0
        for i in 400:
            croc.update(0.0, 1.0 / 60.0, Rect2())
            if croc.ai_state == "air":
                air_ticks += 1
                peak = maxf(peak, croc.base_y - croc.y)
            elif air_ticks > 0:
                break
        croc.free()
        return [peak, air_ticks]
    for jumper: Array in [["the squirrel", squirrel_jump], ["the crocodile", croco_jump]]:
        var earth: Array = jumper[1].call(4)
        var moon_jump: Array = jumper[1].call(13)
        check(moon_jump[0] > earth[0] * 1.7 and moon_jump[1] > earth[1] * 1.7, "%s jumps higher and longer on the moon (%d px, %d ticks; on earth %d px, %d ticks)" % [jumper[0], moon_jump[0], moon_jump[1], earth[0], earth[1]])
        if jumper[0] == "the squirrel":
            check(Cfg.SOIL_Y - game.squirrel.h - moon_jump[0] > 0.0, "...without leaving the screen")
    game.run = 16
    _quiet(game)
    check(not game.background.moon and not game.clouds.is_empty(), "run 16 is back on earth, with its clouds")
    check(Cfg.gravity_scale == 1.0 and Game.kinds_for_run(16).has("bird") and Game.kinds_for_run(16).has("ptero"), "...its usual gravity and its birds")

    print("Diver Armor")
    game.new_game()
    _quiet(game)
    check(not Weapons.ORDER.has("rainbow") and not Weapons.ORDER.has("harpoon") and Weapons.DEFS.has("harpoon"), "no rainbow beam; the harpoon is not sold")
    game.loadout.coins = 100
    var arm_row := func() -> Dictionary:
        return Shop.rows(game.loadout, 2, false).filter(func(r: Dictionary) -> bool: return r["id"] == Shop.ARMOR_ROW)[0]
    check(arm_row.call()["enabled"] and arm_row.call()["status"] == Lang.t("%d coins", [Weapons.ARMOR_PRICE]), "the shop offers the Diver Armor")
    check(Shop.activate(game.loadout, Shop.ARMOR_ROW).contains("ready") and game.loadout.armor_ready and game.loadout.coins == 100 - Weapons.ARMOR_PRICE, "buying it pays and arms the next run")
    check(arm_row.call()["status"] == Lang.t("READY") and not arm_row.call()["enabled"], "...the row then reads READY and is disabled")
    check(Shop.activate(game.loadout, Shop.ARMOR_ROW).contains("already") and game.loadout.coins == 100 - Weapons.ARMOR_PRICE, "...and cannot be bought twice")
    var poor := Loadout.new()
    check(not poor.buy_armor() and not poor.armor_ready, "not enough coins: no armor")
    _quiet(game)  # (starts the next run)
    check(game.armored and not game.loadout.armor_ready and game.weapon == "harpoon" and game.loadout.equipped == "acorn", "the next run wears it (and uses it up) and throws harpoons")
    game.do_jump()
    check(game.squirrel.velocity_y == 0.0 and not game.squirrel.is_jumping, "the armor cannot jump")
    game.weapon = "harpoon"
    game.cycle_weapon()
    check(game.weapon == "harpoon", "...nor switch weapons")
    game.acorns = 5
    game.do_throw()
    check(game.shots.size() == 1 and game.shots[0].kind == "harpoon" and game.acorns == 4 and game.shots[0].damage == 1 and not game.shots[0].pierce, "a harpoon costs 1 acorn and flies like an acorn")
    check(game.shots[0].x >= game.squirrel.x + game.squirrel.w, "...leaving the gun's muzzle")
    var hp_skunk := Enemy.create("skunk", 400.0, 430.0)
    game.layers["ground"].add_child(hp_skunk)
    game.enemies.append(hp_skunk)
    game._damage_enemy(hp_skunk, game.shots[0].damage)
    check(hp_skunk.defeated, "...and hurts like one")
    check(game.armor_hp == Weapons.ARMOR_HP and Weapons.ARMOR_HP == 30, "the armor starts with 30 health points")
    var arm_tree := TreeProp.new()
    arm_tree.place(300.0, 425.0)
    game.layers["trees"].add_child(arm_tree)
    game.trees.append(arm_tree)
    for i in 400:
        game.frame(dt)
    check(not game.squirrel.game_over and game.loadout.lives == Weapons.START_LIVES and game.armor_hp == 29 and not game.trees.has(arm_tree), "walking into a tree costs 1 health point (no death)")
    var arm_foe := Enemy.create("skunk", 300.0, 430.0)
    game.layers["ground"].add_child(arm_foe)
    game.enemies.append(arm_foe)
    for i in 300:
        game.frame(dt)
    check(not game.squirrel.game_over and game.armor_hp == 28, "an opponent reaching the diver costs 1 health point")
    var arm_gas := EnemyShot.create("gas", game.squirrel.x + 20.0, game.squirrel.y + 20.0)
    game.layers["shots"].add_child(arm_gas)
    game.enemy_shots.append(arm_gas)
    for i in 8:
        game.frame(dt)
    check(not game.squirrel.game_over and game.armor_hp == 27, "a gas cloud costs 1 health point once, not once per tick")
    game._spawn_boss()
    game.boss.boss_state = "charge"
    game.boss.x = 240.0
    game.boss.prev_x = 240.0
    game.boss.sync()
    for i in 60:
        game.frame(dt)
    check(not game.squirrel.game_over and game.armor_hp == 26, "the boss charging into the diver costs 1 health point")
    var arm_box := Box.new()
    arm_box.place(game.squirrel.x + 30.0, game.squirrel.y - 20.0)  # (its top is above the feet: a side-hit, not a landing)
    game.layers["boxes"].add_child(arm_box)
    game.boxes.append(arm_box)
    for i in 30:
        game.frame(dt)
    check(not game.squirrel.game_over and game.armor_hp == 26, "running into a box costs nothing")
    arm_box.active = false
    for i in 60:
        game.frame(dt)  # (back on the ground)
    game.armor_hp = 1
    var lives_b: int = game.loadout.lives
    game._hurt()
    check(not game.armored and game.armor_hp == 0 and game.weapon == "acorn" and game.loadout.lives == lives_b and not game.squirrel.game_over
        and game.invuln_timer > 0.0 and game.announce_text == Lang.t("ARMOR BROKEN!"), "at 0 the armor breaks: no life lost, the old weapon is back, a brief grace")
    game.do_jump()
    check(game.squirrel.velocity_y < 0.0, "...the squirrel can jump again")
    game.invuln_timer = 0.0
    game._hurt()
    check(game.squirrel.game_over, "...and the next hit is lethal as usual")
    game._complete_run(false)
    game._begin_next_run()
    _quiet(game)
    check(not game.armored and game.weapon == "acorn" and not game.squirrel.diver, "the run after is a plain squirrel with its old weapon again")
    game.do_jump()
    check(game.squirrel.velocity_y < 0.0, "...that can jump")
    # the armored squirrel is alive for the whole boss fight, so the run ends 2 s after the boss falls
    game.new_game()
    game.run = 3
    game.loadout.armor_ready = true
    _quiet(game)  # (starts run 3 in the armor)
    check(game.armored and Game.is_boss_run(game.run), "a boss run in the armor")
    game.run_time = Game.RUN_SECONDS - 0.01
    game.frame(dt)
    game.frame(dt)
    var lives_before: int = game.loadout.lives
    game._damage_enemy(game.boss, 999)
    game.boss.y = Cfg.SCREEN_H + 50.0  # it has already fallen off screen: its node gets freed
    game.frame(dt)
    await process_frame  # (queue_free only happens between frames)
    check(game.boss == null, "the fallen boss node is really gone")
    for i in 59:
        game.frame(dt)
    check(game.armored and game.phase == "run" and game.boss_down_time > 0.9, "armored: the run is still going 1 s after the boss falls")
    for i in 70:
        game.frame(dt)
    check(game.phase == "run_complete" and game.complete_boss and game.loadout.lives == lives_before + 1, "...and completes (boss defeated, +1 life) after the 2 s")

    game.new_game()
    game.loadout.coins = 100
    check(Shop.activate(game.loadout, Shop.LIFE_ROW) == "Extra life!" and game.loadout.lives == 4 and game.loadout.coins == 100 - Weapons.LIFE_PRICE and Weapons.LIFE_PRICE == 90, "the shop sells extra lives, 90 coins each")
    game.loadout.lives = 6
    check(Shop.activate(game.loadout, Shop.LIFE_ROW).contains("maximum") and game.loadout.lives == 6, "...up to a maximum of 6")
    game.new_game()
    game.run = 3
    game.start_run()
    _quiet(game)
    game.run_time = Game.RUN_SECONDS - 0.01
    game.frame(dt)
    game._damage_enemy(game.boss, 999)
    for i in 130:  # the game runs on for 2 s after the kill
        game.frame(dt)
    check(game.complete_life and game.loadout.lives == 4 and game.hud.banner.text.contains("+1 life"), "defeating a boss earns a life")
    check(Enemy.KINDS["skunk"]["coins"] >= 3 and Enemy.KINDS["ptero"]["coins"] >= 8 and Enemy.KINDS["croco"]["coins"] > Enemy.KINDS["skunk"]["coins"], "kills pay more, depending on the opponent")

    print("bosses")
    var boss_kinds: Array[String] = []
    for tier in 12:
        var bb := Enemy.create_boss(tier, 0.0, 0.0)
        boss_kinds.append(bb.kind)
        var tallest := 170.0 if bb.kind == "boss_golem" else 125.0  # (the golem is jumped on the moon)
        check((bb.flies() or bb.rect().size.y <= tallest) and bb.hp >= 10, "boss %s (tier %d) is jumpable unless it flies (%.0f px tall) and tough (%d hp)" % [bb.kind, tier, bb.rect().size.y, bb.hp])
    check(boss_kinds == ["boss_beaver", "boss_boar", "boss_cyclop", "boss_alien", "boss_golem", "boss_virus", "boss_beaver", "boss_boar", "boss_cyclop", "boss_beaver", "boss_boar", "boss_virus"], "bosses cycle beaver, boar, cyclops, alien (run 12), rock golem (run 15), virus monster (run 18), then again without the alien and the golem %s" % [boss_kinds])
    check(Enemy.create_boss(0, 0.0, 0.0).kind == "boss_beaver" and Enemy.create_boss(6, 0.0, 0.0).kind == "boss_beaver", "runs 3 and 21 keep the beaver")
    check(Enemy.create_boss(2, 0.0, 0.0).kind == "boss_cyclop" and Enemy.create_boss(2, 0.0, 0.0).hp == 36 and Enemy.create_boss(8, 0.0, 0.0).hp == 42, "the cyclops (run 9) has 36 hp, 6 more on the next cycle")
    game.new_game()
    game.run = 9
    game.start_run()
    game.run_time = Game.RUN_SECONDS - 0.01
    game.frame(dt)
    game.frame(dt)
    check(game.boss != null and game.boss.kind == "boss_cyclop", "the boss at the end of run 9 is the cyclops")
    # the virus monster lobs viruses with its tail instead of spitting fire
    var vb := Enemy.create_boss(5, 540.0, 310.0)
    vb.boss_state = "idle"
    vb.shoot_cd = 0.0
    var frames_seen := {}
    var thrown_at := -1.0
    var t := 0.0
    var fire_seen := false
    var cut_short := false
    var was_idle_throwing := false
    for i in 200:
        was_idle_throwing = vb.boss_state == "idle" and vb.virus_t >= 0.0
        vb.update(3.0, dt)
        cut_short = cut_short or (was_idle_throwing and vb.boss_state != "idle" and vb.virus_t >= 0.0)
        t += dt
        frames_seen[vb.frame_idx] = true
        var shot := vb.take_shot()
        fire_seen = fire_seen or shot == "fire"
        if shot == "virus" and thrown_at < 0.0:
            thrown_at = t
    check(thrown_at > 0.5 and thrown_at < 1.2 and not fire_seen, "the virus monster throws a virus about 0.8 s into its throw (%.2f s), no fireballs" % thrown_at)
    if vb.cfg["frames"].size() >= 9:
        check(frames_seen.has(0) and frames_seen.has(4) and frames_seen.has(6) and frames_seen.has(8), "...playing its throwing poses (frames %s)" % [frames_seen.keys()])
    check(not cut_short and vb.boss_state != "enter", "...and a throw is never cut short by the end of its stand (it then warns and charges)")
    var lobbed := EnemyShot.create("virus", 600.0, 330.0, Vector2(70.0, 484.0))
    var lob_near := 9999.0
    var lob_apex := 9999.0
    while lobbed.active:
        lobbed.update(dt)
        lob_near = minf(lob_near, absf(lobbed.rect().get_center().x - 70.0)) if lobbed.y + lobbed.h > 440.0 else lob_near
        lob_apex = minf(lob_apex, lobbed.y)
    check(lob_near < 25.0 and lob_apex < 330.0, "a lobbed virus arcs up and comes down on the squirrel (apex y=%.0f, %.0f px off)" % [lob_apex, lob_near])
    game.new_game()
    _quiet(game)
    var flying := EnemyShot.create("virus", 600.0, 330.0, Vector2(game.squirrel.x + 20.0, game.squirrel.y + 40.0))
    game.layers["shots"].add_child(flying)
    game.enemy_shots.append(flying)
    for i in 90:
        game.frame(dt)
        if game.squirrel.game_over:
            break
    check(game.squirrel.game_over, "a virus that lands on the squirrel is lethal")
    game.new_game()
    _quiet(game)
    game.squirrel.velocity_y = Cfg.JUMP_STRENGTH  # jumps over it
    var dodged := EnemyShot.create("virus", 600.0, 330.0, Vector2(game.squirrel.x + 20.0, game.squirrel.y + 40.0))
    game.layers["shots"].add_child(dodged)
    game.enemy_shots.append(dodged)
    game.squirrel.y = 300.0
    game.squirrel.velocity_y = -2.0
    var shot_down := Shot.create("acorn", dodged.x - 5.0, dodged.y)
    game._shot_hits_enemy_shots(shot_down)
    check(not dodged.active, "an acorn shoots a virus down")


    # the cyclops: earthquake (a ground wave and a screen shake), club attack, walking
    var cy := Enemy.create_boss(2, 520.0, 300.0)
    cy.boss_state = "idle"
    cy.shoot_cd = 0.0
    var cy_frames := {}
    var cy_quake_at := -1.0
    var cy_shots: Array[String] = []
    var cy_t := 0.0
    var cy_cut := false
    for i in 150:
        var was_q := cy.quake_t >= 0.0
        cy.update(3.0, dt)
        cy_t += dt
        cy_frames[cy.frame_idx] = true
        var got := cy.take_shot()
        if got != "":
            cy_shots.append(got)
            if got == "quake" and cy_quake_at < 0.0:
                cy_quake_at = cy_t
        cy_cut = cy_cut or (was_q and cy.quake_t < 0.0 and cy_t < 1.9)
    check(cy_quake_at > 1.0 and cy_quake_at < 1.5 and not cy_shots.has("fire") and not cy_shots.has("virus") and not cy_cut, "the cyclops brings an earthquake down about 1.25 s into its stomp (%.2f s), no fireballs" % cy_quake_at)
    if cy.cfg["frames"].size() >= 20:
        check(cy_frames.has(0) and cy_frames.has(14) and cy_frames.has(17) and cy_frames.has(19), "...playing its earthquake poses (frames %s)" % [cy_frames.keys()])
        var cy2 := Enemy.create_boss(2, 520.0, 300.0)
        cy2.boss_state = "warn"
        var winds := {}
        for i in 60:
            cy2.update(3.0, dt)
            winds[cy2.frame_idx] = true
        check(winds.has(4) and winds.has(8), "...and its club wind-up before the charge (frames %s)" % [winds.keys()])
        var lunges := {}
        for i in 40:
            cy2.update(3.0, dt)
            lunges[cy2.frame_idx] = true
        check(cy2.boss_state == "charge" and (lunges.has(9) or lunges.has(10)), "...then it lunges with the club out front")
        var cy3 := Enemy.create_boss(2, 520.0, 300.0)
        check(cy3.rect().size.y <= 125.0 and cy3.rect().size.y > 90.0, "the cyclops is a big but jumpable body (%.0f px tall)" % cy3.rect().size.y)
    game.new_game()
    _quiet(game)
    game.shake = 0.0
    var cy4 := Enemy.create_boss(2, 520.0, 300.0)
    game.layers["ground"].add_child(cy4)
    game.enemies.append(cy4)
    game._fire_enemy_shot(cy4, "quake")
    var wave: EnemyShot = game.enemy_shots[game.enemy_shots.size() - 1]
    check(wave.kind == "quake" and wave.vx < 0.0 and absf(wave.y + wave.h - Cfg.SOIL_Y) < 20.0 and wave.h < 45.0, "the earthquake sends a low ground wave rolling left (%.0f px tall)" % wave.h)
    check(game.shake > 0.0, "...and the screen shakes")
    game.frame(dt)
    check(game.layers["ground"].position != Vector2.ZERO or game.background.position != Vector2.ZERO, "the layers are nudged while it shakes")
    check(Game.SHAKE_TIME == 1.0 and Game.SHAKE_PX == 10.0, "the shake lasts 1 s and throws the screen up to 10 px")
    var shake_max := 0.0
    var shake_late := 0.0
    var shake_ticks := 1
    while game.shake > 0.0 and shake_ticks < 200:
        game.frame(dt)
        shake_ticks += 1
        var off: Vector2 = game.layers["ground"].position
        shake_max = maxf(shake_max, maxf(absf(off.x), absf(off.y)))
        if game.shake < 0.15:
            shake_late = maxf(shake_late, maxf(absf(off.x), absf(off.y)))
    game.frame(dt)
    check(shake_ticks >= 58 and shake_ticks <= 62, "...it lasts about one second (%d ticks)" % shake_ticks)
    check(shake_max > 7.0 and shake_max <= 10.0, "...strong: the screen moves up to %.1f px (never over 10)" % shake_max)
    check(shake_late < shake_max, "...and dies down at the end (%.1f px in the last 0.15 s)" % shake_late)
    check(game.shake == 0.0 and game.layers["ground"].position == Vector2.ZERO and game.background.position == Vector2.ZERO, "...and settle back when it is over")
    game.squirrel.y = game.squirrel.ground_y
    wave.x = game.squirrel.x
    wave.y = Cfg.SOIL_Y - wave.h
    wave.sync()
    game.invuln_timer = 0.0
    game.frame(dt)
    check(game.squirrel.game_over, "the ground wave kills a squirrel standing on the ground...")
    game.new_game()
    _quiet(game)
    var wave2 := EnemyShot.create("quake", game.squirrel.x, Cfg.SOIL_Y - 18.0)
    game.layers["shots"].add_child(wave2)
    game.enemy_shots.append(wave2)
    game.squirrel.y = game.squirrel.ground_y - 120.0  # in the air
    game.squirrel.velocity_y = 0.0
    game.squirrel.update([], [])
    check(not wave2.rect().intersects(game.squirrel.rect()), "...but a jumping one flies over it")

    print("sound")
    var a: AudioHub = game.audio
    var missing: Array[String] = []
    for nm in ["jump", "land", "throw_acorn", "throw_spread", "throw_boomerang", "throw_chestnut", "throw_pinecone", "throw_harpoon", "throw_homing",
            "boom", "hit", "enemy_defeat", "coin", "rainbow_collect", "box_bump", "shield_clang", "warn", "whoosh", "stomp", "dive", "pounce", "roll",
            "hiss", "fireball", "splat", "mole_pop", "boss_roar", "life_lost", "respawn", "shop_bell", "buy", "no_money", "ui_move", "ui_select",
            "ui_back", "pause", "fist_start", "fist_dash", "fist_hit", "fist_turn", "fist_end", "fade", "smash", "dwarf_blip", "dwarf_laugh", "oneup",
            "run_complete"]:
        if a._load_stream(AudioHub.SFX_DIR, nm) == null:
            missing.append(nm)
    for nm in ["run_a", "run_b", "run_c", "boss", "shop", "game_over", "boss_defeated"]:
        if a._load_stream(AudioHub.MUSIC_DIR, nm) == null:
            missing.append("music/" + nm)
    check(missing.is_empty(), "every effect and music track has a sound file %s" % [missing])
    # every sound the game asks for must really exist (the log in sfx() would hide a missing file)
    var used: Array[String] = []
    var rx := RegEx.new()
    rx.compile('(?:sfx\\("|pending_sound = "|cue = ")([a-z_]+)"')
    for src in ["res://scripts/game.gd", "res://scripts/enemy.gd"]:
        for m in rx.search_all(FileAccess.get_file_as_string(src)):
            var found := m.get_string(1)
            if not found.ends_with("_") and not used.has(found):  # "throw_" is a prefix (+ weapon id)
                used.append(found)
    for wid in Weapons.ORDER:
        used.append("throw_" + wid)
    used.append("throw_harpoon")  # the Diver Armor's gun (not in ORDER: not sold)
    var silent: Array[String] = []
    for nm in used:
        if a.sfx_stream(nm) == null:
            silent.append(nm)
    check(used.size() > 30 and silent.is_empty(), "all %d sounds the game plays have a file %s" % [used.size(), silent])
    var kenney: Array[String] = []
    for nm in ["hit", "fist_hit", "shield_clang", "box_bump", "land", "splat", "smash", "stomp", "mole_pop", "shop_bell",
            "coin", "buy", "ui_move", "ui_select", "ui_back", "pause", "no_money"]:
        if not (a._load_stream(AudioHub.SFX_DIR, nm) is AudioStreamOggVorbis):
            kenney.append(nm)
    check(kenney.is_empty(), "the 17 downloaded CC0 sounds take priority over the synthesized ones %s" % [kenney])
    check(a._load_stream(AudioHub.SFX_DIR, "jump") is AudioStreamWAV, "...the rest stay synthesized")
    var loop: AudioStreamWAV = a._load_stream(AudioHub.MUSIC_DIR, "run_a")
    check(loop.loop_mode == AudioStreamWAV.LOOP_FORWARD and loop.loop_end > loop.mix_rate * 10, "music tracks loop (%.1f s)" % loop.get_length())
    var once: AudioStreamWAV = a._load_stream(AudioHub.MUSIC_DIR, "game_over")
    check(once.loop_mode == AudioStreamWAV.LOOP_DISABLED, "jingles do not loop")

    game.new_game()
    _quiet(game)
    game.frame(dt)
    check(a.current_music == "run_a", "runs 1-2 play the first run theme")
    game.run = 3
    game.start_run()
    game.frame(dt)
    check(a.current_music == "run_b", "runs 3-5: the same theme with more layers")
    game.run = 6
    game.start_run()
    game.frame(dt)
    check(a.current_music == "run_c", "run 6+: the tense version")
    _quiet(game)
    game.run = 3
    game.start_run()
    _quiet(game)
    game.run_time = Game.RUN_SECONDS - 0.01
    game.frame(dt)
    game.frame(dt)
    check(a.current_music == "boss" and a.heard("boss_roar"), "the boss brings its own music and a roar")
    game._damage_enemy(game.boss, 999)
    for i in 130:
        game.frame(dt)
    check(a.heard("boss_defeated") and a.current_music == "", "boss defeated: fanfare, music pauses")
    game._enter_shop()
    game.frame(dt)
    check(a.current_music == "shop" and a.heard("shop_bell"), "the shop has its tavern waltz and a bell")

    game.new_game()
    _quiet(game)
    a.played.clear()
    game.do_jump()
    check(a.heard("jump"), "jumping squeaks")
    for i in 80:
        game.frame(dt)
    check(a.heard("land"), "landing thuds")
    for wid in ["acorn", "spread", "boomerang", "chestnut", "pinecone", "harpoon", "homing"]:
        game.weapon = wid
        game.acorns = 9
        game.loadout.stock["chestnut"] = 10  # (a consumable: thrown with D)
        a.played.clear()
        if wid == "chestnut":
            game.throw_chestnut()
        else:
            game.do_throw()
        check(a.heard("throw_" + wid), "weapon %s has its own throw sound" % wid)
    a.played.clear()
    var snd_skunk := Enemy.create("skunk", 400.0, 430.0)
    game.layers["ground"].add_child(snd_skunk)
    game.enemies.append(snd_skunk)
    game._damage_enemy(snd_skunk, 5)
    check(a.heard("enemy_defeat") and a.heard("coin"), "defeating an enemy pops and pays")
    a.played.clear()
    var snd_charger := Enemy.create("beaver", 500.0, 420.0)
    game.layers["ground"].add_child(snd_charger)
    game.enemies.append(snd_charger)
    for i in 200:
        game.frame(dt)
        if a.heard("warn"):
            break
    check(a.heard("warn"), "a telegraphing enemy gives an audible warning")
    game.new_game()
    _quiet(game)
    a.played.clear()
    game.loadout.fists = 1
    game.use_fist()
    check(a.heard("fist_start") and a.heard("fist_dash"), "the Matrix Fist starts with a deep whoom and a dash")
    var lowest_pitch := 1.0
    var muffled := 20500.0
    for i in 80:
        game.frame(dt)
        lowest_pitch = minf(lowest_pitch, a._music[a._active_music].pitch_scale)
        muffled = minf(muffled, a._lowpass.cutoff_hz)
    check(lowest_pitch < 0.8 and muffled < 3000.0, "in slow motion the music drops in pitch (%.2f) and is muffled (%.0f Hz)" % [lowest_pitch, muffled])
    for i in 330:
        game.frame(dt)
    check(a.heard("fist_turn") and a.heard("fist_end") and absf(a._music[a._active_music].pitch_scale - 1.0) < 0.01, "turnaround boom, rewind whoosh, and the music is back to normal")
    game.new_game()
    a.played.clear()
    game.pause()
    check(a.heard("pause"), "pausing has a sound")
    game.frame(dt)
    check(a._lowpass.cutoff_hz <= 900.0, "the music is muffled while paused")
    game.resume()
    game.new_game()
    game.loadout.coins = 100
    game._enter_shop()
    a.played.clear()
    game.shop_selection = 1
    game._menu_input(enter)
    check(a.heard("buy") and a.heard("dwarf_laugh"), "buying: ka-ching and the dwarf laughs")
    a.played.clear()
    game.loadout.coins = 0
    game.shop_selection = 6
    game._menu_input(enter)
    check(a.heard("no_money"), "can't afford it: a buzzer")
    a.played.clear()
    var snd_down := InputEventAction.new()
    snd_down.action = "ui_down"
    snd_down.pressed = true
    game._menu_input(snd_down)
    check(a.heard("ui_move") and a._speak_left > 0, "browsing ticks, and the dwarf mumbles his description")

    print("exploding chestnut packs (D key)")
    game.new_game()
    _quiet(game)
    var cp: Loadout = game.loadout
    cp.coins = 120
    check(cp.stock_left("chestnut") == 0 and cp.stock_left("acorn") == -1 and not game.throw_chestnut(), "no chestnuts at the start: D does nothing")
    check(Shop.activate(cp, "chestnut").contains("x10") and cp.stock_left("chestnut") == 10 and cp.coins == 85 and cp.equipped == "acorn", "one purchase = a pack of 10 chestnuts (the Q weapon does not change)")
    check(Shop.activate(cp, "chestnut").contains("x10") and cp.stock_left("chestnut") == 20 and cp.coins == 50, "buying again adds another 10")
    var crow: Dictionary = Shop.rows(cp, 2, false).filter(func(r: Dictionary) -> bool: return r["id"] == "chestnut")[0]
    check(crow["name"].contains("x10") and crow["name"].contains("(20 left)") and crow["status"] == "35 coins" and crow["detail"].contains("press D"), "the shop shows the pack size, what is left and the key")
    cp.coins = 10
    check(Shop.activate(cp, "chestnut") == "Not enough coins." and cp.stock_left("chestnut") == 20, "too poor for another pack")
    game.start_run()
    game.weapon = "acorn"
    game.acorns = 3
    var chest_event := InputEventAction.new()
    chest_event.action = "chestnut"
    chest_event.pressed = true
    game._input(chest_event)
    check(cp.stock_left("chestnut") == 19 and game.acorns == 3 and game.shots.size() == 1 and game.shots[0].kind == "chestnut", "D throws a chestnut, not an acorn, whatever weapon is equipped")
    game.frame(dt)
    check(game.hud.chestnut_label.visible and game.hud.chestnut_label.text == "x19  [D]", "the HUD shows a chestnut with the count and the key (%s)" % game.hud.chestnut_label.text)
    check(game.hud.fist_icon.visible == false and game.hud.chestnut_icon.position.y == 130.0, "...in the fist's place when there is no fist")
    game.loadout.fists = 2
    game.frame(dt)
    check(game.hud.chestnut_icon.position.y > game.hud.fist_icon.position.y, "...and under it when there are fists")
    game.loadout.fists = 0
    cp.stock["chestnut"] = 1
    check(game.throw_chestnut() and cp.stock_left("chestnut") == 0 and not game.throw_chestnut(), "the last chestnut is used up")
    game.frame(dt)
    check(not game.hud.chestnut_icon.visible, "the HUD icon disappears when there are none")
    cp.stock["chestnut"] = 5
    game.weapon = "acorn"
    var cycled: Array[String] = []
    for i in 8:
        game.cycle_weapon()
        cycled.append(game.weapon)
    check(not cycled.has("chestnut"), "Q never selects the chestnut %s" % [cycled])
    var shots_before: int = game.shots.size()
    game.weapon = "chestnut"  # (e.g. from an old save): a normal throw still works
    game.acorns = 3
    game.do_throw()
    check(game.shots.size() == shots_before + 1 and game.shots[game.shots.size() - 1].kind == "acorn", "SHIFT always throws the equipped weapon (an acorn here)")
    var paused_stock: int = cp.stock_left("chestnut")
    game.pause()
    check(not game.throw_chestnut() and cp.stock_left("chestnut") == paused_stock, "no throwing while paused")
    game.resume()
    Lang.current = "fr"
    check(Lang.t("D - Throw an exploding chestnut").begins_with("D - Lancer") and Lang.t("(%d left)", [3]) == "(3 restantes)", "texts are translated")
    Lang.current = "en"
    game.new_game()
    check(game.loadout.stock_left("chestnut") == 0, "a new game empties the bag")

    print("explosion flash")
    game.new_game()
    _quiet(game)
    game.frame(dt)
    check(game.flash == 0.0 and game.hud.flash_rect.color.a == 0.0, "no flash without an explosion")
    var fl_nut := Shot.create("pinecone", 300.0, 300.0)
    game._add_shot(fl_nut)
    fl_nut.detonate()
    game._update_shots()
    check(game.flash == 1.0, "an explosion triggers the flash")
    game.frame(dt)
    check(game.hud.flash_rect.color.a > 0.45 and game.hud.flash_rect.color.a <= Game.FLASH_STRENGTH, "the whole screen goes white at the start (%.2f)" % game.hud.flash_rect.color.a)
    check(game.hud.flash_rect.size == Vector2(Cfg.SCREEN_W, Cfg.SCREEN_H) and game.hud.flash_rect.color.r == 1.0, "...covering the whole screen")
    for i in 5:
        game.frame(dt)
    var mid_alpha: float = game.hud.flash_rect.color.a
    for i in 15:
        game.frame(dt)
    check(mid_alpha > 0.0 and mid_alpha < 0.45 and game.hud.flash_rect.color.a == 0.0, "it fades out within a fraction of a second (%.2f -> 0)" % mid_alpha)
    var chest_flash := Shot.create("chestnut", 300.0, 300.0)
    game._add_shot(chest_flash)
    chest_flash.detonate()
    game._update_shots()
    check(game.flash == 1.0, "the chestnut's explosion flashes too")

    print("sound volumes")
    game.new_game()
    var vol0: float = game.profile.music_volume
    game.change_volume("music", -0.1)
    check(is_equal_approx(game.profile.music_volume, vol0 - 0.1) and is_equal_approx(a.music_volume, vol0 - 0.1), "music volume changes")
    game.change_volume("sfx", 0.3, true)
    check(game.profile.sfx_volume <= 1.0, "effects volume stays in range")
    game.profile.set_music_volume(0.0)
    game.change_volume("music", 0.1, true)
    game.change_volume("music", 1.0, true)
    check(game.profile.music_volume == 0.0, "past 100 % a volume wraps to 0 (so ENTER alone cycles it)")
    var vids: Array = game.menu_items().map(func(i: Dictionary) -> String: return i["id"])
    check(vids.has("music") and vids.has("sfx"), "the menu has Music and Effects entries")
    check(Lang.t("Music: %d%%", [70]) == "Music: 70%", "...formatted")
    game.profile.set_music_volume(0.4)
    game.profile.set_sfx_volume(0.5)
    var vreload := Profile.new()
    vreload.load_from_disk()
    check(is_equal_approx(vreload.music_volume, 0.4) and is_equal_approx(vreload.sfx_volume, 0.5), "volumes are saved")
    game.profile.set_music_volume(0.7)
    game.profile.set_sfx_volume(0.8)
    a.set_music_volume(0.7)
    a.set_sfx_volume(0.8)

    print("pause menu (ESC)")
    game.new_game()
    _quiet(game)
    var esc := InputEventAction.new()
    esc.action = "ui_cancel"
    esc.pressed = true
    game._input(esc)
    check(game.paused and game.menu_state == "pause", "ESC pauses")
    var off: float = game.scroll_offset
    for i in 30:
        game.frame(dt)
    check(game.scroll_offset == off and game.hud.overlay.visible, "the world is frozen while paused")
    var pids: Array = game.menu_items().map(func(i: Dictionary) -> String: return i["id"])
    check(pids.slice(0, 3) == ["continue", "restart", "language"] and pids.has("quit"), "pause menu: continue, restart, language, controls, quit")
    game._input(esc)
    check(not game.paused, "ESC again continues")
    game._input(esc)
    game.loadout.coins = 7
    game.menu_selection = 1  # restart
    game._input(enter)
    var n4 := 0
    while (game.paused or game.loadout.coins != 0) and n4 < 300:
        game.frame(dt)
        n4 += 1
    check(not game.paused and game.loadout.coins == 0 and game.run == 1, "Restart starts a fresh game")

    print("language")
    check(Lang.current == "en" and Lang.t("Restart") == "Restart", "english by default in tests")
    game.toggle_language()
    check(Lang.current == "fr" and Lang.t("Restart") == "Recommencer", "language switches to french")
    check(Lang.t("Run %d", [2]) == "Run 2" and Lang.t("RUN %d", [2]) == "MANCHE 2", "formatting + fallback to english")
    var fr_ids: Array = game.menu_items().filter(func(i: Dictionary) -> bool: return i["id"] == "language")
    check(fr_ids[0]["text"] == "Langue : Français", "menu shows the language in its own name")
    check(Shop.rows(game.loadout, 2, false)[0]["status"] == "5 pièces" and Shop.rows(game.loadout, 2, false)[0]["detail"].contains("Achète"), "shop is translated")
    var reload := Profile.new()
    reload.load_from_disk()
    check(reload.language == "fr" and Lang.current == "fr", "chosen language is saved")
    for w in Weapons.ORDER:
        check(Lang.FR.has(Weapons.DEFS[w]["name"]) and Lang.FR.has(Weapons.DEFS[w]["desc"]), "french text for weapon %s" % w)
    game.toggle_language()
    check(Lang.current == "en", "...and back to english")

    print("shop affordability")
    game.new_game()
    var af: Loadout = game.loadout
    var af_enabled := func(id: String) -> bool:
        return Shop.rows(af, 2, false).filter(func(r: Dictionary) -> bool: return r["id"] == id)[0]["enabled"]
    var af_up := InputEventAction.new()
    af_up.action = "ui_up"
    af_up.pressed = true
    var af_down := InputEventAction.new()
    af_down.action = "ui_down"
    af_down.pressed = true
    af.coins = 0
    check(af_enabled.call("next_run") and not af_enabled.call("acorn") and not af_enabled.call("spread") and not af_enabled.call(Shop.LIFE_ROW), "broke: only 'start run' is selectable")
    game._enter_shop()
    check(game.shop_selection == game._shop_rows().size() - 1, "broke: the cursor starts on 'start run'")
    game._menu_input(af_down)
    check(game.shop_selection == game._shop_rows().size() - 1, "broke: UP/DOWN stay on 'start run'")
    af.coins = 20
    check(af_enabled.call("acorn") and af_enabled.call("spread") and af_enabled.call("boomerang") and not af_enabled.call("chestnut") and not af_enabled.call("pinecone"), "20 coins: acorn, triple acorn and boomerang are payable, the rest is not")
    game._enter_shop()
    check(game.shop_selection == 0, "the cursor starts on the first payable row")
    game._menu_input(af_down)
    game._menu_input(af_down)
    check(game._shop_rows()[game.shop_selection]["id"] == "boomerang", "DOWN walks over payable rows")
    game._menu_input(af_down)
    check(game._shop_rows()[game.shop_selection]["id"] == Shop.HEALTH_ROW, "DOWN skips what costs too much (chestnut, pinecone, ..., Matrix Fist, Extra Life)")
    game._menu_input(af_down)
    check(game._shop_rows()[game.shop_selection]["id"] == Shop.NEXT_RUN_ROW, "...down to 'start run'")
    game._menu_input(af_down)
    check(game.shop_selection == 0, "...and wraps to the first payable row")
    game._menu_input(af_up)
    check(game._shop_rows()[game.shop_selection]["id"] == Shop.NEXT_RUN_ROW, "UP wraps backwards, skipping unpayable rows")
    af.coins = 40
    game.shop_selection = game._shop_rows().map(func(r: Dictionary) -> String: return r["id"]).find("chestnut")
    game._menu_input(enter)
    check(af.stock_left("chestnut") == 10 and af.coins == 5 and game._shop_rows()[game.shop_selection]["enabled"], "after buying, the cursor leaves a row that became unaffordable")
    af.coins = 20
    game.shop_selection = 2  # boomerang
    game._menu_input(enter)
    check(af.coins == 0 and af_enabled.call("boomerang") and not af_enabled.call("acorn"), "owned weapons stay selectable at 0 coins; the refill does not")
    af.lives = Weapons.MAX_LIVES
    af.coins = 500
    check(not af_enabled.call(Shop.LIFE_ROW), "maximum lives: Extra Life is disabled however rich")

    print("shop UI")
    game.new_game()
    game.loadout.coins = 100
    game._enter_shop()
    game.frame(dt)
    check(game.hud.overlay.visible and game.hud.menu_root.get_child_count() > 15, "shop screen renders (%d nodes)" % game.hud.menu_root.get_child_count())
    var down := InputEventAction.new()
    down.action = "ui_down"
    down.pressed = true
    game._menu_input(down)
    check(game.shop_selection == 1, "Down moves the shop selection")
    check(game.hud.shop_dwarf.visible == game.hud.has_keeper, "the shopkeeper figure shows in the shop only if its local art exists (%s)" % game.hud.has_keeper)
    game.new_game()
    game._enter_shop()
    check(game.shop_message == "Welcome! Take a look at my wares.", "he greets you")
    game.loadout.coins = 100
    game.shop_selection = 1
    game._menu_input(enter)
    game.frame(dt)
    check(game.shop_mood == "happy" and game.hud.shop_mood_shown == "happy", "he is delighted when you buy something")
    game._menu_input(down)
    game.frame(dt)
    check(game.shop_mood == "idle" and game.shop_message == "" and game.hud.shop_mood_shown != "happy", "...and calms down when you browse again")
    game.new_game()
    game.frame(dt)
    check(not game.hud.shop_dwarf.visible, "...and stays in the shop")
    Lang.current = "fr"
    check(Lang.t("Welcome! Take a look at my wares.").begins_with("Bienvenue") and Lang.t("Ready for the next run?").begins_with("Prêt"), "the shop texts are translated")
    Lang.current = "en"
    game.new_game()

    _test_water(game)
    _test_underwater(game)
    _test_alien(game)
    _test_spaceman(game)
    _test_spaceman_platforms(game)
    _test_swimmer(game)
    _test_golem(game)
    _test_tank(game)
    _test_helmet(game)

    DirAccess.remove_absolute(ProjectSettings.globalize_path(Profile.save_path))
    print("")
    print("RESULT: %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
    quit(1 if failures > 0 else 0)
