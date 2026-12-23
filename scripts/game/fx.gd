class_name Fx
extends Node2D
## Sparks, explosions, shock rings and lightning.

const MAX_PARTICLES := 500
const MAX_FLASHES := 60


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
var _flashes: Array[Dictionary] = []


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func clear() -> void:
	_particles.clear()
	_rings.clear()
	_bolts.clear()
	_flashes.clear()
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
	if Art.texture("fx/explosion") != null:
		_flash("fx/explosion", at, force * 0.24, 2.6)
	else:
		ring(at, color, force * 0.32)


## Small flash where a player shot lands.
func impact(at: Vector2) -> void:
	_flash("fx/impact", at, 17.0, 6.5)


func _flash(id: String, at: Vector2, half: float, speed: float) -> void:
	if _flashes.size() < MAX_FLASHES:
		_flashes.append({"id": id, "pos": at, "half": half, "speed": speed, "turn": randf() * TAU, "life": 1.0})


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
	for i in range(_flashes.size() - 1, -1, -1):
		_flashes[i].life -= delta * float(_flashes[i].speed)
		if _flashes[i].life <= 0.0:
			_flashes.remove_at(i)
	queue_redraw()


func _fade(list: Array[Dictionary], amount: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		list[i].life -= amount
		if list[i].life <= 0.0:
			list.remove_at(i)


func _draw() -> void:
	for f in _flashes:
		var tex := Art.texture(f.id)
		if tex != null:
			var half: float = f.half * (1.15 - 0.5 * float(f.life))
			draw_set_transform(f.pos, f.turn)
			draw_texture_rect(tex, Rect2(-half, -half, half * 2.0, half * 2.0), false,
				Color(1, 1, 1, minf(1.0, float(f.life) * 1.8)))
	draw_set_transform(Vector2.ZERO)
	var ring_art := Art.texture("fx/ring")
	for p in _particles:
		var fade := p.life / p.span
		Art.dot(self, p.pos, p.size * (0.5 + fade), Color(p.color, fade))
	for r in _rings:
		var grow := 1.0 - pow(float(r.life), 2.0)
		if ring_art != null:
			# The hoop sits at about 74% of the picture's half-width.
			var half := maxf(1.0, float(r.reach) * grow / 0.74)
			draw_texture_rect(ring_art, Rect2(r.pos - Vector2.ONE * half, Vector2.ONE * half * 2.0), false,
				Color(r.color, r.life))
			continue
		draw_arc(r.pos, maxf(1.0, float(r.reach) * grow), 0, TAU, 56, Color(r.color, r.life * 0.8), 3.0, true)
	for b in _bolts:
		draw_polyline(b.points, Color(b.color, b.life), 2.0, true)
