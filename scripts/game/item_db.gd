extends RefCounted
## Catálogo de itens do jogo: equipamentos, materiais, poções, pedras e itens especiais.
## Dados puros (sem estado). Use por preload: const ItemDB = preload("res://scripts/game/item_db.gd").

const SLOTS := ["weapon", "armor", "accessory"]
const STAT_KEYS := ["atk", "def", "hp", "sp", "mp", "mag", "intel", "sor", "crit", "speed"]

## type: weapon | armor | accessory | material | potion | stone | special
const ITEMS := {
	# ---------------------------------------------------------------- armas
	"iron_sword": {"type": "weapon", "rarity": "common", "price": 90, "stats": {"atk": 4}, "names": {"pt": "Espada de Ferro", "en": "Iron Sword"}, "descs": {"pt": "Lâmina simples e confiável. +4 ATK.", "en": "Simple, reliable blade. +4 ATK."}},
	"forest_bow": {"type": "weapon", "rarity": "common", "price": 100, "stats": {"atk": 3, "crit": 3.0}, "names": {"pt": "Arco da Floresta", "en": "Forest Bow"}, "descs": {"pt": "Arco leve de madeira. +3 ATK, +3% crít.", "en": "Light wooden bow. +3 ATK, +3% crit."}},
	"steel_blade": {"type": "weapon", "rarity": "uncommon", "price": 220, "stats": {"atk": 7, "crit": 2.0}, "names": {"pt": "Lâmina de Aço", "en": "Steel Blade"}, "descs": {"pt": "Aço temperado. +7 ATK, +2% crít.", "en": "Tempered steel. +7 ATK, +2% crit."}},
	"arcane_staff": {"type": "weapon", "rarity": "uncommon", "price": 240, "stats": {"mag": 8, "mp": 15}, "names": {"pt": "Cajado Arcano", "en": "Arcane Staff"}, "descs": {"pt": "Canaliza magia antiga. +8 MAG, +15 MP.", "en": "Channels old magic. +8 MAG, +15 MP."}},
	"flame_blade": {"type": "weapon", "rarity": "rare", "price": 520, "stats": {"atk": 11, "crit": 4.0}, "names": {"pt": "Lâmina Flamejante", "en": "Flame Blade"}, "descs": {"pt": "Arde com fogo eterno. +11 ATK, +4% crít.", "en": "Burns with eternal fire. +11 ATK, +4% crit."}},
	"frost_spear": {"type": "weapon", "rarity": "rare", "price": 500, "stats": {"atk": 10, "speed": 8.0}, "names": {"pt": "Lança de Gelo", "en": "Frost Spear"}, "descs": {"pt": "Ponta congelada. +10 ATK, +8 velocidade.", "en": "Frozen tip. +10 ATK, +8 speed."}},
	"shadow_dagger": {"type": "weapon", "rarity": "rare", "price": 560, "stats": {"atk": 9, "crit": 8.0, "speed": 10.0}, "names": {"pt": "Adaga Sombria", "en": "Shadow Dagger"}, "descs": {"pt": "Corta em silêncio. +9 ATK, +8% crít., +10 velocidade.", "en": "Cuts in silence. +9 ATK, +8% crit, +10 speed."}},
	"unique_weapon1": {"type": "special", "rarity": "unique", "price": 0, "stats": {"atk": 18, "crit": 8.0, "mag": 6}, "names": {"pt": "Lâmina da Coroa", "en": "Crown Blade"}, "descs": {"pt": "Relíquia de um chefe secreto. +18 ATK, +8% crít., +6 MAG.", "en": "Relic of a secret boss. +18 ATK, +8% crit, +6 MAG."}},
	# ---------------------------------------------------------------- armaduras
	"leather_armor": {"type": "armor", "rarity": "common", "price": 80, "stats": {"def": 3, "hp": 15}, "names": {"pt": "Armadura de Couro", "en": "Leather Armor"}, "descs": {"pt": "Leve e resistente. +3 DEF, +15 vida.", "en": "Light and tough. +3 DEF, +15 health."}},
	"iron_armor": {"type": "armor", "rarity": "uncommon", "price": 200, "stats": {"def": 6, "hp": 30}, "names": {"pt": "Armadura de Ferro", "en": "Iron Armor"}, "descs": {"pt": "Proteção sólida. +6 DEF, +30 vida.", "en": "Solid protection. +6 DEF, +30 health."}},
	"mage_robe": {"type": "armor", "rarity": "uncommon", "price": 210, "stats": {"def": 3, "mp": 25, "mag": 4}, "names": {"pt": "Manto Arcano", "en": "Arcane Robe"}, "descs": {"pt": "Tecido encantado. +3 DEF, +25 MP, +4 MAG.", "en": "Enchanted cloth. +3 DEF, +25 MP, +4 MAG."}},
	"guardian_plate": {"type": "armor", "rarity": "rare", "price": 480, "stats": {"def": 10, "hp": 60}, "names": {"pt": "Placa do Guardião", "en": "Guardian Plate"}, "descs": {"pt": "Armadura dos antigos guardiões. +10 DEF, +60 vida.", "en": "Armor of the old guardians. +10 DEF, +60 health."}},
	"unique_armor1": {"type": "special", "rarity": "unique", "price": 0, "stats": {"def": 14, "hp": 120}, "names": {"pt": "Coração de Eldergard", "en": "Heart of Eldergard"}, "descs": {"pt": "Relíquia de um chefe secreto. +14 DEF, +120 vida.", "en": "Relic of a secret boss. +14 DEF, +120 health."}},
	# ---------------------------------------------------------------- acessórios
	"copper_ring": {"type": "accessory", "rarity": "common", "price": 60, "stats": {"atk": 1, "def": 1}, "names": {"pt": "Anel de Cobre", "en": "Copper Ring"}, "descs": {"pt": "Simples, mas útil. +1 ATK, +1 DEF.", "en": "Simple but useful. +1 ATK, +1 DEF."}},
	"herb_charm": {"type": "accessory", "rarity": "common", "price": 70, "stats": {"hp": 20}, "names": {"pt": "Amuleto de Ervas", "en": "Herb Charm"}, "descs": {"pt": "Cheira a campo. +20 vida.", "en": "Smells like fields. +20 health."}},
	"swift_boots": {"type": "accessory", "rarity": "uncommon", "price": 160, "stats": {"speed": 14.0}, "names": {"pt": "Botas Velozes", "en": "Swift Boots"}, "descs": {"pt": "Passos leves. +14 velocidade.", "en": "Light steps. +14 speed."}},
	"crit_lens": {"type": "accessory", "rarity": "uncommon", "price": 180, "stats": {"crit": 5.0}, "names": {"pt": "Lente Crítica", "en": "Crit Lens"}, "descs": {"pt": "Mostra o ponto fraco. +5% crít.", "en": "Shows the weak spot. +5% crit."}},
	"amulet_sage": {"type": "accessory", "rarity": "rare", "price": 380, "stats": {"mag": 6, "intel": 4, "mp": 20}, "names": {"pt": "Amuleto do Sábio", "en": "Sage Amulet"}, "descs": {"pt": "Sabedoria antiga. +6 MAG, +4 INT, +20 MP.", "en": "Ancient wisdom. +6 MAG, +4 INT, +20 MP."}},
	"secret_talent1": {"type": "special", "rarity": "unique", "price": 0, "stats": {"atk": 5, "mag": 5, "hp": 50, "crit": 3.0}, "names": {"pt": "Talento Secreto", "en": "Secret Talent"}, "descs": {"pt": "Relíquia de um chefe secreto. +5 ATK, +5 MAG, +50 vida, +3% crít.", "en": "Relic of a secret boss. +5 ATK, +5 MAG, +50 health, +3% crit."}},
	# ---------------------------------------------------------------- materiais
	"wood": {"type": "material", "rarity": "common", "price": 8, "names": {"pt": "Madeira", "en": "Wood"}, "descs": {"pt": "Madeira de árvores da floresta.", "en": "Wood from forest trees."}},
	"stone": {"type": "material", "rarity": "common", "price": 10, "names": {"pt": "Pedra", "en": "Stone"}, "descs": {"pt": "Pedra bruta das montanhas.", "en": "Raw stone from the mountains."}},
	"iron_ore": {"type": "material", "rarity": "common", "price": 18, "names": {"pt": "Minério de Ferro", "en": "Iron Ore"}, "descs": {"pt": "Minério das montanhas e cavernas.", "en": "Ore from mountains and caves."}},
	"copper_ore": {"type": "material", "rarity": "common", "price": 14, "names": {"pt": "Minério de Cobre", "en": "Copper Ore"}, "descs": {"pt": "Minério do deserto.", "en": "Ore from the desert."}},
	"herb1": {"type": "material", "rarity": "common", "price": 10, "names": {"pt": "Erva Curativa", "en": "Healing Herb"}, "descs": {"pt": "Erva comum de campos e florestas.", "en": "Common herb from fields and forests."}},
	"herb2": {"type": "material", "rarity": "common", "price": 12, "names": {"pt": "Erva do Pântano", "en": "Swamp Herb"}, "descs": {"pt": "Erva úmida do pântano.", "en": "Damp herb from the swamp."}},
	"herb3": {"type": "material", "rarity": "common", "price": 12, "names": {"pt": "Erva do Deserto", "en": "Desert Herb"}, "descs": {"pt": "Erva resistente ao calor.", "en": "Heat-resistant herb."}},
	"herb4": {"type": "material", "rarity": "common", "price": 14, "names": {"pt": "Erva Gelada", "en": "Frost Herb"}, "descs": {"pt": "Erva das terras geladas.", "en": "Herb from the frozen lands."}},
	"herb5": {"type": "material", "rarity": "common", "price": 16, "names": {"pt": "Flor Venenosa", "en": "Poison Flower"}, "descs": {"pt": "Flor rara e perigosa.", "en": "Rare and dangerous flower."}},
	"sand": {"type": "material", "rarity": "common", "price": 6, "names": {"pt": "Areia", "en": "Sand"}, "descs": {"pt": "Areia fina do deserto.", "en": "Fine desert sand."}},
	"mud": {"type": "material", "rarity": "common", "price": 8, "names": {"pt": "Lama", "en": "Mud"}, "descs": {"pt": "Lama espessa do pântano.", "en": "Thick swamp mud."}},
	"ice_shard": {"type": "material", "rarity": "common", "price": 16, "names": {"pt": "Fragmento de Gelo", "en": "Ice Shard"}, "descs": {"pt": "Gelo eterno das terras geladas.", "en": "Eternal ice from the frozen lands."}},
	"monster_fang": {"type": "material", "rarity": "common", "price": 15, "names": {"pt": "Presa de Monstro", "en": "Monster Fang"}, "descs": {"pt": "Presa arrancada de um inimigo.", "en": "Fang taken from an enemy."}},
	# ---------------------------------------------------------------- poções
	"elixir": {"type": "potion", "rarity": "uncommon", "price": 60, "names": {"pt": "Elixir de Vida", "en": "Life Elixir"}, "descs": {"pt": "Restaura toda a vida ao usar.", "en": "Restores all health when used."}},
	# ---------------------------------------------------------------- pedras de evolução
	"fire_stone": {"type": "stone", "rarity": "uncommon", "price": 90, "names": {"pt": "Pedra do Fogo", "en": "Fire Stone"}, "descs": {"pt": "Pedra de evolução flamejante.", "en": "Flaming evolution stone."}},
	"water_stone": {"type": "stone", "rarity": "uncommon", "price": 90, "names": {"pt": "Pedra da Água", "en": "Water Stone"}, "descs": {"pt": "Pedra de evolução gelada.", "en": "Frozen evolution stone."}},
	"wind_stone": {"type": "stone", "rarity": "uncommon", "price": 90, "names": {"pt": "Pedra do Vento", "en": "Wind Stone"}, "descs": {"pt": "Pedra de evolução leve.", "en": "Light evolution stone."}},
	"earth_stone": {"type": "stone", "rarity": "uncommon", "price": 90, "names": {"pt": "Pedra da Terra", "en": "Earth Stone"}, "descs": {"pt": "Pedra de evolução sólida.", "en": "Solid evolution stone."}},
	"light_stone": {"type": "stone", "rarity": "rare", "price": 140, "names": {"pt": "Pedra da Luz", "en": "Light Stone"}, "descs": {"pt": "Pedra de evolução radiante.", "en": "Radiant evolution stone."}},
	"dark_stone": {"type": "stone", "rarity": "rare", "price": 140, "names": {"pt": "Pedra das Sombras", "en": "Dark Stone"}, "descs": {"pt": "Pedra de evolução sombria.", "en": "Dark evolution stone."}},
	"evolve_stone": {"type": "special", "rarity": "rare", "price": 400, "names": {"pt": "Pedra do Despertar", "en": "Awakening Stone"}, "descs": {"pt": "Item raro de evolução e despertar.", "en": "Rare item for evolution and awakening."}},
}

