class_name Temple
extends RefCounted
## The Veeraraghava Swamy temple, its street arch and its tank, built only from openly licensed
## photographs (docs/temple-reference.md). The front faces of the arch and the entrance are the
## photographs themselves, so carvings and figures are as photographed; sizes are estimates and
## the sides and backs are plain. Not yet checked by the owner.

const PHOTOS := "res://data/photos/%s.photo" # WebP crops of Wikimedia Commons photos, CC BY-SA 4.0
const ARCH_AT := Vector2(197.0, 16.9) # across the approach street, just inside the main road
const ARCH_FACING := Vector2(0.9943, 0.106) # out along the street, towards the road
const ENTRANCE_Z := 2.0 # in line with the approach street; inferred
const GRANITE := Color("#8f877b")
const PAINT := Color("#a9928a") # plain mid-tone behind the painted tower
const ARCH_YELLOW := Color("#e6cf7a")
const ARCH_GREY := Color("#7d858f")
const CORNICE := Color("#b9a98a")
const DARK := Color("#2a241f")
const BANK := Color("#8c4a36")
const STRIPE_RED := Color("#a8362c")
const STRIPE_WHITE := Color("#e6e0d4")

## Outlines on the pavilion photo, as x, y pairs: tower and eaves, four front pillars, base, wire frame.
const PAVILION := [
	[170, 825, 150, 805, 188, 775, 188, 650, 195, 590, 215, 540, 232, 515, 250, 565, 280, 575, 290, 625,
		340, 640, 345, 590, 355, 500, 350, 430, 378, 370, 395, 330, 412, 320, 415, 250, 490, 215, 500, 195,
		490, 155, 512, 90, 525, 95, 540, 160, 525, 200, 605, 255, 610, 320, 655, 420, 672, 435, 670, 500,
		685, 580, 690, 640, 735, 635, 740, 565, 785, 510, 800, 530, 815, 600, 820, 660, 832, 730, 832, 775,
		860, 805, 825, 826],
	[192, 824, 298, 824, 298, 852, 262, 862, 262, 1108, 190, 1108, 192, 860],
	[325, 824, 465, 824, 465, 855, 422, 866, 422, 1048, 408, 1048, 408, 1108, 368, 1108, 372, 862, 325, 852],
	[570, 824, 692, 824, 692, 855, 662, 866, 662, 1108, 608, 1108, 610, 862, 570, 852],
	[745, 824, 828, 824, 830, 1112, 790, 1112, 790, 858, 748, 848],
	[40, 1232, 170, 1195, 180, 1125, 188, 1104, 375, 1104, 408, 1045, 610, 1045, 625, 1104, 835, 1108,
		850, 1175, 950, 1190, 970, 1232, 625, 1240, 622, 1250, 380, 1250, 376, 1240, 40, 1238],
	[478, 46, 486, 46, 486, 215, 478, 215],
	[550, 58, 562, 58, 562, 215, 550, 215],
	[488, 46, 566, 46, 566, 62, 488, 62],
]

var _town: Town


func _init(town: Town) -> void:
	_town = town


func temple(ring: PackedVector2Array, title: String) -> void:
	_compound_wall(ring)
	_entrance()
	_arch()
	_label("%s\nPartial model, not yet checked" % title, Vector3(58.0, 24.0, ENTRANCE_Z))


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
		_town._thick_wall(south, _on_edge(south, north, ENTRANCE_Z + 7.3), 5.0, 1.2, Color(GRANITE, 0.0))
		_town._thick_wall(_on_edge(south, north, ENTRANCE_Z - 7.3), north, 5.0, 1.2, Color(GRANITE, 0.0))


func _on_edge(a: Vector2, b: Vector2, z: float) -> Vector2:
	return a.lerp(b, inverse_lerp(a.y, b.y, z))


