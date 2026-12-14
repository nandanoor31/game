extends Node3D
## Tampilan 3D kotak misteri, peluru, jebakan, perisai, dan efek serangan.

const Race := preload("res://race.gd")
const W := preload("res://world3d.gd")

var race: RefCounted
var otters: Array
var box_nodes: Array = []
var live := {}              # nomor peluru/jebakan -> node
var shields: Array = []


func setup(r: RefCounted, list: Array) -> void:
	race = r
	otters = list
	for b in race.boxes:
		var n := Node3D.new()
		n.position = W.at(b[0], b[1], 1.4)
		add_child(n)
		var cube := W.add(n, W.box(1.5, 1.5, 1.5), Color(1.0, 0.72, 0.1, 0.85))
		cube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for side in [1.0, -1.0]:
			var q := Label3D.new()
			q.text = "?"
			q.font_size = 160
			q.pixel_size = 0.008
			q.outline_size = 36
			q.position.z = side * 0.77
			q.rotation.y = 0.0 if side > 0.0 else PI
			n.add_child(q)
		box_nodes.append(n)
	for o in otters:
		var s := W.add(o["root"], W.ball(1.9), Color(1.0, 0.85, 0.2, 0.35), Vector3(0, 1.3, 0))
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.visible = false
		shields.append(s)


func _make(kind: int) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	match kind:
		Race.Item.RUDAL:
			var flat := Vector3(-PI / 2.0, 0, 0)
			W.add(n, W.cone(0.45, 0.45, 2.0), Color(0.9, 0.2, 0.2), Vector3.ZERO, Vector3.ONE, flat)
			W.add(n, W.cone(0.45, 0.0, 0.8), Color.WHITE, Vector3(0, 0, -1.4), Vector3.ONE, flat)
			W.add(n, W.ball(0.4, 8), Color(1.0, 0.6, 0.0), Vector3(0, 0, 1.3), Vector3(1, 1, 2.2))
		Race.Item.BATU:
			W.add(n, W.ball(0.8, 7), Color(0.45, 0.45, 0.52))
		Race.Item.PISANG:
			for k in 3:
				var a := k * TAU / 3.0
				W.add(n, W.ball(0.45, 8), Color(1.0, 0.87, 0.1), Vector3(cos(a) * 0.6, 0.1, sin(a) * 0.6),
						Vector3(1.7, 0.35, 0.7), Vector3(0, -a, 0))
			W.add(n, W.cone(0.2, 0.08, 0.8), Color(0.75, 0.55, 0.1), Vector3(0, 0.4, 0))
		_:
			W.add(n, W.ball(1.5, 10), Color(0.45, 0.28, 0.16), Vector3.ZERO, Vector3(1.2, 0.14, 1.2))
			W.add(n, W.ball(0.5, 8), Color(0.56, 0.36, 0.2), Vector3(0.5, 0.15, 0.3), Vector3(1, 0.5, 1))
	return n


func update(t: float) -> void:
	for i in race.boxes.size():
		var b: Array = race.boxes[i]
		var n: Node3D = box_nodes[i]
		n.visible = b[2] <= 0.0 and absf(b[0] - race.player.d - 60.0) < 100.0
		if n.visible:
			n.rotation.y = sin(t * 1.5 + i) * 0.5
			n.position.y = W.surf(b[0], b[1]) + 1.4 + sin(t * 3.0 + i) * 0.2
	var seen := {}
	for s in race.shots:
		seen[s[0]] = true
		if not live.has(s[0]):
			live[s[0]] = _make(s[1])
		var n: Node3D = live[s[0]]
		n.position = W.at(s[2], s[3], 1.2)
		if s[1] == Race.Item.BATU:
			n.rotation.x = -t * 12.0
	for p in race.traps:
		seen[p[0]] = true
		if not live.has(p[0]):
			live[p[0]] = _make(p[1])
			live[p[0]].position = W.at(p[2], p[3], 0.12)
	for id in live.keys():
		if not seen.has(id):
			_puff(live[id].position)
			live[id].queue_free()
			live.erase(id)
	for i in shields.size():
		var r: RefCounted = race.racers[i]
		shields[i].visible = r.shield > 0.0
		if r.stun > 0.0 or r.slip > 0.0:
			otters[i]["root"].rotation.y += (r.stun + r.slip) * 9.0


## Ledakan salju kecil.
func _puff(pos: Vector3, size := 2.5) -> void:
	var m := W.add(self, W.ball(0.5, 10), Color(1, 1, 1, 0.7), pos)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3.ONE * size * 2.0, 0.25)
	tw.tween_callback(m.queue_free)


func blast(i: int) -> void:
	_puff(otters[i]["root"].position + Vector3(0, 1, 0), 3.5)
