class_name Cfg
extends RefCounted
## Global tuning constants (ported 1:1 from the pygame version).
## Coordinates are screen pixels, origin top-left, y grows downward.

const SCREEN_W := 800
const SCREEN_H := 600
const SOIL_HEIGHT := 100
const SOIL_Y := SCREEN_H - SOIL_HEIGHT  # 500: top of the ground strip

const GRAVITY := 0.8
const MOON_GRAVITY := 0.5   # the share of it felt on the moon: jumps go twice as high and last twice as long
const JUMP_STRENGTH := -15.0
const SCROLL_SPEED := 3.0  # world scroll in px per physics tick (60/s)
const MAX_JUMP_HEIGHT := 15.0 * 15.0 / (2.0 * 0.8)  # ~140 px

const SPAWN_X := SCREEN_W + 50  # everything spawns just off the right edge

const CLOUD_ROWS := [150.0, 250.0]
const WATER_CLOUD_ROW := 200.0  # the water runs' single row: still within a jump from a level 2 platform
const CLOUD_SPACING := 70.0

const ASSET_DIR := "res://assets/"

## Slow-motion factor (1 = normal). Game sets it every tick; every moving
## thing multiplies its per-tick movement by it so slow-mo stays smooth.
static var time_scale := 1.0

## The share of its usual gravity that every jump feels (1 = on earth). Game sets it for each run.
static var gravity_scale := 1.0


static func tex(file: String) -> Texture2D:
    # load() caches resources, so repeated spawns never hit the disk again.
    # A full "res://..." path is used as is (the optional git-ignored private/ art).
    return load(file if file.begins_with("res://") else ASSET_DIR + file)
