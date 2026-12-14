extends Node3D
## Tampilan 3D mode khusus: mahkota yang diperebutkan dan ombak air bah.

const Race := preload("res://race.gd")
const W := preload("res://world3d.gd")

var race: RefCounted
var crown: Node3D
var wave: Node3D
var foam: Array = []


func setup(r: RefCounted) -> void:
	race = r
	if race.kind == Race.Mode.MAHKOTA:
		crown = Node3D.new()
		add_child(crown)
		var gold := Color(1.0, 0.80, 0.08)
		W.add(crown, W.cone(0.75, 0.9, 0.55, 14), gold)
		for i in 6:
			var a := i * TAU / 6.0
			W.add(crown, W.cone(0.24, 0.0, 0.7, 6), gold, Vector3(cos(a) * 0.76, 0.58, sin(a) * 0.76))
			W.add(crown, W.ball(0.13, 8), Color(0.95, 0.15, 0.3), Vector3(cos(a) * 0.82, 0.0, sin(a) * 0.82))
		var beam := W.add(crown, W.cone(0.5, 0.5, 14.0, 10), Color(1.0, 0.9, 0.3, 0.25), Vector3(0, 7.5, 0))
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.name = "sinar"
	elif race.kind == Race.Mode.OMBAK:
		wave = Node3D.new()
		add_child(wave)
		for i in 15:
			var x := -14.0 + i * 2.0
			var body := W.add(wave, W.ball(1.2, 10), Color(0.08, 0.42, 0.85, 0.72), Vector3(x, 0.1, 0.6))
			var top := W.add(wave, W.ball(0.45, 8), Color(0.93, 0.98, 1.0, 0.85), Vector3(x + 0.6, 1.3, 0.0))
			foam.append([body, top])


func update(t: float) -> void:
	if crown:
		var big: bool = race.crown < 0
		if big:
			crown.position = W.at(race.crown_d, race.crown_x, 2.0 + sin(t * 3.0) * 0.3)
			crown.scale = Vector3.ONE * 1.3
		else:
			var r: RefCounted = race.racers[race.crown]
			crown.position = W.at(r.d, r.x, r.h + 4.6 + sin(t * 4.0) * 0.15)
			crown.scale = Vector3.ONE * 0.7
		crown.rotation.y = t * 2.5
		crown.get_node("sinar").visible = big
	if wave:
		var d: float = maxf(race.wave_d, 0.0)
		wave.position = W.at(d, 0.0, 0.0)
		wave.visible = race.phase == Race.Phase.RIDE and race.wave_d > 0.0
		for i in foam.size():
			var up := sin(t * 6.0 + i * 0.9) * 0.45
			foam[i][0].position.y = 0.1 + up * 0.6
			foam[i][1].position.y = 1.3 + up