## Receitas de forja: id do item criado -> materiais + ouro.
const RECIPES := {
	"forest_bow": {"gold": 40, "need": {"wood": 3}},
	"iron_sword": {"gold": 30, "need": {"iron_ore": 2, "wood": 1}},
	"steel_blade": {"gold": 80, "need": {"iron_ore": 3, "copper_ore": 1}},
	"arcane_staff": {"gold": 120, "need": {"wood": 2, "light_stone": 1}},
	"flame_blade": {"gold": 120, "need": {"iron_ore": 3, "fire_stone": 1}},
	"frost_spear": {"gold": 120, "need": {"iron_ore": 2, "water_stone": 1}},
	"shadow_dagger": {"gold": 120, "need": {"monster_fang": 3, "dark_stone": 1}},
	"leather_armor": {"gold": 30, "need": {"monster_fang": 2, "wood": 1}},
	"iron_armor": {"gold": 70, "need": {"iron_ore": 3, "stone": 1}},
	"mage_robe": {"gold": 50, "need": {"herb1": 2, "herb2": 2}},
	"guardian_plate": {"gold": 150, "need": {"iron_ore": 4, "earth_stone": 1}},
	"copper_ring": {"gold": 20, "need": {"copper_ore": 2}},
	"herb_charm": {"gold": 30, "need": {"herb1": 2, "herb2": 1}},
	"swift_boots": {"gold": 60, "need": {"monster_fang": 2, "herb3": 1}},
	"crit_lens": {"gold": 80, "need": {"copper_ore": 2, "herb4": 1}},
	"amulet_sage": {"gold": 100, "need": {"herb4": 2, "ice_shard": 1}},
	"elixir": {"gold": 20, "need": {"herb1": 2}, "count": 2},
	"fire_stone": {"gold": 40, "need": {"monster_fang": 2}},
	"water_stone": {"gold": 40, "need": {"ice_shard": 2}},
	"wind_stone": {"gold": 40, "need": {"herb3": 1, "wood": 2}},
	"earth_stone": {"gold": 40, "need": {"stone": 2}},
	"light_stone": {"gold": 60, "need": {"herb4": 2}},
	"dark_stone": {"gold": 60, "need": {"mud": 2, "herb5": 1}},
	"evolve_stone": {"gold": 200, "need": {"monster_fang": 3, "iron_ore": 2, "herb5": 1}},
}

