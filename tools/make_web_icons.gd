## Draws the home-screen icons for the web build (the installed app, see
## web/manifest.webmanifest) into a folder: icon-192.png and icon-512.png.
## Everything visual is drawn in code, so the icon is too: a gold tower of six
## stacked tiers on the night sky, a lit window in each.
##   godot --headless -s tools/make_web_icons.gd -- <out folder>
extends SceneTree

const SKY := Color(0.07, 0.08, 0.13)
const SKY_LOW := Color(0.16, 0.12, 0.2)
const STONE := Color(0.86, 0.68, 0.32)
const STONE_DARK := Color(0.58, 0.42, 0.2)
const WINDOW := Color(1.0, 0.92, 0.6)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out := String(args[0]) if args.size() > 0 else "build/web"
	DirAccess.make_dir_recursive_absolute(out)
	for size in [192, 512]:
		var img := draw_icon(size)
		var err := img.save_png(out.path_join("icon-%d.png" % size))
		if err != OK:
			push_error("couldn't save the %d icon (%d)" % [size, err])
			quit(1)
			return
	print("icons written to ", out)
	quit(0)


static func draw_icon(size: int) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var s := float(size)
	# The sky, darker at the top (lit from the top-left like the game).
	for y in size:
		img.fill_rect(Rect2i(0, y, size, 1), SKY.lerp(SKY_LOW, float(y) / s))
	# Six tiers, each a little narrower, the right side in shade.
	var base_y := s * 0.86
	var tier_h := s * 0.11
	for i in 6:
		var w := s * (0.5 - 0.055 * i)
		var x := (s - w) * 0.5
		var y := base_y - tier_h * (i + 1)
		var r := Rect2i(int(x), int(y), int(w), int(tier_h - s * 0.012))
		img.fill_rect(r, STONE)
		img.fill_rect(Rect2i(int(x + w * 0.62), r.position.y, int(w * 0.38), r.size.y), STONE_DARK)
		var ww := maxi(2, int(s * 0.04))
		img.fill_rect(Rect2i(int(s * 0.5 - ww * 0.5), int(y + tier_h * 0.28), ww, int(tier_h * 0.4)), WINDOW)
	# The ground line and a peak on top.
	img.fill_rect(Rect2i(int(s * 0.18), int(base_y), int(s * 0.64), maxi(2, int(s * 0.02))), STONE_DARK)
	var top := base_y - tier_h * 6
	for k in int(s * 0.1):
		var half := int(s * 0.1 * (1.0 - float(k) / (s * 0.1)))
		img.fill_rect(Rect2i(int(s * 0.5) - half, int(top) - k, half * 2, 1), STONE)
	return img