## East entrance: the gate, hall front and tower as one photographed face, with plain solid
## shapes behind for depth, each kept inside the photographed outline.
func _entrance() -> void:
	_box(Vector2(58.2, ENTRANCE_Z), Vector2(7.6, 12.6), 0.0, 7.6, PAINT.darkened(0.55), true)
	var base := 7.6
	for width: float in [7.0, 5.6, 4.2]:
		_box(Vector2(58.0, ENTRANCE_Z), Vector2(7.8, width), base, 2.4, PAINT, false)
		base += 2.4
	# Pixel positions below are on the photo scaled to 1200 x 1600.
	var at := Vector2(62.3, ENTRANCE_Z)
	var face := func(u: float, v: float, out: float) -> Vector3:
		return Vector3(at.x + out, (1485.0 - v) / 79.0, at.y + (625.0 - u) / 79.0)
	_photo("east_top", Rect2(55, 150, 1140, 825), PackedVector2Array([
		Vector2(58, 885), Vector2(112, 835), Vector2(105, 745), Vector2(130, 700), Vector2(175, 685),
		Vector2(215, 672), Vector2(262, 690), Vector2(265, 620), Vector2(300, 490), Vector2(355, 340),
		Vector2(375, 320), Vector2(372, 195), Vector2(410, 188), Vector2(410, 153), Vector2(732, 153),
		Vector2(732, 193), Vector2(772, 200), Vector2(775, 320), Vector2(808, 450), Vector2(855, 620),
		Vector2(862, 692), Vector2(940, 695), Vector2(968, 675), Vector2(1052, 683), Vector2(1078, 735),
		Vector2(1140, 765), Vector2(1135, 848), Vector2(1192, 892), Vector2(1135, 925),
		Vector2(1135, 975), Vector2(112, 975), Vector2(112, 915)]), face, 0.0)
	for grill: Array in [["east_grill_left", 95.0, 440.0], ["east_grill_right", 808.0, 1140.0]]:
		_photo(grill[0], Rect2(grill[1], 975, grill[2] - grill[1], 510), PackedVector2Array([
			Vector2(grill[1], 975), Vector2(grill[2], 975), Vector2(grill[2], 1485), Vector2(grill[1], 1485)]), face, 0.0)


## The arch over the approach street: three grey-blue pillars, the painted crown and both name
## boards. Pixel positions are on the arch photo scaled to 1600 x 1200.
func _arch() -> void:
	var along := Vector2(-ARCH_FACING.y, ARCH_FACING.x) # towards the viewer's left
	var face := func(u: float, v: float, out: float) -> Vector3:
		var p := ARCH_AT + along * (700.0 - u) / 100.0 + ARCH_FACING * out
		return Vector3(p.x, (1120.0 - v) / 100.0, p.y)
	_photo("arch_top", Rect2(0, 40, 1600, 430), PackedVector2Array([
		Vector2(0, 300), Vector2(65, 290), Vector2(85, 170), Vector2(130, 116), Vector2(178, 120),
		Vector2(232, 160), Vector2(236, 218), Vector2(280, 214), Vector2(320, 152), Vector2(372, 222),
		Vector2(420, 222), Vector2(455, 160), Vector2(510, 135), Vector2(565, 165), Vector2(592, 255),
		Vector2(660, 245), Vector2(695, 168), Vector2(735, 245), Vector2(795, 240), Vector2(793, 160),
		Vector2(880, 98), Vector2(912, 48), Vector2(958, 72), Vector2(952, 102), Vector2(1045, 170),
		Vector2(1045, 250), Vector2(1085, 232), Vector2(1113, 180), Vector2(1150, 248), Vector2(1215, 238),
		Vector2(1288, 158), Vector2(1372, 240), Vector2(1430, 238), Vector2(1460, 190), Vector2(1500, 248),
		Vector2(1540, 192), Vector2(1600, 172), Vector2(1600, 450), Vector2(0, 434)]), face, 0.6)
	_slab(face, 20.0, 1580.0, 300.0, 440.0, ARCH_YELLOW) # the beam, as seen from behind
	# The middle pillar has a door; the side pillars do not, and use the left pillar's picture.
	var middle := PackedVector2Array([Vector2(775, 475), Vector2(818, 448), Vector2(1025, 448), Vector2(1055, 478),
		Vector2(1025, 560), Vector2(1030, 880), Vector2(1072, 1090), Vector2(1072, 1120),
		Vector2(828, 1120), Vector2(838, 1000), Vector2(822, 600), Vector2(775, 560)])
	_photo("arch_pillar", Rect2(760, 430, 315, 690), middle, face, 0.6)
	_slab(face, 840.0, 1000.0, 440.0, 1120.0, ARCH_GREY)
	# The left pillar's outline, stretched down to the ground (people hide its foot in the photo)
	# and mirrored for the right pillar, which the photo cuts off.
	var shaft := PackedVector2Array([Vector2(45, 448), Vector2(195, 448), Vector2(198, 525), Vector2(172, 560),
		Vector2(170, 985), Vector2(75, 985), Vector2(80, 640), Vector2(45, 520)])
	for pillar: Array in [[95.0, 1.0], [1555.0, -1.0]]:
		var centre: float = pillar[0]
		var mirror: float = pillar[1]
		var side := func(u: float, v: float, out: float) -> Vector3:
			return face.call(centre + mirror * (u - 122.0), 448.0 + (v - 448.0) * 672.0 / 537.0, out)
		_photo("arch_side", Rect2(0, 448, 200, 537), shaft, side, 0.6)
		_slab(face, centre - mirror * 75.0, centre + mirror * 50.0, 440.0, 1120.0, ARCH_GREY)
	for panel: Array in [[135.0, 320.0], [475.0, 820.0], [1085.0, 1250.0], [1385.0, 1500.0]]:
		_photo("arch_gate", Rect2(panel[0], 978, panel[1] - panel[0], 142), PackedVector2Array([
			Vector2(panel[0], 978), Vector2(panel[1], 978), Vector2(panel[1], 1120), Vector2(panel[0], 1120)]), face, 0.0)


