class_name VfxLibrary
extends RefCounted
## Biblioteca de VFX: um perfil visual único para cada uma das 400 habilidades
## (50 personagens x 8 habilidades). Tudo é determinístico (seed = personagem + slot),
## então o mesmo botão/slot sempre produz o mesmo efeito.
## Campos do perfil: id, seed, element, shape, style, variant, color, color2,
## radius, duration, impact_time, particles, count, size, spin, sound, pitch.

const ELEMENTS := ["steel", "fire", "ice", "lightning", "earth", "wind", "water", "dark", "light", "nature", "arcane", "void"]

const ELEM_COLORS := {
	"steel": [Color(0.88, 0.92, 0.98), Color(0.58, 0.65, 0.76)],
	"fire": [Color(1.0, 0.52, 0.16), Color(1.0, 0.86, 0.35)],
	"ice": [Color(0.55, 0.86, 1.0), Color(0.88, 0.97, 1.0)],
	"lightning": [Color(1.0, 0.93, 0.4), Color(0.68, 0.82, 1.0)],
	"earth": [Color(0.74, 0.56, 0.34), Color(0.94, 0.82, 0.52)],
	"wind": [Color(0.72, 0.95, 0.85), Color(0.96, 1.0, 0.98)],
	"water": [Color(0.25, 0.6, 0.98), Color(0.66, 0.9, 1.0)],
	"dark": [Color(0.48, 0.2, 0.66), Color(0.88, 0.32, 0.92)],
	"light": [Color(1.0, 0.92, 0.55), Color(1.0, 1.0, 0.9)],
	"nature": [Color(0.36, 0.78, 0.32), Color(0.82, 0.95, 0.42)],
	"arcane": [Color(0.62, 0.42, 0.98), Color(0.95, 0.56, 1.0)],
	"void": [Color(0.34, 0.13, 0.52), Color(0.96, 0.26, 0.56)],
}

## Elemento de cada uma das 50 classes.
const CLASS_ELEMENT := {
	"Acrobata": "wind", "Alquimista": "nature", "Arqueiro": "steel", "Arquimago": "arcane",
	"Assassino": "dark", "Atirador": "fire", "Bardo": "arcane", "Berserker": "fire",
	"Bárbaro": "steel", "Cavaleiro": "steel", "Cavaleiro Arcano": "arcane", "Caçador": "nature",
	"Caçador de Dragões": "fire", "Ceifador": "dark", "Clérigo": "light", "Conjurador": "arcane",
	"Criomante": "ice", "Cronomante": "arcane", "Demonologista": "void", "Domador": "nature",
	"Druida": "nature", "Duelista": "steel", "Eletromante": "lightning", "Engenheiro Arcano": "lightning",
	"Espadachim": "steel", "Espadachim Mágico": "arcane", "Espiritualista": "light", "Geomante": "earth",
	"Gladiador": "steel", "Guardião": "earth", "Guerreiro": "steel", "Hidromante": "water",
	"Ilusionista": "arcane", "Invocador": "arcane", "Ladrão": "steel", "Lanceiro": "steel",
	"Mago": "arcane", "Manipulador de Sombras": "void", "Marionetista": "dark", "Monge": "wind",
	"Necromante": "dark", "Ninja": "void", "Oráculo": "light", "Paladino": "light",
	"Piromante": "fire", "Sacerdote": "light", "Soberano": "light", "Transcendente": "light",
	"Vampiro": "dark", "Xamã": "nature",
}

## Formas disponíveis por elemento (a seed escolhe uma delas).
const ELEM_SHAPES := {
	"steel": ["slash", "thrust", "whirl", "wave"],
	"fire": ["burst", "pillar", "projectile", "meteor"],
	"ice": ["shards", "burst", "ring", "projectile"],
	"lightning": ["bolts", "burst", "ring"],
	"earth": ["pillar", "burst", "shards", "ring"],
	"wind": ["whirl", "slash", "ring", "projectile"],
	"water": ["wave", "ring", "projectile", "burst"],
	"dark": ["drain", "burst", "ring", "projectile"],
	"light": ["pillar", "rays", "ring", "burst"],
	"nature": ["vines", "ring", "burst", "projectile"],
	"arcane": ["runes", "burst", "projectile", "ring", "beam"],
	"void": ["domain", "burst", "drain", "ring"],
}

## Raio visual (px) por tipo de habilidade; coincide com a área real do efeito
## em world.execute_skill (AoE) ou é o tamanho do efeito no alvo (Dano etc.).
const TYPE_RADIUS := {
	"Dano": 96.0, "Ultimate": 360.0, "Defesa": 92.0, "Cura": 86.0, "Mobilidade": 72.0,
	"Buff / Passiva": 104.0, "Passiva": 104.0, "Controle": 280.0, "Invocação": 240.0, "Invocacao": 240.0,
}
const TYPE_DURATION := {
	"Dano": 0.62, "Ultimate": 1.05, "Defesa": 0.85, "Cura": 0.8, "Mobilidade": 0.5,
	"Buff / Passiva": 0.9, "Passiva": 0.9, "Controle": 0.95, "Invocação": 0.95, "Invocacao": 0.95,
}
## Estilos com forma própria (substituem a forma do elemento).
const TYPE_STYLE := {
	"Defesa": "shield", "Cura": "heal", "Mobilidade": "dash", "Buff / Passiva": "aura",
	"Passiva": "aura", "Invocação": "summon", "Invocacao": "summon",
}
## Alcance máximo de aquisição de alvo por tipo (igual ao usado no dano).
const TYPE_RANGE := {
	"Dano": 420.0, "Ultimate": 360.0, "Defesa": 0.0, "Cura": 0.0, "Mobilidade": 0.0,
	"Buff / Passiva": 0.0, "Passiva": 0.0, "Controle": 280.0, "Invocação": 240.0, "Invocacao": 240.0,
}


