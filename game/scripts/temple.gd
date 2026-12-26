class_name Temple
extends RefCounted
## The Veeraraghava Swamy temple and its tank, built only from openly licensed photographs
## (docs/temple-reference.md). Counts come from the photos; sizes are estimates. Carvings,
## figures, deities and anything the photos do not show clearly are left out, not invented.
## Not yet checked by the owner.

const TIERS := 5 # storeys above the plain base
const KALASAMS := 7
const FRONT_PILLARS: Array[float] = [0.0, 0.287, 0.755, 1.0] # across the hall front, from the south
const ENTRANCE_Z := 2.0 # in line with the approach street; inferred
const GRANITE := Color("#8f877b")
const CREAM := Color("#d9cdae") # the tower's paint in the 2008 photos
const CORNICE := Color("#b9a98a")
const KALASAM := Color("#7a3b35")
const SIGN := Color("#2f7f9e")
const DARK := Color("#2a241f")
const BANK := Color("#8c4a36")
const STRIPE_RED := Color("#a8362c")
const STRIPE_WHITE := Color("#e6e0d4")

var _town: Town


func _init(town: Town) -> void:
	_town = town


func temple(ring: PackedVector2Array, title: String) -> void:
	_compound_wall(ring)
	_front_hall()
	_tower()
	_label("%s\nPartial model, not yet checked" % title, Vector3(52.0, 26.0, ENTRANCE_Z))


func tank(ring: PackedVector2Array) -> void:
	var inner: Array[PackedVector2Array] = Geometry2D.offset_polygon(ring, -4.0)
	if not inner.is_empty():
		_bank(ring, inner[0])
	_striped_wall(ring)
	_pavilion(_centre(ring))


## Granite wall on the mapped outline, open where the entrance is. Nothing inside is modelled.
func _compound_wall(ring: PackedVector2Array) -> void:
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var east := a.x > 50.0 and b.x > 50.0
		if not east:
			_town._thick_wall(a, b, 5.0, 1.2, Color(GRANITE, 0.0))
			continue
		var south := a if a.y > b.y else b
		var north := b if a.y > b.y else a
		_town._thick_wall(south, _on_edge(south, north, ENTRANCE_Z + 6.5), 5.0, 1.2, Color(GRANITE, 0.0))
		_town._thick_wall(_on_edge(south, north, ENTRANCE_Z - 6.5), north, 5.0, 1.2, Color(GRANITE, 0.0))


func _on_edge(a: Vector2, b: Vector2, z: float) -> Vector2:
	return a.lerp(b, inverse_lerp(a.y, b.y, z))


## Pillared hall in front of the tower: four pillars in the front row, the blue name board,
## the stone eave and the parapet. Rows behind, and all figures, are not modelled.
func _front_hall() -> void:
	var front := 62.0
	for fraction in FRONT_PILLARS:
		var z := ENTRANCE_Z + 4.8 - fraction * 9.6
		_box(Vector2(front, z), Vector2(0.55, 0.55), 0.0, 5.0, GRANITE, true)
	_box(Vector2(58.0, ENTRANCE_Z), Vector2(3.0, 10.4), 0.0, 5.0, DARK, true)
	_box(Vector2(59.6, ENTRANCE_Z), Vector2(6.0, 10.4), 5.6, 0.4, GRANITE, false)
	_box(Vector2(front + 0.35, ENTRANCE_Z), Vector2(0.15, 10.0), 5.0, 0.6, SIGN, false)
	_box(Vector2(59.6, ENTRANCE_Z), Vector2(5.4, 10.0), 6.0, 1.3, CREAM, false)
	_box(Vector2(front, ENTRANCE_Z), Vector2(0.8, 3.6), 7.3, 1.7, CREAM, false) # raised centre of the parapet