## A plain solid block behind a photographed face, given in that photo's pixels.
func _slab(face: Callable, left: float, right: float, top: float, bottom: float, colour: Color) -> void:
	var ring := PackedVector2Array()
	for corner: Array in [[left, -0.5], [right, -0.5], [right, 0.55], [left, 0.55]]:
		var p: Vector3 = face.call(corner[0], bottom, corner[1])
		ring.append(Vector2(p.x, p.z))
	var low: float = face.call(left, bottom, 0.0).y
	_town._prism(ring, low, face.call(left, top, 0.0).y - low, Color(colour, 0.0), low < 1.0)


## A flat outline carrying its part of a photograph, visible from the front only.
func _photo(name: String, area: Rect2, outline: PackedVector2Array, face: Callable, out: float, both_sides := false) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normal: Vector3 = (face.call(area.position.x, area.position.y, 1.0) - face.call(area.position.x, area.position.y, 0.0)).normalized()
	var indices := Geometry2D.triangulate_polygon(outline)
	for i in range(0, indices.size(), 3):
		var corners: Array = []
		var uv: Array = []
		for k in 3:
			var p := outline[indices[i + k]]
			corners.append(face.call(p.x, p.y, out))
			uv.append((p - area.position) / area.size)
		_town._tri(st, corners[0], corners[1], corners[2], normal, uv)
	var material := _town.photo_material(PHOTOS % name)
	if both_sides:
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(material)
	_town._instance(st.commit())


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


## The pavilion standing in the water: its photograph on a single upright face, so its pillars
## are as photographed. Pixel positions are on the photo scaled to 500 wide.
## The pavilion in the tank as one upright photograph (Tiruvallur9), with the background that shows
## between its pillars cut away. Positions are on the pavilion crop enlarged to 1000 x 1280.
func _pavilion(at: Vector2) -> void:
	var face := func(u: float, v: float, out: float) -> Vector3:
		return Vector3(at.x + (u - 505.0) / 68.0, (1232.0 - v) / 68.0, at.y + out)
	for part: Array in PAVILION:
		var outline := PackedVector2Array()
		for i in range(0, part.size(), 2):
			outline.append(Vector2(part[i], part[i + 1]))
		_photo("tank_pavilion", Rect2(0, 0, 1000, 1280), outline, face, 0.0, true)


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
