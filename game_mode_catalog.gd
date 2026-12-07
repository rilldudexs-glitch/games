extends RefCounted
class_name GameModeCatalog
## Central registry for all Slashing World game modes.

const MODES := [
	{"id":"slashing_duel","name":"Slashing Duel","category":"Competitive","players":2,"duration":180,"description":"Duel 1v1. First to win the configured number of rounds takes the match.","objective":"round_wins","network_required":true},
	{"id":"last_one_standing","name":"Last One Standing","category":"Competitive","players":2,"duration":180,"description":"Survive longer than your rival. The last player alive wins.","objective":"last_alive","network_required":true},
	{"id":"combo_challenge","name":"Combo Challenge","category":"Competitive","players":2,"duration":90,"description":"Earn points through varied attacks, aerial hits, dodges and style ranks.","objective":"highest_score","network_required":true},
	{"id":"boss_race","name":"Boss Race","category":"Competitive","players":2,"duration":300,"description":"Defeat the same boss encounter as quickly as possible.","objective":"fastest_boss_clear","network_required":true},
	{"id":"chaos_arena","name":"Chaos Arena","category":"Chaos","players":2,"duration":120,"description":"Survive a duel while random arena modifiers change the rules.","objective":"round_wins","network_required":true},
	{"id":"treasure_hunt","name":"Treasure Hunt","category":"Chaos","players":2,"duration":180,"description":"Collect treasure points while dealing with monsters and your rival.","objective":"highest_score","network_required":true},
	{"id":"random_weapon","name":"Random Weapon","category":"Chaos","players":2,"duration":120,"description":"Combat style is randomized at intervals. Adapt and outscore your rival.","objective":"round_wins","network_required":true},
	{"id":"king_of_the_hill","name":"King of the Hill","category":"Chaos","players":2,"duration":180,"description":"Hold the central control zone to accumulate points.","objective":"control_points","network_required":true},
	{"id":"dodge_master","name":"Dodge Master","category":"Chaos","players":2,"duration":90,"description":"Earn points by timing dodges against hazards and opponent attacks.","objective":"highest_score","network_required":true},
	{"id":"monster_rush","name":"Monster Rush","category":"Co-op","players":2,"duration":240,"description":"Work together against escalating waves. Compare contribution scores.","objective":"team_survival_score","network_required":true},
	{"id":"boss_hunter","name":"Boss Hunter","category":"Co-op","players":2,"duration":300,"description":"Team up and defeat a boss with shared lives and a shared objective.","objective":"team_boss_clear","network_required":true},
	{"id":"survival_coop","name":"Survival Co-op","category":"Co-op","players":2,"duration":300,"description":"Stay alive together for as long as possible against increasing pressure.","objective":"team_survival_time","network_required":true},
	{"id":"target_practice","name":"Target Practice","category":"Challenge","players":2,"duration":60,"description":"Compete for accuracy, target streaks and time bonuses.","objective":"highest_score","network_required":true},
	{"id":"obstacle_race","name":"Obstacle Race","category":"Challenge","players":2,"duration":180,"description":"Race to the finish through moving platforms, traps, collapsing paths and other chaotic obstacles. First across the finish line wins.","objective":"fastest_finish","network_required":true},
	{"id":"death_roulette","name":"Death Roulette","category":"Chaos","players":2,"duration":150,"description":"Each round receives a random challenge rule. Win the most rounds.","objective":"round_wins","network_required":true}
]

static func all_modes() -> Array:
	return MODES.duplicate(true)

static func get_mode(mode_id: String) -> Dictionary:
	for mode in MODES:
		if String(mode.id) == mode_id:
			return mode.duplicate(true)
	return {}

static func modes_in_category(category: String) -> Array:
	var result: Array = []
	for mode in MODES:
		if String(mode.category) == category:
			result.append(mode.duplicate(true))
	return result

static func categories() -> Array[String]:
	return ["Competitive", "Chaos", "Co-op", "Challenge"]
