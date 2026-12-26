extends RefCounted
## The signs over the shops on Main Street and the prices at the tills (the owner, 2026-12-26).
##  - Game Haven and the supermarket have painted boards like Mabel's (game/tools/blender/make_street_art.py: sign_game, sign_market); the white pixel letters and their boxes are cut out.
##  - The blank white band the pack hangs over every shop that is to let is gone; the two that are empty say so.
##  - Every till shows its own thing: the one that is open counts what is in the basket (Tills), the others are closed.
const M := preload("res://game/world/market_fixes.gd")
const S := preload("res://game/world/store_interiors.gd")
## shop -> what is cut out of its front (shop space: x0 x1 y0 y1 z0 z1), the board and where its middle is
const SPEC := {
	"GAME_SHOP": {"cut": [-2.9, 2.9, 3.5, 4.7, -0.3, 0.199], "sign": "SignGame", "at": Vector3(0, 4.1, 0.13), "glow": 0.55},
	"SUPERMARKET": {"cut": [-3.4, 3.4, 5.0, 6.05, -0.4, 0.099], "sign": "SignMarket", "at": Vector3(0, 5.52, 0.03), "glow": 0.5},
	"STOREFRONT_A": {"cut": [-5.6, 5.6, 3.7, 4.4, 0.0, 0.199]},
	"STOREFRONT_B": {"cut": [-9.1, 9.1, 3.7, 4.4, 0.0, 0.199]},
	"STOREFRONT_C": {"cut": [-10.6, 10.6, 3.7, 4.4, 0.0, 0.199], "sign": "SignLease", "at": Vector3(0, 4.02, 0.16), "glow": 0.12},
	"STOREFRONT_D": {"cut": [-10.1, 10.1, 3.7, 4.4, 0.0, 0.199], "sign": "SignLease", "at": Vector3(0, 4.02, 0.16), "glow": 0.12},
}


static func apply(world: Node) -> Dictionary:
	var report := {"cut": {}, "signs": 0}
	for id in SPEC:
		var b := world.get_node_or_null("Commercial/" + String(id)) as Node3D
		if b == null or b.get_node_or_null("ShopSign") != null:
			continue
		var spec: Dictionary = SPEC[id]
		var ext := b.find_child("*_Exterior", true, false) as MeshInstance3D
		if ext != null and ext.mesh != null:
			report["cut"][id] = M._cut(ext, b, [spec["cut"]])
		if not spec.has("sign"):
			continue
		var sg: MeshInstance3D = S._fixture(String(spec["sign"]))
		sg.name = "ShopSign"
		b.add_child(sg)
		sg.position = spec["at"]
		sg.rotation.y = PI
		var m := (sg.get_active_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D       # lit by the lamps above it: it can be read from across the street at night
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = float(spec["glow"])
		sg.material_override = m
		report["signs"] += 1
	return report


## The price on the pole of each till.
class Tills extends Node:
	const OPEN := 3                        ## lane 4
	const POLE := Vector3(1.16, 1.47, -0.04 + 0.0278)
	const PRICES := preload("res://game/world/store_merch.gd")
	var world: Node
	var labels: Array = []
	var game_label: Label3D
	var _paid_at := 0.0
	var _last := {"market": 0.0, "shop": 0.0}
	var _shown := {"market": 0.0, "shop": 0.0}
	var _t := 0.0

	func setup(w: Node) -> void:
		world = w
		for i in 4:
			var c := w.market.get_node_or_null("RebuiltFixtures/Checkout_%d" % (i + 1)) as Node3D
			if c:
				labels.append(_plate(c, POLE, Vector2(0.172, 0.054)))
		var g := w.game_shop.find_child("ShopCounter", true, false) as Node3D
		if g:
			game_label = _plate(g, Vector3(0.82, 1.235, -0.12 + 0.1441), Vector2(0.222, 0.072))

	## a dark pane over the painted number, and the figures on it
	func _plate(on: Node3D, at: Vector3, size: Vector2) -> Label3D:
		var q := QuadMesh.new()
		q.size = size
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.02, 0.05, 0.045)
		m.roughness = 0.3
		q.material = m
		var mi := MeshInstance3D.new()
		mi.name = "TillPane"
		mi.mesh = q
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		on.add_child(mi)
		mi.position = at
		var l := Label3D.new()
		l.name = "TillPrice"
		l.font = load("res://game/ui/fonts/oswald.ttf")
		l.font_size = 64
		l.outline_size = 0
		l.pixel_size = size.y * 0.72 / 64.0
		l.modulate = Color(0.35, 1.0, 0.78)
		l.shaded = false
		mi.add_child(l)
		l.position = Vector3(0, 0, 0.0015)
		return l

	func _process(delta: float) -> void:
		_t -= delta
		if _t > 0.0 or world == null:
			return
		_t = 0.25
		var dead: bool = Game.has_flag("p3_mist")
		for i in labels.size():
			(labels[i] as Label3D).text = "" if dead else _money("market") if i == OPEN else "CLOSED"
			(labels[i] as Label3D).modulate = Color(0.35, 1.0, 0.78) if i == OPEN else Color(1.0, 0.42, 0.3)
		if game_label:
			game_label.text = "" if dead else _money("shop")

	## what is in the basket; once it is paid for, the total stays up until the next customer
	func _money(store: String) -> String:
		var sum: float = PRICES.basket(store) if not world.unpaid(store).is_empty() else 0.0
		if sum > 0.0:
			_last[store] = sum
			_shown[store] = 25.0
		elif _shown[store] > 0.0:
			_shown[store] -= 0.25
			return "$%.2f" % _last[store]
		return "$%.2f" % sum
