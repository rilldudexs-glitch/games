extends Node
class_name GameModeSession
## Deterministic match rules. Gameplay and network authority report events through this API.

signal mode_started(mode: Dictionary)
signal round_started(round_number: int)
signal timer_updated(seconds_left: float)
signal score_changed(player_id: int, score: int)
signal player_eliminated(player_id: int)
signal round_finished(winner_id: int)
signal match_finished(winner_id: int, final_scores: Dictionary, reason: String)
signal modifier_changed(modifier_id: String)
signal checkpoint_changed(player_id: int, checkpoint_index: int)

const Catalog = preload("res://game_mode_catalog.gd")
const DEFAULT_MODIFIERS := ["low_gravity", "slippery_floor", "double_score", "fast_enemies", "random_style", "moving_hazards"]
const DEFAULT_ROULETTE_RULES := ["no_jump", "dodge_only_scoring", "heavy_attacks_only", "low_hp", "double_damage", "short_round"]

var mode: Dictionary = {}
var scores: Dictionary = {1: 0, 2: 0}
var round_wins: Dictionary = {1: 0, 2: 0}
var alive: Dictionary = {1: true, 2: true}
var player_health: Dictionary = {1: 100.0, 2: 100.0}
var seconds_left := 0.0
var elapsed_seconds := 0.0
var round_number := 1
var rounds_to_win := 2
var running := false
var finished := false
var active_modifier := ""
var race_checkpoints: Dictionary = {1: 0, 2: 0}
var race_distance_to_next: Dictionary = {1: 0.0, 2: 0.0}
var boss_clear_times: Dictionary = {}
var wave_number := 0
var team_lives := 2
var _modifier_elapsed := 0.0

func start_mode(mode_id: String, duration_override: float = -1.0, wins_required: int = -1) -> bool:
	var selected := Catalog.get_mode(mode_id)
	if selected.is_empty():
		push_warning("Unknown Slashing World mode: " + mode_id)
		return false
	mode = selected
	scores = {1: 0, 2: 0}
	round_wins = {1: 0, 2: 0}
	alive = {1: true, 2: true}
	player_health = {1: 100.0, 2: 100.0}
	race_checkpoints = {1: 0, 2: 0}
	race_distance_to_next = {1: INF, 2: INF}
	boss_clear_times.clear()
	wave_number = 0
	team_lives = 2
	round_number = 1
	rounds_to_win = maxi(wins_required if wins_required > 0 else int(mode.get("rounds_to_win", 2)), 1)
	seconds_left = duration_override if duration_override > 0.0 else float(mode.duration)
	elapsed_seconds = 0.0
	_modifier_elapsed = 0.0
	running = true
	finished = false
	active_modifier = ""
	_roll_modifier()
	mode_started.emit(mode.duplicate(true))
	round_started.emit(round_number)
	return true

func stop_match(reason: String = "cancelled") -> void:
	if running and not finished:
		_finish_match(0, reason)

func _process(delta: float) -> void:
	if not running or finished:
		return
	elapsed_seconds += delta
	_modifier_elapsed += delta
	seconds_left = maxf(seconds_left - delta, 0.0)
	timer_updated.emit(seconds_left)
	var interval := float(mode.get("modifier_interval", 0))
	if interval > 0.0 and _modifier_elapsed >= interval:
		_modifier_elapsed = fmod(_modifier_elapsed, interval)
		if mode.id in ["chaos_arena", "death_roulette"]:
			_roll_modifier()
		elif mode.id == "random_weapon":
			modifier_changed.emit("random_style")
	if seconds_left <= 0.0:
		_finish_by_objective("time_up")

func add_score(player_id: int, points: int) -> void:
	if not _can_record(player_id):
		return
	var awarded := maxi(points, 0)
	if active_modifier == "double_score":
		awarded *= 2
	scores[player_id] = int(scores.get(player_id, 0)) + awarded
	score_changed.emit(player_id, int(scores[player_id]))
	if mode.id == "combo_challenge" and int(mode.get("target_score", 1000)) > 0 and int(scores[player_id]) >= int(mode.get("target_score", 1000)):
		_finish_match(player_id, "score_target")

func record_combat_event(player_id: int, event_type: String, value: int = 1) -> void:
	if not _can_record(player_id):
		return
	var scoring: Dictionary = mode.get("scoring", {})
	match mode.id:
		"combo_challenge":
			var weights := {"hit": 5, "heavy_hit": 12, "air_hit": 10, "perfect_dodge": 18, "style_rank": 25, "kill": 8}
			add_score(player_id, int(weights.get(event_type, 0)) * maxi(value, 1))
		"dodge_master":
			if event_type == "perfect_dodge":
				add_score(player_id, int(scoring.get("perfect_dodge", 15)) * maxi(value, 1))
		"target_practice":
			if event_type == "target_hit":
				add_score(player_id, int(scoring.get("target_hit", 10)) * maxi(value, 1))

func record_treasure(player_id: int, amount: int = 1) -> void:
	if mode.id == "treasure_hunt" and _can_record(player_id):
		add_score(player_id, int(mode.scoring.get("treasure", 10)) * maxi(amount, 1))

func record_kill(player_id: int, enemy_kind: String = "minion") -> void:
	if not _can_record(player_id):
		return
	if mode.id == "treasure_hunt":
		add_score(player_id, int(mode.scoring.get("monster_kill", 2)))
	elif mode.id in ["monster_rush", "survival_coop"]:
		add_score(player_id, int(mode.scoring.get("boss_kill", 50) if enemy_kind == "boss" else mode.scoring.get("minion_kill", 10)))

