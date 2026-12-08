extends SceneTree
## A mockup for the owner to choose a look (not part of the game). Builds the
## same kind of room as tools/mockups/shot_current.gd (a real Wyvern room,
## through the game itself), saves it as it looks now (current.png, and
## room.json for tools/mockups/shot_iso.gd), then adds a "tilted top-down"
## depth pass and saves tilted.png:
##   * walls raised to tall blocks: lit tops shifted up, brick south faces
##     darker toward the foot (tools/mockups/depth_pass.gd "walls");
##   * long soft wall shadows and ambient occlusion on the floor, corners
##     darkest; objects cast soft shadows away from the top-left light, and
##     the creatures stand a little up off them ("under");
##   * the floor's colour deepening away from the lights: warm near them,
##     cool and darker away (the grade below);
##   * specular glints on metal, the chest, the key, the blade, the molten
##     metal ("shine").
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 -s tools/mockups/shot_tilted.gd -- out=<folder>

const Scene := preload("res://tools/mockups/scene_setup.gd")
const Depth := preload("res://tools/mockups/depth_pass.gd")

## Warm light near the lights, cool deep colour away from them, a gentle
## S-curve for contrast. `lights`: screen x, y, reach (px), strength.
const GRADE := """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec4 lights[12];
uniform vec4 tints[12];
uniform int count = 0;
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	vec2 p = FRAGCOORD.xy;
	float l = 0.0;
	vec3 warm = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		if (i >= count) break;
		vec2 d = (p - lights[i].xy) / lights[i].z;
		float k = lights[i].w * exp(-dot(d, d));
		l += k;
		warm += tints[i].rgb * k;
	}
	l = clamp(l, 0.0, 1.4);
	vec3 tint = l > 0.001 ? warm / max(l, 0.001) : vec3(1.0);
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 cool = mix(c, vec3(lum) * vec3(0.55, 0.68, 1.35), 0.65) * 0.8;
	vec3 lit = c * mix(vec3(1.0), tint * vec3(1.08, 1.0, 0.9), 0.35) * 1.14;
	vec3 o = mix(cool, lit, smoothstep(0.02, 0.85, l));
	o = clamp(o, 0.0, 1.0);
	o = mix(o, o * o * (3.0 - 2.0 * o), 0.3);
	COLOR = vec4(o, 1.0);
}
"""

var out := "user://mockups"


func _init() -> void:
	load("res://scripts/core/test_run.gd").begin()
	Engine.set_meta("sixfold_test", true)
	load("res://scripts/draw/anim.gd").ambient_on = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	_run.call_deferred()


func _shoot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out.path_join(name))
	print("saved ", out.path_join(name))


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var main = await Scene.build(self)
	if main == null:
		quit(1)
		return
	await Scene.aim_at_room(self, main)
	await _shoot("current.png")
	Scene.save_info(main, out.path_join("room.json"))

	# The depth pass.
	var rect: Rect2 = main.room_info[int(get_meta("mock_room"))]["rect"]
	var under = Depth.new()
	var walls = Depth.new()
	var lip = Depth.new()
	var shine = Depth.new()
	under.layer = "under"
	walls.layer = "walls"
	lip.layer = "lip"
	shine.layer = "shine"
	var feet := {}
	var who: Array = [main.player] + Scene._foes_in(main, rect)
	for n in who:
		feet[n] = n.global_position
	for d in [under, walls, lip, shine]:
		d.main = main
		d.feet = feet
		main.add_child(d)
	walls.self_modulate = main.room_view.self_modulate  # (the tower's stone hue)
	# The creatures stand up off their shadows.
	for n in who:
		n.global_position = feet[n] + Vector2(0, -under.lift)
		n.reset_physics_interpolation()
	# The grade: lights in screen space.
	var layer := CanvasLayer.new()
	layer.layer = 60
	root.add_child(layer)
	var rect_node := ColorRect.new()
	rect_node.size = Vector2(1280, 720)
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = GRADE
	mat.shader = sh
	rect_node.material = mat
	layer.add_child(rect_node)
	var lights: Array = []
	var tints: Array = []
	var xf: Transform2D = main.get_viewport().get_canvas_transform()
	var zoom: float = main.camera.zoom.x
	for to in main.room_view.torches:
		if rect.grow(60).has_point(to["pos"]):
			var sp: Vector2 = xf * (to["pos"] as Vector2)
			lights.append(Vector4(sp.x, sp.y, 170.0 * zoom, 1.0))
			tints.append(Vector4(1.0, 0.75, 0.5, 1))
	var tf = main.tower_floor
	if tf != null:
		var sum := Vector2.ZERO
		var n := 0
		for t in tf.molten:
			var wp: Vector2 = main.room_view.room.position + (Vector2(t) + Vector2(0.5, 0.5)) * 40.0
			if rect.has_point(wp):
				sum += wp
				n += 1
		if n > 0:
			var sp: Vector2 = xf * (sum / n)
			lights.append(Vector4(sp.x, sp.y, 230.0 * zoom, 1.1))
			tints.append(Vector4(1.0, 0.6, 0.3, 1))
		for f in tf.furnaces:
			if rect.has_point(f["pos"]):
				var sp: Vector2 = xf * (f["pos"] as Vector2)
				lights.append(Vector4(sp.x, sp.y, 140.0 * zoom, 0.8))
				tints.append(Vector4(1.0, 0.6, 0.3, 1))
	var ps: Vector2 = xf * (feet[main.player] as Vector2)
	lights.append(Vector4(ps.x, ps.y, 110.0 * zoom, 0.5))
	tints.append(Vector4(1.0, 0.92, 0.8, 1))
	if not main.cache.is_empty() and not main.cache.get("taken", false) and rect.has_point(main.cache["pos"]):
		var cs: Vector2 = xf * (main.cache["pos"] as Vector2)
		lights.append(Vector4(cs.x, cs.y, 70.0 * zoom, 0.45))
		tints.append(Vector4(1.0, 0.95, 0.7, 1))
	mat.set_shader_parameter("lights", lights)
	mat.set_shader_parameter("tints", tints)
	mat.set_shader_parameter("count", lights.size())
	for i in 8:
		await process_frame
	await _shoot("tilted.png")
	quit(0)
