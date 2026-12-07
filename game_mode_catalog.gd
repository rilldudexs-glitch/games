extends RefCounted
class_name GameModeCatalog
## Canonical rules and metadata for every local two-player mode.

const MODES := [
	{"id":"slashing_duel","name":"Slashing Duel","category":"Competitive","players":2,"duration":180,"rounds_to_win":2,"arena":"ruins_duel","objective":"round_wins","description":"1v1 combat duel. Defeat your rival; best of three rounds.","rules":["Mirrored spawn points","Reset HP and position between rounds","Timeout compares remaining HP percentage"],"network_required":true},
	{"id":"last_one_standing","name":"Last One Standing","category":"Competitive","players":2,"duration":180,"rounds_to_win":2,"arena":"survival_ring","objective":"last_alive","description":"Survive longer than your rival. The last player alive wins.","rules":["Falling or zero HP eliminates","Danger zone pressures players inward","Best of three rounds"],"network_required":true},
	{"id":"combo_challenge","name":"Combo Challenge","category":"Competitive","players":2,"duration":90,"arena":"training_targets","objective":"highest_score","target_score":1000,"description":"Earn the highest style score through varied attacks, aerial hits, dodges and style ranks.","scoring":{"hit":5,"heavy_hit":12,"air_hit":10,"perfect_dodge":18,"style_rank":25,"kill":8},"network_required":true},
	{"id":"boss_race","name":"Boss Race","category":"Competitive","players":2,"duration":300,"arena":"parallel_boss_rooms","objective":"fastest_boss_clear","description":"Defeat identical boss encounters as quickly as possible.","rules":["Each player gets a separate identical boss instance","First clear is recorded; fastest clear wins","One clear at timeout beats no clear"],"network_required":true},
	{"id":"chaos_arena","name":"Chaos Arena","category":"Chaos","players":2,"duration":120,"rounds_to_win":2,"arena":"modifier_arena","objective":"round_wins","modifier_interval":18,"modifiers":["low_gravity","slippery_floor","double_score","fast_enemies","random_style","moving_hazards"],"description":"Fight while random arena modifiers change the rules every 18 seconds.","network_required":true},
	{"id":"treasure_hunt","name":"Treasure Hunt","category":"Chaos","players":2,"duration":180,"arena":"treasure_arena","objective":"highest_score","scoring":{"treasure":10,"monster_kill":2},"description":"Collect treasure points while dealing with monsters and your rival.","network_required":true},
	{"id":"random_weapon","name":"Random Weapon","category":"Chaos","players":2,"duration":120,"rounds_to_win":2,"arena":"duel_arena","objective":"round_wins","modifier_interval":12,"description":"Combat style is forcibly randomized every 12 seconds. Adapt and win the duel.","rules":["Manual style switching disabled during match"],"network_required":true},
	{"id":"king_of_the_hill","name":"King of the Hill","category":"Chaos","players":2,"duration":180,"arena":"central_capture","objective":"control_points","scoring":{"uncontested_zone_second":1},"description":"Hold the central control zone to accumulate points. Contested zones award neither player.","network_required":true},
	{"id":"dodge_master","name":"Dodge Master","category":"Chaos","players":2,"duration":90,"arena":"hazard_course","objective":"highest_score","scoring":{"perfect_dodge":15},"description":"Earn points by perfectly dodging timed hazards and opponent attacks.","network_required":true},
	{"id":"monster_rush","name":"Monster Rush","category":"Co-op","players":2,"duration":240,"arena":"wave_arena","objective":"team_survival_score","scoring":{"minion_kill":10,"boss_kill":50},"description":"Work together against escalating monster waves. Team wipe or timeout ends the run.","rules":["Shared survival objective","Individual contribution scores shown"],"network_required":true},
	{"id":"boss_hunter","name":"Boss Hunter","category":"Co-op","players":2,"duration":300,"arena":"shared_boss_arena","objective":"team_boss_clear","description":"Team up and defeat one shared boss with a shared objective.","rules":["Boss defeat wins for the team","Both players eliminated means team wipe"],"network_required":true},
	{"id":"survival_coop","name":"Survival Co-op","category":"Co-op","players":2,"duration":300,"arena":"survival_arena","objective":"team_survival_time","scoring":{"minion_kill":10,"boss_kill":50},"description":"Stay alive together against escalating pressure for up to five minutes.","rules":["Team wipe ends match","Shared survival time and contribution scores"],"network_required":true},
	{"id":"target_practice","name":"Target Practice","category":"Challenge","players":2,"duration":60,"arena":"target_range","objective":"highest_score","scoring":{"target_hit":10},"description":"Compete for target accuracy, streaks and time bonuses.","network_required":true},
	{"id":"obstacle_race","name":"Obstacle Race","category":"Challenge","players":2,"duration":180,"arena":"obstacle_course","objective":"fastest_finish","description":"Race to the finish through moving platforms, timed traps, collapsing paths, jump gaps and rotating hazards.","rules":["Shared start and finish","Checkpoints save progress after a fall","Fall respawn adds a time penalty","First valid finish wins","If nobody finishes: furthest checkpoint, then shortest remaining distance"],"arena_variants":["ruins_run","lava_rush","sky_bridge","ice_run","chaos_course"],"network_required":true},
	{"id":"death_roulette","name":"Death Roulette","category":"Chaos","players":2,"duration":150,"rounds_to_win":2,"arena":"roulette_arena","objective":"round_wins","modifier_interval":25,"modifiers":["no_jump","dodge_only_scoring","heavy_attacks_only","low_hp","double_damage","short_round"],"description":"A random challenge rule changes every 25 seconds. Win the most rounds.","network_required":true}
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
