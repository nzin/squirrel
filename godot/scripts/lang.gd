class_name Lang
extends RefCounted
## Tiny gettext-style translation: the English text is the key, `Lang.t("Text")`
## returns the French version when French is selected (and falls back to the
## English text for anything missing). Format arguments: `Lang.t("Run %d", [3])`.

const LANGUAGES: Array[String] = ["en", "fr"]
const NATIVE_NAMES := {"en": "English", "fr": "Français"}

static var current := "en"

const FR := {
    # HUD
    "Points: %d": "Points : %d",
    "Acorns: %d": "Glands : %d",
    "%s (%d ammo)  [Q]": "%s (%d munitions)  [Q]",
    "RUN %d": "MANCHE %d",
    "PAUSED": "PAUSE",
    "RUN %d COMPLETE": "MANCHE %d TERMINÉE",
    "RUN %db COMPLETE": "MANCHE %db TERMINÉE",
    "BOSS DEFEATED!": "BOSS VAINCU !",
    "WARNING: BOSS!": "ATTENTION : BOSS !",
    "+%d coins": "+%d pièces",
    "BOSS": "BOSS",
    # menus
    "GAME OVER": "PARTIE TERMINÉE",
    "Final Score: %d   (Best: %d)": "Score final : %d   (Record : %d)",
    "Reached run %d": "Manche %d atteinte",
    "Restart": "Recommencer",
    "Continue": "Continuer",
    "Show Controls": "Voir les commandes",
    "Quit": "Quitter",
    "Language: %s": "Langue : %s",
    "Music: %d%%": "Musique : %d %%",
    "Effects: %d%%": "Effets : %d %%",
    "Use UP/DOWN to navigate, ENTER/SPACE to select": "HAUT/BAS pour naviguer, ENTRÉE/ESPACE pour choisir",
    "LEFT/RIGHT changes the language and volume": "GAUCHE/DROITE change la langue et le volume",
    # controls
    "Controls": "Commandes",
    "SPACE - Jump": "ESPACE - Sauter",
    "SHIFT - Throw weapon": "MAJ - Lancer l'arme",
    "Q - Switch weapon": "Q - Changer d'arme",
    "F - Matrix Fist (slow-motion punch)": "F - Poing Matrix (coup au ralenti)",
    "D - Throw an exploding chestnut": "D - Lancer une châtaigne explosive",
    "ESC - Pause menu": "ÉCHAP - Menu pause",
    "Survive 60 s per run. A boss waits every 3rd run!": "Survivez 60 s par manche. Un boss attend toutes les 3 manches !",
    "Boxes give acorns (ammo) and coins.": "Les caisses donnent des glands (munitions) et des pièces.",
    "Defeated enemies drop coins.": "Les ennemis vaincus laissent des pièces.",
    "Spend coins in the Shop between runs.": "Dépensez vos pièces à la boutique entre les manches.",
    "You can stand on trees and enemies!": "Vous pouvez vous tenir sur les arbres et les ennemis !",
    "Press ESC, ENTER, or SPACE to return": "ÉCHAP, ENTRÉE ou ESPACE pour revenir",
    # shop
    "SHOP": "BOUTIQUE",
    "Welcome! Take a look at my wares.": "Bienvenue ! Jetez un œil à mes marchandises.",
    "Ready for the next run?": "Prêt pour la manche suivante ?",
    "EQUIPPED": "ÉQUIPÉ",
    "OWNED": "POSSÉDÉ",
    "MAX": "MAX",
    "%d coins": "%d pièces",
    "Next run": "Manche suivante",
    "Next run (BOSS)": "Manche suivante (BOSS)",
    "UP/DOWN select - ENTER buy / equip": "HAUT/BAS choisir - ENTRÉE acheter / équiper",
    "Bought %s!": "%s acheté !",
    "Not enough coins.": "Pas assez de pièces.",
    "%s equipped.": "%s équipé.",
    "Health up!": "Santé en hausse !",
    "Health is already at maximum.": "La santé est déjà au maximum.",
    "Extra Life": "Vie supplémentaire",
    "Lives: %d/%d. Also won from bosses and 1UP hearts.": "Vies : %d/%d. Aussi gagnées contre les boss et avec les cœurs 1UP.",
    "You already have the maximum lives.": "Vous avez déjà le maximum de vies.",
    "Extra life!": "Vie supplémentaire !",
    "+1 life": "+1 vie",
    "Matrix Fist": "Poing Matrix",
    "Bee Protectors": "Abeilles protectrices",
    "3 bees circle you, %d life points each. A touch costs the bee 1 point and the opponent 1. Buy again: +%d life, +1 damage.": "3 abeilles tournent autour de toi (%d PV chacune). Un contact : -1 PV à l'abeille, -1 à l'ennemi. Rachat : +%d PV, +1 dégât.",
    "Your bees do %d damage. Buy again: +%d life points for each and %d damage.": "Tes abeilles font %d dégât(s). Rachat : +%d PV chacune et %d dégâts.",
    "Acorn Gust": "Rafale de glands",
    "%s + Gust": "%s + rafale",
    "Whole game: every acorn shot (plain, triple, homing) fires 3 times in a row. Each volley costs its acorns.": "Pour toute la partie : chaque tir de gland (simple, triple, chercheur) part 3 fois de suite. Chaque salve coûte ses glands.",
    "You already have the Acorn Gust.": "Tu as déjà la rafale de glands.",
    "Pack of 3 uses (key F): slow-motion dash across the screen, punching everything for 3 damage.": "Lot de 3 usages (touche F) : ruée au ralenti à travers l'écran, tout est frappé pour 3 dégâts.",
    "owned": "possédés",
    "in bag": "en réserve",
    "Buy %d acorns for your next run.": "Achète %d glands pour ta prochaine partie.",
    "More health": "Plus de santé",
    "Each life starts with %d health points (level %d/%d). A hit costs 1 point.": "Chaque vie commence avec %d points de santé (niveau %d/%d). Un coup coûte 1 point.",
    "Costs 1 acorn per throw.": "Coûte 1 gland par lancer.",
    "Costs %d acorns per throw.": "Coûte %d glands par lancer.",
    # weapons
    "Acorn": "Gland",
    "Triple Acorn": "Triple gland",
    "Boomerang": "Boomerang",
    "Exploding Chestnut": "Châtaigne explosive",
    "Pinecone Bomb": "Bombe de pomme de pin",
    "Diver Armor": "Armure de scaphandrier",
    "Harpoon": "Harpon",
    "READY": "PRÊT",
    "%s (%d ammo)": "%s (%d munitions)",
    "Homing Acorn": "Gland à tête chercheuse",
    "Straight shot. Cheap and reliable.": "Tir droit. Économique et fiable.",
    "Three acorns in a fan.": "Trois glands en éventail.",
    "Flies out and back: can hit twice.": "Va et revient : peut toucher deux fois.",
    "Bounces, then explodes: 2 damage to every opponent close by.": "Rebondit puis explose : 2 dégâts à tous les ennemis proches.",
    "Sold in packs of %d; press D to throw one (no acorn needed).": "Vendue par lot de %d ; touche D pour en lancer une (sans gland).",
    "(%d left)": "(%d restantes)",
    "Bounces until it reaches an opponent, then explodes: 5 damage around.": "Rebondit jusqu'à atteindre un ennemi, puis explose : 5 dégâts autour.",
    "Straight shot from the diver's gun.": "Tir droit du fusil du scaphandrier.",
    "Next run only: 30 health points (1 per hit), but you cannot jump. You throw harpoons (1 acorn each).": "Prochaine partie seulement : 30 points de vie (1 par coup), mais impossible de sauter. Tu lances des harpons (1 gland chacun).",
    "ARMOR BROKEN!": "ARMURE BRISÉE !",
    "DIVE!": "PLONGÉE !",
    "The Diver Armor is already waiting for your next run.": "L'armure t'attend déjà pour la prochaine partie.",
    "Diver Armor ready for your next run!": "Armure de scaphandrier prête pour la prochaine partie !",
    "Steers toward the nearest enemy.": "Se dirige vers l'ennemi le plus proche.",
}


## Translate `text` (and format it with `args` when given).
static func t(text: String, args: Array = []) -> String:
    var out: String = FR.get(text, text) if current == "fr" else text
    return out % args if not args.is_empty() else out


static func native_name(code := current) -> String:
    return NATIVE_NAMES[code]


## "fr" when the OS language is French, else "en" (used until the player picks one).
static func detect() -> String:
    return "fr" if OS.get_locale_language() == "fr" else "en"


static func next_language(code := current) -> String:
    return LANGUAGES[(LANGUAGES.find(code) + 1) % LANGUAGES.size()]
