class_name ShaderWarmup
extends Node3D
## Draws one of everything (enemies, hazards, pickups, FX, every cached material) right in front of
## the camera for a few frames behind an opaque "Calibrating" overlay, so OpenGL compiles each
## shader variant during the load instead of mid-fight. The PC benchmark showed ~10 s of sub-40 FPS
## stutter after each deck loaded on the Fast (Compatibility) renderer without this.

const FRAMES := 6

var level: Node
var overlay: CanvasLayer
var _left := FRAMES

static func enabled() -> bool:
	return DisplayServer.get_name() != "headless"

func _ready() -> void:
	overlay = CanvasLayer.new()
	overlay.layer = 100
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.025, 0.03)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(bg)
	var lbl := Label.new()
	lbl.text = "CALIBRATING DECK…"
	lbl.set_anchors_preset(Control.PRESET_CENTER)
	lbl.add_theme_font_size_override("font_size", 28)
	lbl.add_theme_color_override("font_color", Color(0.6, 0.8, 1.0))
	overlay.add_child(lbl)
	get_tree().root.add_child(overlay)
	position = Vector3(0, -0.3, -3.0)
	_populate()

func _populate() -> void:
	var x := -2.4
	# enemies: built visuals only, AI off and out of every gameplay group
	for kind in Director.SPAWN_SCRIPTS:
		var e: Enemy = Director.SPAWN_SCRIPTS[kind].new()
		e.setup(kind, 0, level, true)
		e.process_mode = Node.PROCESS_MODE_DISABLED
		e.collision_layer = 0
		add_child(e)
		e.remove_from_group("enemies")
		e.position = Vector3(x, -1.0, 0)
		e.scale = Vector3.ONE * 0.4
		x += 0.8
		for b in [1, 2]:
			if e.shield_mesh:
				var s := MeshInstance3D.new()
				s.mesh = e.shield_mesh.mesh
				s.material_override = Meshes.shield_material(b)
				s.position = Vector3(x, 0.4 * b, 0)
				s.scale = Vector3.ONE * 0.2
				add_child(s)
	for k in [&"repair", &"plating", &"ammo", &"charge", &"tuning"]:
		var p := Pickup.new()
		p.kind = k
		p.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(p)
		p.position = Vector3(x, 0.5, 0)
		p.scale = Vector3.ONE * 0.5
		x += 0.4
	for h in [Canister.new(), SteamVent.new(), ShockFloor.new()]:
		h.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(h)
		h.position = Vector3(x, -1.0, -1.0)
		h.scale = Vector3.ONE * 0.3
		if h is StaticBody3D:
			(h as StaticBody3D).collision_layer = 0
			h.remove_from_group("canisters")
		x += 1.0
	# every material variant created so far, plus the lit ones FX/hazards switch to later
	Meshes.mat(Color(0.5, 0.85, 1.0), 6.0)
	Meshes.mat(Color(1.0, 0.6, 0.3), 5.0, true)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.1, 0.1)
	var i := 0
	for key in Meshes._mat_cache:
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.material_override = Meshes._mat_cache[key]
		mi.position = Vector3(-2.0 + (i % 40) * 0.1, 1.0 + (i / 40) * 0.1, 0)
		add_child(mi)
		i += 1
	# particle / FX paths (they free themselves)
	var at := global_position + Vector3.UP * 0.5
	FX.impact(self, at, Vector3.BACK)
	FX.smoke(self, at, Color(0.5, 0.5, 0.5, 0.5), 2, 0.3, 0.3)
	FX.casing(self, at, Vector3.RIGHT)
	FX.explosion(self, at, 0.5, Color(1.0, 0.5, 0.2))
	FX.tracer(self, at, at + Vector3.RIGHT, Color.WHITE)
	FX.spark(self, at, Color.WHITE)
	FX.shards(self, at, Color.WHITE, 2)
	FX.ring(self, at, 0.5, Color.WHITE)

func _process(_delta: float) -> void:
	_left -= 1
	if _left <= 0:
		overlay.queue_free()
		queue_free()
