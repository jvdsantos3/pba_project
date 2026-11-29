extends Node3D
















@export var length: = 10.0
@export var drop: = 0.7

@export var flat: = false

@export var art: = true

const Boulders: = preload("res://scripts/world/terrain/boulders.gd")
const LIP: = 0.1
const CREATURE_LAYER: = 2
const GROUND_LAYER: = 1
const FLAT_WALL: = 0.3
const FLAT_BANK: = 0.45



var wall_sink: StaticBody3D
var merged_art: = false

var _zone: Area3D
var _player: Node3D


func _ready() -> void :
	_build()
	if flat:
		add_to_group("flat_ledge")
	_zone.body_entered.connect( func(b): if b.is_in_group("player"): _player = b)
	_zone.body_exited.connect( func(b): if b == _player: _player = null)




func crossing(from: Vector3, to: Vector3) -> bool:
	return flat and to_local(from).z < 0.0 and to_local(to).z > 0.0


func _build() -> void :
	if flat:
		_build_flat()
		return

	Boulders.row(self, length, drop, hash(global_position), merged_art)

	_wall(CREATURE_LAYER, Vector3(length, 1.6, 0.2), Vector3(0, 0.8, -0.1))

	_zone = Area3D.new()
	var zs: = CollisionShape3D.new()
	var zb: = BoxShape3D.new()
	zb.size = Vector3(length, 2.0, 0.9)
	zs.shape = zb
	_zone.add_child(zs)
	_zone.position = Vector3(0, 1.0, -0.45)
	add_child(_zone)



func _build_flat() -> void :

	var bank: = Node3D.new()
	bank.position.y = FLAT_BANK
	if art:
		Boulders.row(bank, length, FLAT_BANK, hash(global_position), merged_art)
	add_child(bank)

	_wall(GROUND_LAYER | CREATURE_LAYER, Vector3(length, 1.6, FLAT_WALL), Vector3(0, 0.8, 0))

	_zone = Area3D.new()
	var zs: = CollisionShape3D.new()
	var zb: = BoxShape3D.new()
	zb.size = Vector3(length, 2.0, 0.9)
	zs.shape = zb
	_zone.add_child(zs)
	_zone.position = Vector3(0, 1.0, -0.45)
	add_child(_zone)




func _wall(layer: int, size: Vector3, at: Vector3) -> void :
	var cs: = CollisionShape3D.new()
	var sh: = BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	if wall_sink != null and wall_sink.collision_layer == layer:
		wall_sink.add_child(cs)
		cs.global_transform = global_transform * Transform3D(Basis.IDENTITY, at)
		return
	var sb: = StaticBody3D.new()
	sb.collision_layer = layer
	sb.collision_mask = 0
	sb.add_child(cs)
	sb.position = at
	add_child(sb)


func _physics_process(_d: float) -> void :
	if _player == null:
		return
	if _player.get("hopping") or not _player.get("controls_enabled"):
		return
	var input: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var dbg = _player.get("debug_move")
	if dbg is Vector2 and dbg != Vector2.ZERO:
		input = dbg
	var out: = global_transform.basis.z.normalized()
	if flat:

		if to_local(_player.global_position).z > 0.0:
			return
		if Vector2(out.x, out.z).dot(input) > 0.6:



			var side: float = to_local(_player.global_position).x
			var to: Vector3 = to_global(Vector3(side, 0.0, 1.3 + FLAT_WALL))
			to.y = Game.ground_y(to, global_position.y)
			_player.hop(to)
		return


	if _player.global_position.y < global_position.y - drop * 0.5:
		return
	if Vector2(out.x, out.z).dot(input) > 0.6:
		var to: Vector3 = _player.global_position + out * (LIP + 1.3)
		to.y = Game.ground_y(to, global_position.y - drop)
		_player.hop(to)
