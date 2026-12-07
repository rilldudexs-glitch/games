extends Node
class_name GameModeSession
## Match-state controller. Gameplay/network code reports events through this API.

signal mode_started(mode: Dictionary)
signal timer_updated(seconds_left: float)
signal score_changed(player_id: int, score: int)
signal player_eliminated(player_id: int)
signal round_finished(winner_id: int)
signal match_finished(winner_id: int, final_scores: Dictionary, reason: String)
signal modifier_changed(modifier_id: String)

const Catalog = preload("res://game_mode_catalog.gd")
const RANDOM_MODIFIERS := ["low_gravity", "slippery_floor", "double_score", "fast_enemies", "random_style", "moving_hazards"]
const ROULETTE_RULES := ["no_jump", "dodge_only_scoring", "heavy_attacks_only", "low_hp", "double_damage", "short_round"]

var mode: Dictionary = {}
var scores: Dictionary = {1: 0, 2: 0}
var round_wins: Dictionary = {1: 0, 2: 0}
var alive: Dictionary = {1: true, 2: true}
var seconds_left := 0.0
var round_number := 1
var rounds_to_win := 2
var running := false
var finished := false
var active_modifier := ""
var _elapsed := 0.0
var _boss_clear_times: Dictionary = {}
var _checkpoints: Dictionary = {1: 0, 2: 0}

func start_mode(mode_id: String, duration_override: float = -1.0, wins_required: int = 2) -> bool:
	var selected := Catalog.get_mode(mode_id)
	if selected.is_empty():
		push_warning("Unknown Slashing World mode: " + mode_id)
		return false
	mode = selected
	scores = {1: 0, 2: 0}
	round_wins = {1: 0, 2: 0}
	alive = {1: true, 2: true}
	_checkpoints = {1: 0, 2: 0}
	_boss_clear_times.clear()
	round_number = 1
	rounds_to_win = maxi(wins_required, 1)
	seconds_left = duration_override if duration_override > 0.0 else float(mode.duration)
	_elapsed = 0.0
	running = true
	finished = false
	active_modifier = ""
	_roll_round_modifier()
	mode_started.emit(mode.duplicate(true))
	return true

func _process(delta: float) -> void:
	if not running or finished:
		return
	_elapsed += delta
	seconds_left = maxf(seconds_left - delta, 0.0)
	timer_updated.emit(seconds_left)
	if mode.id == "chaos_arena" and int(_elapsed / 18.0) != int((_elapsed - delta) / 18.0):
		_roll_round_modifier()
	elif mode.id == "random_weapon" and int(_elapsed / 12.0) != int((_elapsed - delta) / 12.0):
		modifier_changed.emit("random_style")
	elif mode.id == "death_roulette" and int(_elapsed / 25.0) != int((_elapsed - delta) / 25.0):
		_roll_round_modifier()
	if seconds_left <= 0.0:
		_finish_by_score("time_up")

func add_score(player_id: int, points: int) -> void:
	if not _can_record(player_id):
		return
	scores[player_id] = int(scores.get(player_id, 0)) + maxi(points, 0)
	score_changed.emit(player_id, int(scores[player_id]))
	if mode.objective == "highest_score" and mode.id == "combo_challenge" and int(scores[player_id]) >= 1000:
		_finish_match(player_id, "score_target")

func record_combat_event(player_id: int, event_type: String, value: int = 1) -> void:
	if not _can_record(player_id):
		return
	match mode.id:
		"combo_challenge":
			var weights := {"hit": 5, "heavy_hit": 12, "air_hit": 10, "perfect_dodge": 18, "style_rank": 25, "kill": 8}
			add_score(player_id, int(weights.get(event_type, 0)) * maxi(value, 1))
		"dodge_master":
			if event_type == "perfect_dodge":
				add_score(player_id, 15 * maxi(value, 1))
		"target_practice":
			if event_type == "target_hit":
				add_score(player_id, 10 * maxi(value, 1))
			elif event_type == "target_miss":
				add_score(player_id, 0)

func record_treasure(player_id: int, value: int = 1) -> void:
	if mode.id == "treasure_hunt":
		add_score(player_id, 10 * maxi(value, 1))

func record_kill(player_id: int, enemy_kind: String = "minion") -> void:
	if not _can_record(player_id):
		return
	if mode.id in ["monster_rush", "survival_coop"]:
		add_score(player_id, 10 if enemy_kind != "boss" else 50)
	elif mode.id == "treasure_hunt":
		add_score(player_id, 2)

func record_control_tick(player_id: int, inside_zone: bool) -> void:
	if mode.id == "king_of_the_hill" and inside_zone and _can_record(player_id):
		add_score(player_id, 1)

func record_checkpoint(player_id: int) -> void:
	if mode.id != "race_arena" or not _can_record(player_id):
		return
	_checkpoints[player_id] = int(_checkpoints.get(player_id, 0)) + 1
	if int(_checkpoints[player_id]) >= 5:
		_finish_match(player_id, "race_finished")

func record_boss_clear(player_id: int) -> void:
	if mode.id != "boss_race" or not _can_record(player_id):
		return
	_boss_clear_times[player_id] = _elapsed
	if _boss_clear_times.size() == 2:
		var winner := 1 if float(_boss_clear_times[1]) <= float(_boss_clear_times[2]) else 2
		_finish_match(winner, "boss_race_complete")

func eliminate_player(player_id: int) -> void:
	if not _can_record(player_id):
		return
	alive[player_id] = false
	player_eliminated.emit(player_id)
	if mode.id in ["last_one_standing", "slashing_duel", "chaos_arena", "random_weapon", "death_roulette"]:
		var winner := 2 if player_id == 1 else 1
		_finish_round(winner)
	elif mode.id in ["monster_rush", "boss_hunter", "survival_coop"]:
		if not bool(alive[1]) and not bool(alive[2]):
			_finish_match(0, "team_wiped")

func _finish_round(winner_id: int) -> void:
	if finished:
		return
	round_wins[winner_id] = int(round_wins.get(winner_id, 0)) + 1
	round_finished.emit(winner_id)
	if int(round_wins[winner_id]) >= rounds_to_win:
		_finish_match(winner_id, "rounds_won")
	else:
		round_number += 1
		alive = {1: true, 2: true}
		seconds_left = float(mode.duration)
		_elapsed = 0.0
		_roll_round_modifier()

func _finish_by_score(reason: String) -> void:
	var a := int(scores.get(1, 0))
	var b := int(scores.get(2, 0))
	if a == b:
		_finish_match(0, reason + "_draw")
	else:
		_finish_match(1 if a > b else 2, reason)

func _finish_match(winner_id: int, reason: String) -> void:
	if finished:
		return
	finished = true
	running = false
	match_finished.emit(winner_id, scores.duplicate(true), reason)

func _roll_round_modifier() -> void:
	if mode.id == "chaos_arena":
		active_modifier = RANDOM_MODIFIERS.pick_random()
	elif mode.id == "death_roulette":
		active_modifier = ROULETTE_RULES.pick_random()
	else:
		return
	modifier_changed.emit(active_modifier)

func _can_record(player_id: int) -> bool:
	return running and not finished and player_id in [1, 2] and bool(alive.get(player_id, false))