## Rajagopuram: plain base, five storeys, a barrel roof with horned ends and seven kalasams.
func _tower() -> void:
	var centre := Vector2(52.5, ENTRANCE_Z)
	var base := 6.0
	var storey := 2.4
	_box(centre, Vector2(8.0, 13.0), 0.0, base, GRANITE, true)
	_box(centre + Vector2(4.02, 0), Vector2(0.1, 2.6), 0.0, 3.6, DARK, false) # passage
	for tier in TIERS:
		var t := float(tier) / (TIERS - 1)
		var size := Vector2(lerpf(7.6, 4.8, t), lerpf(12.6, 8.4, t))
		var bottom := base + tier * storey
		_box(centre, size, bottom, storey - 0.35, CREAM, false)
		_box(centre, size + Vector2(0.5, 0.5), bottom + storey - 0.35, 0.35, CORNICE, false)
		# Central openings: the top two storeys on the east face, the top three on the west.
		for face: float in [1.0, -1.0]:
			if tier >= (TIERS - 2 if face > 0 else TIERS - 3):
				_box(centre + Vector2(face * size.x / 2, 0), Vector2(0.1, 0.9), bottom + 0.3, 1.4, DARK, false)
	var roof := base + TIERS * storey
	for step in 4:
		var depth := 4.4 * cos(step * 0.36)
		_box(centre, Vector2(depth, 8.0), roof + step * 0.55, 0.55, CREAM, false)
	var ridge := roof + 2.2
	for end: float in [-1.0, 1.0]:
		_box(centre + Vector2(0, end * 4.2), Vector2(1.8, 0.5), roof, 3.4, CREAM, false)
	for i in KALASAMS:
		var at := centre + Vector2(0, lerpf(-3.2, 3.2, float(i) / (KALASAMS - 1)))
		_box(at, Vector2(0.25, 0.25), ridge, 0.35, KALASAM, false)
		_box(at, Vector2(0.55, 0.55), ridge + 0.35, 0.55, KALASAM, false)
		_box(at, Vector2(0.14, 0.14), ridge + 0.9, 0.5, KALASAM, false)


## Red-brown sides sloping to the water. The individual steps and the railing are not modelled.
func _bank(outer: PackedVector2Array, inner: PackedVector2Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in outer.size():
		var a := outer[i]
		var b := outer[(i + 1) % outer.size()]
		var c := _nearest(inner, b)
		var d := _nearest(inner, a)
		for corners: Array in [[a, b, c], [a, c, d]]:
			_town._tri(st, _low(corners[0]), _low(corners[1]), _low(corners[2]), Vector3.UP)
	var material := StandardMaterial3D.new()
	material.albedo_color = BANK
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(material)
	_town._instance(st.commit())


func _low(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.09, p.y)


func _nearest(ring: PackedVector2Array, to: Vector2) -> Vector2:
	var best := ring[0]
	for p in ring:
		if p.distance_squared_to(to) < best.distance_squared_to(to):
			best = p
	return best


## Low wall round the tank painted in red and white upright stripes.
func _striped_wall(ring: PackedVector2Array) -> void:
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		_town._barrier(a, b)
		var count := maxi(1, roundi(a.distance_to(b) / 0.8))
		var side := (b - a).normalized().orthogonal() * 0.2
		for s in count:
			var from := a.lerp(b, float(s) / count)
			var to := a.lerp(b, float(s + 1) / count)
			var colour := STRIPE_RED if s % 2 == 0 else STRIPE_WHITE
			_town._prism(PackedVector2Array([from - side, to - side, to + side, from + side]), 0.0, 1.5, Color(colour, 0.0), false)


## The pavilion standing in the water. Its pillars cannot be counted in the open photos, so the
## pillared storey is one plain block.
func _pavilion(at: Vector2) -> void:
	_box(at, Vector2(12.0, 12.0), 0.0, 0.5, GRANITE, false)
	_box(at, Vector2(10.0, 10.0), 0.5, 0.9, GRANITE, false)
	_box(at, Vector2(7.6, 7.6), 1.4, 4.2, GRANITE, false)
	_box(at, Vector2(9.6, 9.6), 5.6, 0.5, CORNICE, false)
	_box(at, Vector2(7.2, 7.2), 6.1, 1.8, CORNICE, false)
	_box(at, Vector2(5.0, 5.0), 7.9, 1.7, CORNICE, false)
	_box(at, Vector2(2.6, 2.6), 9.6, 1.1, CORNICE, false)
	_box(at, Vector2(0.6, 0.6), 10.7, 1.2, Color("#c9a13b"), false)


func _centre(ring: PackedVector2Array) -> Vector2:
	# Area-weighted, so closely spaced outline points do not pull the pavilion to one side.
	var sum := Vector2.ZERO
	var area := 0.0
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var cross := a.cross(b)
		sum += (a + b) * cross
		area += cross
	return sum / (3.0 * area)


## A plain rectangle: size is (east-west, north-south). Alpha 0 means no windows.
func _box(at: Vector2, size: Vector2, base: float, height: float, colour: Color, solid: bool) -> void:
	var h := size / 2
	var ring := PackedVector2Array([at - h, at + Vector2(h.x, -h.y), at + h, at + Vector2(-h.x, h.y)])
	_town._prism(ring, base, height, Color(colour, 0.0), solid)


func _label(text: String, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = at
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.03
	label.outline_size = 10
	label.visibility_range_end = 250.0
	_town.add_child(label)
