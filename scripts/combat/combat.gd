class_name Combat
## Regras de combate, dano, cura, crítico e progressão.

const CRIT_MULTIPLIER := 1.5


## Cooldown efetivo: comprime o valor original (3..90s) para uma sessão ágil.
static func skill_cooldown(skill: Dictionary) -> float:
	return maxf(1.5, float(skill.get("cooldown", 3.0)) * 0.25)


## Nível efetivo de desbloqueio: comprime 1..40 para 1..8.
static func skill_unlock_level(skill: Dictionary) -> int:
	return maxi(1, int(round(float(skill.get("nivel_desbloqueio", 1)) / 5.0)))


## XP necessária para o próximo nível.
static func xp_to_next(level: int) -> int:
	return 50 + 40 * maxi(1, level)


## Poder base de uma habilidade com a escala de atributos.
static func skill_power(skill: Dictionary, stats: Dictionary) -> float:
	var base := float(skill.get("poder_base", 10))
	var esc: Dictionary = skill.get("escala", {})
	var mult := 1.0
	mult += float(esc.get("ATK", 0.0)) * float(stats.get("atk", 10)) / 100.0
	mult += float(esc.get("MAG", 0.0)) * float(stats.get("mag", 10)) / 100.0
	mult += float(esc.get("INT", 0.0)) * float(stats.get("intel", 10)) / 100.0
	mult += float(esc.get("SOR", 0.0)) * float(stats.get("sor", 10)) / 100.0
	mult += float(esc.get("DEF", 0.0)) * float(stats.get("def", 10)) / 100.0
	mult += float(esc.get("CRI", 0.0)) * float(stats.get("crit", 5.0)) / 100.0
	var lvl_mult := 1.0 + 0.05 * float(maxi(1, int(stats.get("level", 1))) - 1)
	return base * mult * lvl_mult


static func skill_damage(skill: Dictionary, stats: Dictionary) -> int:
	return maxi(1, int(round(skill_power(skill, stats))))


static func heal_amount(skill: Dictionary, stats: Dictionary) -> int:
	var base := float(skill.get("poder_base", 10))
	return maxi(1, int(round(base * 1.5 * (1.0 + float(stats.get("mag", 10)) / 100.0))))


static func basic_damage(stats: Dictionary) -> int:
	var v := float(stats.get("atk", 10)) * 1.1 + float(stats.get("mag", 10)) * 0.4 + float(stats.get("level", 1)) * 0.8
	return maxi(1, int(round(v)))


static func damage_after_defense(amount: float, defense: float) -> int:
	return maxi(1, int(round(amount * 100.0 / (100.0 + defense * 2.0))))


static func roll_crit(crit_percent: float, roll: float) -> bool:
	return roll * 100.0 < crit_percent
