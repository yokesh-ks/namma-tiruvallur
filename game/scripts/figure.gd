class_name Figure
extends Node3D
## A 1.72 m placeholder person with idle, walk and wave motion driven by speed (FR-14).

const STRIDE := 1.4 # metres covered by one full leg cycle

var speed := 0.0
var waving := false
var _phase := 0.0
var _clock := 0.0
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _torso: Node3D


func _init(shirt := Color("#2f5d8c"), skin := Color("#8a5a3c")) -> void:
	for side: int in [-1, 1]:
		_legs.append(_limb(Vector3(side * 0.12, 0.82, 0), 0.09, 0.82, Color("#35302c")))
		_arms.append(_limb(Vector3(side * 0.34, 1.34, 0), 0.065, 0.62, skin))
	_torso = Node3D.new()
	add_child(_torso)
	var body := CapsuleMesh.new()
	body.radius = 0.25
	body.height = 0.72
	_mesh(_torso, body, Vector3(0, 1.1, 0), shirt)
	var head := SphereMesh.new()
	head.radius = 0.15
	head.height = 0.3
	_mesh(_torso, head, Vector3(0, 1.57, 0), skin)
	var face := BoxMesh.new()
	face.size = Vector3(0.18, 0.05, 0.03)
	_mesh(_torso, face, Vector3(0, 1.59, -0.15), Color("#222222"))


func _process(delta: float) -> void:
	_clock += delta
	_phase = fmod(_phase + delta * speed / STRIDE * TAU, TAU)
	var swing := sin(_phase) * clampf(speed * 0.22, 0.0, 0.9) if speed > 0.05 else 0.0
	_legs[0].rotation.x = swing
	_legs[1].rotation.x = -swing
	_arms[0].rotation = Vector3(-swing * 0.8, 0, 0)
	_arms[1].rotation = Vector3(swing * 0.8, 0, 0)
	if waving and speed <= 0.05:
		_arms[1].rotation = Vector3(0, 0, 2.6 + sin(_clock * 8.0) * 0.3)
	_torso.position.y = sin(_clock * 1.8) * 0.008 if speed <= 0.05 else absf(sin(_phase)) * 0.03


## A limb hanging from a pivot, so rotating the pivot swings it from the hip or shoulder.
func _limb(at: Vector3, radius: float, length: float, color: Color) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	add_child(pivot)
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = length
	_mesh(pivot, mesh, Vector3(0, -length / 2, 0), color)
	return pivot


func _mesh(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