const RECIPE_ORDER := ["elixir", "forest_bow", "iron_sword", "leather_armor", "copper_ring", "herb_charm", "iron_armor", "mage_robe", "steel_blade", "swift_boots", "crit_lens", "fire_stone", "water_stone", "wind_stone", "earth_stone", "light_stone", "dark_stone", "arcane_staff", "flame_blade", "frost_spear", "shadow_dagger", "guardian_plate", "amulet_sage", "evolve_stone"]

const RARITY_COLORS := {
	"common": Color(0.86, 0.84, 0.78),
	"uncommon": Color(0.55, 0.9, 0.55),
	"rare": Color(0.55, 0.72, 1.0),
	"unique": Color(1.0, 0.8, 0.35),
}

const TYPE_KEYS := {
	"weapon": "item_type_weapon",
	"armor": "item_type_armor",
	"accessory": "item_type_accessory",
	"material": "item_type_material",
	"potion": "item_type_potion",
	"stone": "item_type_stone",
	"special": "item_type_special",
}


static func has_item(id: String) -> bool:
	return ITEMS.has(id)


static func get_item(id: String) -> Dictionary:
	return ITEMS.get(id, {})


static func display_name(id: String, lang: String = "pt") -> String:
	var it := get_item(id)
	if it.is_empty():
		return id
	var names: Dictionary = it.get("names", {})
	return str(names.get(lang, names.get("pt", id)))


