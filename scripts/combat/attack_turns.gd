extends RefCounted
## Attack turns (main.turns): only MAX_ATTACKERS monsters attack at once, two
## or three foes on the climber never land their blows at the same moment
## (spaced_strike), and a roll begun on a glint stays untouchable until that
## blow lands (glint_cover).

const Combat := preload("res://scripts/combat/combat.gd")

var main  # the game's root (main.gd)

# Attack turns: only this many monsters may be attacking at once.
const MAX_ATTACKERS := 2
var attackers: Array = []


func _init(m) -> void:
	main = m


func _tidy_attackers() -> void:
	attackers = attackers.filter(func(e): return is_instance_valid(e) and not e.dead)


func can_attack() -> bool:
	_tidy_attackers()
	return attackers.size() < MAX_ATTACKERS


func holds_attack(e) -> bool:
	return e in attackers


## A monster asks for a turn to attack. True if it may go ahead.
func request_attack(e) -> bool:
	if e.disarm_t > 0.0:
		return false  # Surgeon: a disarmed foe can't start an attack
	if e in attackers or e.challenged_t > 0.0 or e.feud != null:  # Challenged foes come at you regardless (and a feud needs no turn)
		return true
	if not can_attack():
		return false
	attackers.append(e)
	return true


func release_attack(e) -> void:
	attackers.erase(e)


## STRIKE SPACING: two or three foes on the climber never land their blows
## (nor glint) at the same moment. A wind-up of `dur` seconds starting now
## for foe `e` is stretched, if it must be, so its blow lands at least
## Combat.FOES "strike_gap" seconds from every other blow on its way from a
## foe near the climber ("strike_near"). Only ever later, and only when two
## would land together: a lone foe keeps its timing.
func spaced_strike(e, dur: float) -> float:
	if main.player == null or not is_instance_valid(main.player) or e == null or not is_instance_valid(e) or e.ally:
		return dur
	var near := float(Combat.FOES["strike_near"])
	var gap := float(Combat.FOES["strike_gap"])
	var at: Vector2 = main.player.global_position
	if e.global_position.distance_to(at) > near:
		return dur
	var times: Array = []
	for o in main.enemies():
		if o == e or not is_instance_valid(o) or o.dead or o.ally:
			continue
		if o.global_position.distance_to(at) > near:
			continue
		var eta: float = o.strike_eta()
		if eta >= 0.0:
			times.append(eta)
	times.sort()
	var want := dur
	for tt in times:
		if want > float(tt) - gap and want < float(tt) + gap:
			want = float(tt) + gap
	return want


## A ROLL ON THE GLINT: seconds a roll begun now stays untouchable, so a
## blow that has already glinted at the climber misses it whichever way it
## rolls, even toward the foe (until that blow lands, and Combat.CLIMBER
## "glint_roll" after). 0 when no glinted blow is on its way: an ordinary
## roll keeps its own i-frames.
func glint_cover() -> float:
	if main.player == null or not is_instance_valid(main.player):
		return 0.0
	var near := float(Combat.FOES["strike_near"])
	var lead := float(Combat.FOES["glint_lead"])
	var cover := 0.0
	for o in main.enemies():
		if not is_instance_valid(o) or o.dead or o.ally or not o.glinted:
			continue
		if o.global_position.distance_to(main.player.global_position) > near:
			continue
		var eta: float = o.strike_eta()
		if eta < 0.0:
			continue
		if eta == 0.0:
			eta = clampf(float(o.state_t), 0.0, lead)  # (a lunge or a swoop on its way: until it's done)
		if eta <= lead + 0.02:
			cover = maxf(cover, eta + float(Combat.CLIMBER["glint_roll"]))
	return cover
