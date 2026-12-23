class_name Fx
extends Node2D
## Sparks, explosions, shock rings and lightning.

const MAX_PARTICLES := 500


class Particle:
	var pos: Vector2
	var vel: Vector2
	var life: float
	var span: float
	var size: float
	var color: Color


var _particles: Array[Particle] = []
var _rings: Array[Dictionary] = []
var _bolts: Array[Dictionary] = []


func clear() -> void:
	_particles.clear()
	_rings.clear()
	_bolts.clear()
	queue_redraw()


func burst(at: Vector2, color: Color, count: int, force: float) -> void:
	for i in count:
		if _particles.size() >= MAX_PARTICLES:
			return
		var p := Particle.new()
		p.pos = at
		p.vel = Vector2.from_angle(randf() * TAU) * force * randf_range(0.2, 1.0)
		p.span = randf_range(0.25, 0.7)
		p.life = p.span
		p.size = randf_range(2.0, 5.5)
		p.color = color.lerp(Color("ffd9a0"), randf() * 0.6)
		_particles.append(p)


func spark(at: Vector2, color: Color) -> void:
	burst(at, color, 2, 110.0)


func explosion(at: Vector2, color: Color, count: int, force: float) -> void:
	burst(at, color, count, force)
	ring(at, color, force * 0.32)


func ring(at: Vector2, color: Color, reach: float) -> void:
	_rings.append({"pos": at, "color": color, "reach": reach, "life": 1.0})


func bolt(from: Vector2, to: Vector2, color: Color) -> void:
	var points := PackedVector2Array([from])
	var side := (to - from).orthogonal().normalized()
	for i in range(1, 5):
		points.append(from.lerp(to, i / 5.0) + side * randf_range(-10, 10))
	points.append(to)
	_bolts.append({"points": points, "color": color, "life": 1.0})


func step(delta: float) -> void:
	var kept: Array[Particle] = []
	for p in _particles:
		p.life -= delta
		if p.life > 0.0:
			p.pos += p.vel * delta
			p.vel *= maxf(0.0, 1.0 - 2.5 * delta)
			kept.append(p)
	_particles = kept
	_fade(_rings, delta * 2.4)
	_fade(_bolts, delta * 8.0)
	queue_redraw()


func _fade(list: Array[Dictionary], amount: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		list[i].life -= amount
		if list[i].life <= 0.0:
			list.remove_at(i)


func _draw() -> void:
	for p in _particles:
		var fade := p.life / p.span
		Art.dot(self, p.pos, p.size * (0.5 + fade), Color(p.color, fade))
	for r in _rings:
		var grow := 1.0 - pow(float(r.life), 2.0)
		draw_arc(r.pos, maxf(1.0, float(r.reach) * grow), 0, TAU, 56, Color(r.color, r.life * 0.8), 3.0, true)
	for b in _bolts:
		draw_polyline(b.points, Color(b.color, b.life), 2.0, true)