static func describe(id: String, lang: String = "pt") -> String:
	var it := get_item(id)
	if it.is_empty():
		return ""
	var descs: Dictionary = it.get("descs", {})
	return str(descs.get(lang, descs.get("pt", "")))


static func is_equipment(id: String) -> bool:
	var t := str(get_item(id).get("type", ""))
	return t == "weapon" or t == "armor" or t == "accessory"


## Slot de equipamento para o item ("" se não for equipável, "special" usa o tipo do item).
static func equip_slot(id: String) -> String:
	var it := get_item(id)
	var t := str(it.get("type", ""))
	if t == "weapon" or t == "armor" or t == "accessory":
		return t
	if t == "special":
		match id:
			"unique_weapon1":
				return "weapon"
			"unique_armor1":
				return "armor"
			"secret_talent1":
				return "accessory"
	return ""


static func equip_bonus(id: String) -> Dictionary:
	return get_item(id).get("stats", {})


static func rarity(id: String) -> String:
	return str(get_item(id).get("rarity", "common"))


static func rarity_color(id: String) -> Color:
	return RARITY_COLORS.get(rarity(id), RARITY_COLORS["common"])


static func price(id: String) -> int:
	return int(get_item(id).get("price", 0))


static func icon_path(id: String) -> String:
	var t := str(get_item(id).get("type", ""))
	match t:
		"weapon":
			return "res://assets/icons/items/sword.png"
		"armor":
			return "res://assets/icons/items/shield.png"
		"potion":
			return "res://assets/icons/items/potion.png"
		"material", "stone", "accessory", "special":
			return "res://assets/icons/items/crystal.png"
	return "res://assets/icons/items/crystal.png"


static func recipe(id: String) -> Dictionary:
	return RECIPES.get(id, {})


static func recipe_yield(id: String) -> int:
	return int(recipe(id).get("count", 1))


## Materiais de drop por bioma/região.
const REGION_MATERIALS := {
	0: "monster_fang", 1: "wood", 2: "herb1", 3: "iron_ore", 4: "copper_ore", 5: "ice_shard", 6: "herb5",
}

const MATERIALS := ["wood", "stone", "iron_ore", "copper_ore", "herb1", "herb2", "herb3", "herb4", "herb5", "sand", "mud", "ice_shard", "monster_fang"]
