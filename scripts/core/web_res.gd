extends RefCounted
## In a browser, the game picks how sharp to draw (main.screen.web_res):
## when frames come too slowly for a while, it draws at a lower resolution
## (fewer pixels to fill each frame), a step at a time; when that doesn't make
## it faster (the computer is held back by something other than pixels), it
## goes back to the sharper step and stays there. Phones and tablets start at
## 720 pixels on the screen's short side and never go sharper; computers start
## at 1080 (a big monitor's full resolution made frames miss the refresh) and
## go to full only when frames come fast and even for a good while.
##
## The web page (export_presets.cfg's head_include) reads `window.sixfoldShort`:
## the most pixels the canvas may have on the screen's short side (0: the
## screen's own), and the engine resizes its canvas on the next frame. Only
## in a browser; elsewhere this does nothing. The decision itself (`step`) is
## plain numbers, so tests/parts/web_res.gd can check it anywhere.

## Frames that miss the screen's refresh count as much as slow ones: a
## computer averaging 17 ms a frame on a 60 Hz screen shows half its frames
## twice (jitter) though its average looks nearly fine. A frame is missed when
## it takes over `miss_k` times the window's quick frames (its tenth fastest:
## about the screen's refresh), and a window with more than `miss_max` of them
## counts as slow.

## The steps, sharpest first (pixels on the short side; 0: the screen's own).
const LEVELS := [0, 1080, 900, 720, 600]
## slow_ms: frames averaging longer than this (under ~50 a second) are too
## slow; fast_ms: comfortably fast (over ~80 a second); window: seconds per
## look; settle: seconds ignored after a change or a hitch (a floor loading);
## gain: a lower step must cut the frame time by at least this share, or it's
## undone and the resolution stays; fast_windows: fast looks in a row before
## trying one step sharper again; miss_k, miss_max: missed frames (above); a
## lower step also helps when it halves the missed share.
static var RULES := {"slow_ms": 20.0, "fast_ms": 12.0, "window": 2.0, "settle": 1.5, "gain": 0.1, "fast_windows": 5, "start_wait": 6.0,
	"miss_k": 1.5, "miss_max": 0.1}

var level := 0  # index into LEVELS
var first := 0  # the sharpest it may go (a phone's 720 start; a computer's full)
var locked := false  # a lower step didn't help: stay
var probation := false  # just lowered: is it faster?
var before_ms := 0.0  # the frame time before the last step down
var before_miss := 0.0  # ...and its share of missed frames
var missed := 0.0  # the last window's share of missed frames (the dev readout)
var fast_n := 0
var _times := PackedFloat32Array()
var _t := 0.0
var _wait := 0.0
var on := false


func _init() -> void:
	on = OS.has_feature("web") and Engine.has_singleton("JavaScriptBridge")
	_wait = float(RULES["start_wait"])
	if not on:
		return
	var start = JavaScriptBridge.eval("window.sixfoldShort || 0", true)
	level = maxi(0, LEVELS.find(int(start))) if start != null else 0
	first = 0 if int(LEVELS[level]) == 1080 else level  # (a computer may earn its full resolution back)


## Each frame (screen.gd time_frame): the frame's time in milliseconds.
func frame(ms: float) -> void:
	if not on:
		return
	if ms > 250.0:  # (a hitch: a floor loading, the tab hidden)
		_restart(float(RULES["settle"]))
		return
	if _wait > 0.0:
		_wait -= ms / 1000.0
		return
	_times.append(ms)
	_t += ms / 1000.0
	if _t < float(RULES["window"]):
		return
	var was := level
	step(average(_times), missed_share(_times))
	if level != was:
		JavaScriptBridge.eval("window.sixfoldShort = %d" % LEVELS[level], true)
		_restart(float(RULES["settle"]))
	else:
		_restart(0.0)


func _restart(wait: float) -> void:
	_times = PackedFloat32Array()
	_t = 0.0
	_wait = maxf(_wait, wait)


static func average(times: PackedFloat32Array) -> float:
	var sum := 0.0
	for x in times:
		sum += x
	return sum / maxf(1.0, times.size())


## The share of frames that missed the screen's refresh (see RULES miss_k).
static func missed_share(times: PackedFloat32Array) -> float:
	if times.size() < 10:
		return 0.0
	var sorted := times.duplicate()
	sorted.sort()
	var quick := maxf(sorted[sorted.size() / 10], 4.0)
	var n := 0
	for x in times:
		if x > quick * float(RULES["miss_k"]):
			n += 1
	return float(n) / times.size()


## One look at the frames (their average time and share missed): maybe a
## step down (slow or jittery), back up (a step that didn't help), or up again
## (fast and even for a good while).
func step(avg: float, miss := 0.0) -> void:
	missed = miss
	if probation:
		probation = false
		var faster := avg <= before_ms * (1.0 - float(RULES["gain"]))
		var steadier := before_miss > float(RULES["miss_max"]) and miss <= before_miss * 0.5
		if not (faster or steadier):
			level -= 1  # (no faster, no steadier: pixels weren't the trouble)
			locked = true
			return
	if avg > float(RULES["slow_ms"]) or miss > float(RULES["miss_max"]):
		fast_n = 0
		if not locked and level < LEVELS.size() - 1:
			before_ms = avg
			before_miss = miss
			level += 1
			probation = true
		return
	if avg < float(RULES["fast_ms"]) and miss < float(RULES["miss_max"]) * 0.25:
		fast_n += 1
		if fast_n >= int(RULES["fast_windows"]) and level > first:
			fast_n = 0
			level -= 1
		return
	fast_n = 0


## What the dev readout says.
func describe() -> String:
	if not on:
		return "full resolution"
	var v: int = LEVELS[level]
	return ("full resolution" if v == 0 else "%dp" % v) + (" (held)" if locked else "") + "  ·  %d%% frames missed" % roundi(missed * 100.0)
