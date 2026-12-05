class_name Loadout
extends RefCounted
## Everything you own during ONE game (a series of runs): coins, weapons and
## upgrades. A new game starts empty again - nothing here is saved to disk.

var coins := 0
var owned: Array[String] = ["acorn"]
var equipped := "acorn"
var base_health := Weapons.START_HEALTH  # health points of a life before any upgrade (see Game.first_health)
var health_level := 0  # "More health" levels bought in the shop: each life starts with that many extra health points
var stock := {}      # consumable weapons (id -> throws left), bought in packs
var carried_acorns := Weapons.START_AMMO  # acorns left at the end of a run: they carry over to the next one
var fists := 0       # Matrix Fist charges in the bag (each use consumes one)
var lives := Weapons.START_LIVES
var armor_ready := false  # Diver Armor bought: it is worn (and spent) by the next run
var gust := false    # Acorn Gust bought: acorn throws come several times in a row
var bee_level := 0   # times the Bee Protectors were bought: the damage one touch of a bee does
var bee_hp: Array[int] = [0, 0, 0]  # life points left of each protector bee; wounds last from run to run


func add_coins(n: int) -> void:
    coins += n


func owns(id: String) -> bool:
    if Weapons.DEFS[id].has("stock"):
        return int(stock.get(id, 0)) > 0
    return owned.has(id)


func equip(id: String) -> void:
    if owns(id):
        equipped = id


## Buy and equip a weapon. False when too expensive or (for a permanent weapon)
## already owned. A weapon with a "stock" is sold in packs: buying again adds more.
func buy_weapon(id: String) -> bool:
    var def: Dictionary = Weapons.DEFS[id]
    var price: int = def["price"]
    if coins < price:
        return false
    if def.has("stock"):
        coins -= price
        stock[id] = int(stock.get(id, 0)) + int(def["stock"])
        return true
    if owns(id):
        return false
    coins -= price
    owned.append(id)
    equipped = id
    return true


## Buy a refill of Weapons.ACORN_PACK acorns for the next run (and equip the plain acorn,
## like selecting that row always did). False when too expensive.
func buy_acorns() -> bool:
    var price: int = Weapons.DEFS["acorn"]["price"]
    if coins < price:
        return false
    coins -= price
    carried_acorns = acorns_for_next_run() + Weapons.ACORN_PACK
    equipped = "acorn"
    return true


## Throws left of a consumable weapon (-1 for a permanent one).
func stock_left(id: String) -> int:
    return int(stock.get(id, 0)) if Weapons.DEFS[id].has("stock") else -1


## Health points every life starts with (base_health, +1 per "More health" level).
func max_health() -> int:
    return base_health + health_level


## Price of the next "More health" level, or -1 when maxed out.
func health_upgrade_price() -> int:
    if health_level >= Weapons.HEALTH_UPGRADE_PRICES.size():
        return -1
    return Weapons.HEALTH_UPGRADE_PRICES[health_level]


func buy_health() -> bool:
    var price := health_upgrade_price()
    if price < 0 or coins < price:
        return false
    coins -= price
    health_level += 1
    return true


## +1 life up to MAX_LIVES. False when already full.
func add_life() -> bool:
    if lives >= Weapons.MAX_LIVES:
        return false
    lives += 1
    return true


func buy_life() -> bool:
    if lives >= Weapons.MAX_LIVES or coins < Weapons.LIFE_PRICE:
        return false
    coins -= Weapons.LIFE_PRICE
    lives += 1
    return true


func buy_fist() -> bool:
    if coins < Weapons.FIST_PRICE:
        return false
    coins -= Weapons.FIST_PRICE
    fists += Weapons.FIST_PACK
    return true


## Buy the Acorn Gust. False when too expensive or already owned.
func buy_gust() -> bool:
    if gust or coins < Weapons.GUST_PRICE:
        return false
    coins -= Weapons.GUST_PRICE
    gust = true
    return true


## Whether throwing the weapon `id` comes as a gust (a consumable throws plain acorns on that key).
func gusts(id: String) -> bool:
    return gust and (Weapons.GUST_WEAPONS.has(id) or Weapons.DEFS[id].has("stock"))


## Buy the Bee Protectors, or reinforce them: more life for every bee and 1 more damage.
func buy_bees() -> bool:
    if coins < Weapons.BEE_PRICE:
        return false
    coins -= Weapons.BEE_PRICE
    bee_level += 1
    for i in bee_hp.size():
        bee_hp[i] += Weapons.BEE_HP
    return true


func bees_alive() -> int:
    return bee_hp.filter(func(n: int) -> bool: return n > 0).size()


## "10/7/0": the life points of the bees.
func bee_life_text() -> String:
    return "/".join(bee_hp.map(func(n: int) -> String: return str(n)))


## Buy the Diver Armor for the next run. False when too expensive or already waiting.
func buy_armor() -> bool:
    if armor_ready or coins < Weapons.ARMOR_PRICE:
        return false
    coins -= Weapons.ARMOR_PRICE
    armor_ready = true
    return true


## Acorns to begin a run with: what you kept from the last one, but never fewer than
## the start amount (3) so a run never starts empty-handed.
func acorns_for_next_run() -> int:
    return maxi(carried_acorns, start_ammo())


func start_ammo() -> int:
    return Weapons.START_AMMO