static func element_for(cls: String, skill: Dictionary) -> String:
	var el := str(CLASS_ELEMENT.get(cls, ""))
	if el != "":
		return el
	var tipo := str(skill.get("tipo", "Dano"))
	if tipo == "Cura":
		return "nature"
	if tipo == "Defesa":
		return "light"
	var escala: Dictionary = skill.get("escala", {})
	if float(escala.get("MAG", 0.0)) > 0.0:
		return "arcane"
	if float(escala.get("CRI", 0.0)) > 0.0:
		return "wind"
	return "steel"


static func _jitter(c: Color, rng: RandomNumberGenerator) -> Color:
	var h := fposmod(c.h + rng.randf_range(-0.04, 0.04), 1.0)
	var s := clampf(c.s + rng.randf_range(-0.08, 0.08), 0.0, 1.0)
	var v := clampf(c.v + rng.randf_range(-0.05, 0.05), 0.05, 1.0)
	return Color.from_hsv(h, s, v)


static func profile(skill: Dictionary, cls: String, char_id: int, idx: int) -> Dictionary:
	var slot := int(skill.get("slot", idx + 1))
	var tipo := str(skill.get("tipo", "Dano"))
	var rng := RandomNumberGenerator.new()
	rng.seed = char_id * 10007 + slot * 7919 + 31
	var element := element_for(cls, skill)
	var tipo_colors: Array = ELEM_COLORS.get(element, ELEM_COLORS["arcane"])
	var c1: Color = _jitter(tipo_colors[0], rng)
	var c2: Color = _jitter(tipo_colors[1], rng)

	var style := str(TYPE_STYLE.get(tipo, "cast"))
	var shape := ""
	if style != "cast":
		shape = style
	else:
		var opts: Array = ELEM_SHAPES.get(element, ["burst"])
		if tipo == "Ultimate":
			# ultimate sempre tem forma de grande impacto
			var big := ["burst", "pillar", "meteor", "domain", "rays", "runes", "whirl"]
			var filtered: Array = []
			for o in opts:
				if big.has(o):
					filtered.append(o)
			if filtered.is_empty():
				filtered = ["burst", "pillar"]
			shape = str(filtered[rng.randi_range(0, filtered.size() - 1)])
		else:
			shape = str(opts[rng.randi_range(0, opts.size() - 1)])

	var base_radius := float(TYPE_RADIUS.get(tipo, 110.0))
	var radius := base_radius * rng.randf_range(0.9, 1.1)
	var duration := float(TYPE_DURATION.get(tipo, 0.65)) * rng.randf_range(0.9, 1.12)
	var impact_ratio := rng.randf_range(0.26, 0.42)
	if shape in ["projectile", "bolts", "meteor", "thrust", "drain", "beam"]:
		impact_ratio = rng.randf_range(0.34, 0.44)
	var impact_time := duration * impact_ratio
	var count := rng.randi_range(3, 6) + (1 if tipo == "Ultimate" else 0) + (1 if shape in ["bolts", "shards", "rays", "thrust"] else 0)
	var particles := rng.randi_range(12, 26) + (10 if tipo == "Ultimate" else 0) + (4 if tipo == "Controle" else 0)
	particles = mini(particles, 44)
	var size := rng.randf_range(0.86, 1.22)
	var spin := rng.randf_range(110.0, 380.0) * (1.0 if rng.randf() < 0.5 else -1.0)
	var pitch := rng.randf_range(0.86, 1.22)
	var variant := rng.randi_range(0, 2)
	return {
		"id": char_id * 8 + (slot - 1) + 1,
		"char_id": char_id,
		"slot": slot,
		"seed": rng.seed,
		"element": element,
		"shape": shape,
		"style": style,
		"variant": variant,
		"color": c1,
		"color2": c2,
		"radius": radius,
		"duration": duration,
		"impact_time": impact_time,
		"particles": particles,
		"count": count,
		"size": size,
		"spin": spin,
		"sound": "vfx_" + element,
		"pitch": pitch,
		"range": float(TYPE_RANGE.get(tipo, 100.0)),
		"tipo": tipo,
	}


## Assinatura visual (usada nos testes para garantir 400 perfis distintos).
static func signature(p: Dictionary) -> String:
	return "%s|%s|%d|%s|%s|%.2f|%.3f|%.3f|%d|%d|%.1f|%.3f" % [
		str(p.get("element", "")), str(p.get("shape", "")), int(p.get("variant", 0)),
		(p.get("color", Color.WHITE) as Color).to_html(false), (p.get("color2", Color.WHITE) as Color).to_html(false),
		float(p.get("radius", 0.0)), float(p.get("duration", 0.0)), float(p.get("impact_time", 0.0)),
		int(p.get("particles", 0)), int(p.get("count", 0)), float(p.get("spin", 0.0)), float(p.get("pitch", 0.0)),
	]
