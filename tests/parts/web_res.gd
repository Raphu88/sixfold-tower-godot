extends RefCounted
## How sharp a browser draws (web_res.gd step): slow frames lower the
## resolution a step at a time; a step that doesn't make frames faster is
## undone and the resolution then stays; fast frames for a good while bring a
## sharper step back, never sharper than the device started (a phone's 720).
## Plain numbers: the browser part itself can't run here.

const WebRes := preload("res://scripts/core/web_res.gd")

var t


func run(smoke) -> void:
	t = smoke
	print("web resolution: lower only when it helps")
	var slow := float(WebRes.RULES["slow_ms"]) + 8.0
	var fine := (float(WebRes.RULES["slow_ms"]) + float(WebRes.RULES["fast_ms"])) * 0.5
	var fast := float(WebRes.RULES["fast_ms"]) - 3.0
	# Pixels were the trouble: each step down helps, until frames are fine.
	var r = WebRes.new()
	r.step(slow)
	t._check(r.level == 1 and r.probation, "slow frames: one step lower (%d)" % WebRes.LEVELS[r.level])
	r.step(slow * 0.8)
	t._check(r.level == 2 and not r.locked, "still slow but faster: another step lower")
	r.step(fine)
	t._check(r.level == 2 and not r.probation, "frames fine: it stays there")
	r.step(fine)
	t._check(r.level == 2, "...and keeps it")
	# Not the pixels (a slow processor): a lower step doesn't help, so it's undone and held.
	var c = WebRes.new()
	c.step(slow)
	c.step(slow * 0.97)
	t._check(c.level == 0 and c.locked, "a lower step that doesn't help is undone, and the resolution stays full")
	for i in 5:
		c.step(slow)
	t._check(c.level == 0, "...it never lowers again however slow (%d)" % c.level)
	# Fast for a while: a sharper step comes back, never past where it started.
	var p = WebRes.new()
	p.level = 3
	p.first = 3
	for i in int(WebRes.RULES["fast_windows"]) * 3:
		p.step(fast)
	t._check(p.level == 3, "a phone never goes sharper than its 720 start")
	var q = WebRes.new()
	q.step(slow)
	q.step(fine * 0.7)
	for i in int(WebRes.RULES["fast_windows"]):
		q.step(fast)
	t._check(q.level == 0, "a computer fast again for a good while goes back to full")
	t._check(WebRes.new().describe() == "full resolution", "off the web it does nothing")
	t._check(WebRes.LEVELS.size() % 6 == 0 or WebRes.LEVELS.size() <= 6, "(a handful of steps)")
