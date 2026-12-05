extends Node
# Peringkat gaya ala DMC: D, C, B, A, S, SS, SSS.
# Naik kalau variasi serangan dan tidak kena hit, turun kalau diam atau terpukul.

const RANKS := ["D", "C", "B", "A", "S", "SS", "SSS"]
const THRESHOLDS := [1.0, 20.0, 45.0, 75.0, 110.0, 150.0, 200.0]
const COLORS := [
	Color(0.6, 0.6, 0.65),
	Color(0.5, 0.8, 1.0),
	Color(0.4, 0.9, 0.5),
	Color(1.0, 0.7, 0.2),
	Color(1.0, 0.4, 0.2),
	Color(1.0, 0.25, 0.25),
	Color(1.0, 0.3, 0.9),
]
const MAX_SCORE := 230.0

var score := 0.0

var _recent: Array = []
var _grace := 0.0


# Catat satu aksi bergaya. Aksi yang sama berulang-ulang nilainya kecil.
func register(kind: String, base: float) -> void:
	var mult := 1.3
	if kind in _recent:
		mult = 0.45
	_recent.append(kind)
	if _recent.size() > 5:
		_recent.pop_front()
	score = minf(score + base * mult, MAX_SCORE)
	_grace = 1.2


# Kena hit: peringkat anjlok
func penalty() -> void:
	score *= 0.35
	_recent.clear()


func rank_index() -> int:
	var idx := -1
	for i in THRESHOLDS.size():
		if score >= THRESHOLDS[i]:
			idx = i
	return idx


# Progres menuju peringkat berikutnya (0..1)
func rank_progress() -> float:
	var idx := rank_index()
	if idx < 0:
		return 0.0
	if idx >= THRESHOLDS.size() - 1:
		return 1.0
	var lo: float = THRESHOLDS[idx]
	var hi: float = THRESHOLDS[idx + 1]
	return clampf((score - lo) / (hi - lo), 0.0, 1.0)


func _process(delta: float) -> void:
	_grace = maxf(_grace - delta, 0.0)
	if _grace <= 0.0 and score > 0.0:
		var rate := 3.0 + float(maxi(rank_index(), 0)) * 3.0
		score = maxf(score - rate * delta, 0.0)
