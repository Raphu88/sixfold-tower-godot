extends RefCounted
## In a browser, the game picks how sharp to draw (main.screen.web_res):
## when frames come too slowly for a while, it draws at a lower resolution
## (fewer pixels to fill each frame), a step at a time; when that doesn't make
## it faster (the computer is held back by something other than pixels), it
## goes back to the sharper step and stays there. Phones and tablets start at
## 720 pixels on the screen's short side; computers at their full resolution.
##
## The web page (export_presets.cfg's head_include) reads `window.sixfoldShort`:
## the most pixels the canvas may have on the screen's short side (0: the
## screen's own), and the engine resizes its canvas on the next frame. Only
## in a browser; elsewhere this does nothing. The decision itself (`step`) is
## plain numbers, so tests/parts/web_res.gd can check it anywhere.

## The steps, sharpest first (pixels on the short side; 0: the screen's own).
const LEVELS := [0, 1080, 900, 720, 600]
## slow_ms: frames averaging longer than this (under ~50 a second) are too
## slow; fast_ms: comfortably fast (over ~80 a second); window: seconds per
## look; settle: seconds ignored after a change or a hitch (a floor loading);
## gain: a lower step must cut the frame time by at least this share, or it's
## undone and the resolution stays; fast_windows: fast looks in a row before
## trying one step sharper again.
static var RULES := {"slow_ms": 20.0, "fast_ms": 12.0, "window": 2.0, "settle": 1.5, "gain": 0.1, "fast_windows": 5, "start_wait": 6.0}

var level := 0  # index into LEVELS
var first := 0  # where this device started (never sharper than this... except a computer's full)
var locked := false  # a lower step didn't help: stay
var probation := false  # just lowered: is it faster?
var before_ms := 0.0  # the frame time before the last step down
var fast_n := 0
var _sum := 0.0
var _n := 0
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
	first = level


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
	_sum += ms
	_n += 1
	_t += ms / 1000.0
	if _t < float(RULES["window"]):
		return
	var avg := _sum / maxf(1.0, _n)
	var was := level
	step(avg)
	if level != was:
		JavaScriptBridge.eval("window.sixfoldShort = %d" % LEVELS[level], true)
		_restart(float(RULES["settle"]))
	else:
		_restart(0.0)


func _restart(wait: float) -> void:
	_sum = 0.0
	_n = 0
	_t = 0.0
	_wait = maxf(_wait, wait)


## One look at the average frame time: maybe a step down (slow), back up
## (a step that didn't help), or up again (fast for a good while).
func step(avg: float) -> void:
	if probation:
		probation = false
		if avg > before_ms * (1.0 - float(RULES["gain"])):
			level -= 1  # (no faster: pixels weren't the trouble)
			locked = true
			return
	if avg > float(RULES["slow_ms"]):
		fast_n = 0
		if not locked and level < LEVELS.size() - 1:
			before_ms = avg
			level += 1
			probation = true
		return
	if avg < float(RULES["fast_ms"]):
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
	return ("full resolution" if v == 0 else "%dp" % v) + (" (held)" if locked else "")
