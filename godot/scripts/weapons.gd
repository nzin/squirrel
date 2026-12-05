class_name Weapons
extends RefCounted
## Weapon catalogue + upgrade prices. Purely data: how a weapon behaves lives in
## Shot (flight) and Game.do_throw (what gets fired). Add a weapon by adding an
## entry here, a branch in Game.do_throw and a branch in Shot.setup/_draw.
##   price - coins in the shop       ammo - acorns spent per throw

const ORDER: Array[String] = ["acorn", "spread", "boomerang", "chestnut", "pinecone", "homing"]

const DEFS := {
    # always owned; the shop sells refills: ACORN_PACK acorns for "price" coins
    "acorn": {"name": "Acorn", "price": 5, "ammo": 1,
        "desc": "Straight shot. Cheap and reliable."},
    "spread": {"name": "Triple Acorn", "price": 15, "ammo": 3,
        "desc": "Three acorns in a fan."},
    "boomerang": {"name": "Boomerang", "price": 20, "ammo": 1,
        "desc": "Flies out and back: can hit twice."},
    # "stock": sold in packs of 10 chestnuts, each throw uses one chestnut instead of an acorn
    "chestnut": {"name": "Exploding Chestnut", "price": 35, "ammo": 1, "stock": 10,
        "desc": "Bounces, then explodes: 2 damage to every opponent close by."},
    "pinecone": {"name": "Pinecone Bomb", "price": 50, "ammo": 2,
        "desc": "Bounces until it reaches an opponent, then explodes: 5 damage around."},
    "homing": {"name": "Homing Acorn", "price": 80, "ammo": 2,
        "desc": "Steers toward the nearest enemy."},
    # not in ORDER (not sold, not selectable): what the Diver Armor throws during its run
    "harpoon": {"name": "Harpoon", "price": 0, "ammo": 1,
        "desc": "Straight shot from the diver's gun."},
}

const START_AMMO := 3
## One purchase of the plain Acorn row = this many acorns (price: DEFS["acorn"]["price"]).
const ACORN_PACK := 10
## Matrix Fist: a one-use consumable (each purchase = one charge), key F.
const FIST_PRICE := 45   # one purchase = FIST_PACK charges
const FIST_PACK := 3
const FIST_DAMAGE := 3   # per hit; every enemy / tree on the way is hit once per leg
## Diver Armor: a one-run purchase (ARMOR_HP health points, cannot jump, throws harpoons for the
## whole next run). Each hit costs 1 point; at 0 the armor breaks and the run goes on without it.
const ARMOR_PRICE := 60
const ARMOR_HP := 30
## Acorn Gust: bought once, kept for the whole game. Every throw of one of GUST_WEAPONS (the acorns)
## is fired GUST_VOLLEYS times in a row, GUST_GAP seconds apart; each volley costs its ammo.
const GUST_PRICE := 100
const GUST_VOLLEYS := 3
const GUST_GAP := 0.1
const GUST_WEAPONS: Array[String] = ["acorn", "spread", "homing"]
## Bee Protectors: BEE_COUNT small bees circle the squirrel for the rest of the game. When a bee and an
## opponent touch, the bee loses 1 life point and the opponent as many as the times the item was bought.
## Each purchase gives every bee BEE_HP more life points (a fallen one comes back with them).
const BEE_PRICE := 120
const BEE_COUNT := 3
const BEE_HP := 10
## Lives: you start a game with 3 and can hold at most 6.
const START_LIVES := 3
const MAX_LIVES := 6
const LIFE_PRICE := 90
## Health points of every life at the start of a game; each "More health" level adds one.
const START_HEALTH := 1
## Price of each "More health" level; its length is the maximum level.
const HEALTH_UPGRADE_PRICES: Array[int] = [20, 50, 90, 140, 200]