func record_wave_cleared(new_wave_number: int) -> void:
	if _can_record(1) and mode.id == "monster_rush":
		wave_number = maxi(wave_number, new_wave_number)
		add_score(1, 25)
		add_score(2, 25)

func record_control_tick(player_id: int, inside_zone: bool, opponent_inside: bool = false) -> void:
	if mode.id == "king_of_the_hill" and inside_zone and not opponent_inside and _can_record(player_id):
		add_score(player_id, 1)

func record_health(player_id: int, current_hp: float) -> void:
	if player_id in [1, 2]:
		player_health[player_id] = maxf(current_hp, 0.0)

func record_checkpoint(player_id: int, checkpoint_index: int = -1, distance_to_next: float = INF) -> void:
	if mode.id != "obstacle_race" or not _can_record(player_id):
		return
	var next_index := int(race_checkpoints.get(player_id, 0)) + 1 if checkpoint_index < 0 else checkpoint_index
	if next_index <= int(race_checkpoints.get(player_id, 0)):
		return
	race_checkpoints[player_id] = next_index
	race_distance_to_next[player_id] = maxf(distance_to_next, 0.0)
	checkpoint_changed.emit(player_id, next_index)

func record_race_finish(player_id: int) -> void:
	if mode.id == "obstacle_race" and _can_record(player_id):
		_finish_match(player_id, "finished_first")

func record_boss_clear(player_id: int) -> void:
	if not _can_record(player_id):
		return
	if mode.id == "boss_race":
		if not boss_clear_times.has(player_id):
			boss_clear_times[player_id] = elapsed_seconds
		if boss_clear_times.size() == 2:
			var winner := 1 if float(boss_clear_times[1]) < float(boss_clear_times[2]) else 2
			_finish_match(winner, "boss_race_complete")
	elif mode.id == "boss_hunter":
		_finish_match(0, "team_boss_defeated")

func eliminate_player(player_id: int) -> void:
	if not _can_record(player_id):
		return
	alive[player_id] = false
	player_health[player_id] = 0.0
	player_eliminated.emit(player_id)
	if mode.id in ["last_one_standing", "slashing_duel", "chaos_arena", "random_weapon", "death_roulette"]:
		_finish_round(2 if player_id == 1 else 1)
	elif mode.id in ["monster_rush", "boss_hunter", "survival_coop"]:
		if not bool(alive[1]) and not bool(alive[2]):
			_finish_match(0, "team_wiped")

func _finish_round(winner_id: int) -> void:
	if finished or winner_id not in [0, 1, 2]:
		return
	if winner_id in [1, 2]:
		round_wins[winner_id] = int(round_wins.get(winner_id, 0)) + 1
	round_finished.emit(winner_id)
	if winner_id in [1, 2] and int(round_wins[winner_id]) >= rounds_to_win:
		_finish_match(winner_id, "rounds_won")
		return
	if winner_id == 0 and round_number >= rounds_to_win + 2:
		_finish_match(0, "repeated_round_draws")
		return
	round_number += 1
	alive = {1: true, 2: true}
	player_health = {1: 100.0, 2: 100.0}
	seconds_left = float(mode.duration)
	elapsed_seconds = 0.0
	_modifier_elapsed = 0.0
	active_modifier = ""
	_roll_modifier()
	round_started.emit(round_number)

func _finish_by_objective(reason: String) -> void:
	match mode.id:
		"boss_race":
			if boss_clear_times.size() == 1:
				_finish_match(int(boss_clear_times.keys()[0]), "only_player_cleared")
			else:
				_finish_match(0, "no_boss_clear")
		"obstacle_race":
			var a := int(race_checkpoints.get(1, 0))
			var b := int(race_checkpoints.get(2, 0))
			if a != b:
				_finish_match(1 if a > b else 2, "furthest_checkpoint")
			else:
				var da := float(race_distance_to_next.get(1, INF))
				var db := float(race_distance_to_next.get(2, INF))
				if is_equal_approx(da, db) or (is_inf(da) and is_inf(db)):
					_finish_match(0, "race_draw")
				else:
					_finish_match(1 if da < db else 2, "closest_to_next_checkpoint")
		"last_one_standing", "slashing_duel", "chaos_arena", "random_weapon", "death_roulette":
			var hp_a := float(player_health.get(1, 0.0))
			var hp_b := float(player_health.get(2, 0.0))
			var round_winner := 0 if is_equal_approx(hp_a, hp_b) else (1 if hp_a > hp_b else 2)
			_finish_round(round_winner)
		"monster_rush", "boss_hunter", "survival_coop":
			_finish_match(0, "team_survived")
		_:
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

func _roll_modifier() -> void:
	var modifiers: Array = mode.get("modifiers", [])
	if modifiers.is_empty():
		if mode.id == "chaos_arena":
			modifiers = DEFAULT_MODIFIERS
		elif mode.id == "death_roulette":
			modifiers = DEFAULT_ROULETTE_RULES
		else:
			return
	active_modifier = String(modifiers.pick_random())
	modifier_changed.emit(active_modifier)

func _can_record(player_id: int) -> bool:
	return running and not finished and player_id in [1, 2] and bool(alive.get(player_id, false))
