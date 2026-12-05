@tool
extends StaticBody2D

@export var size := Vector2(400, 96):
	set(value):
		size = value.max(Vector2(2, 2))
		if is_node_ready():
			_resize()
@export var hanging_rock := false:
	set(value):
		hanging_rock = value
		queue_redraw()


func _ready() -> void:
	_resize()


func _resize() -> void:
	$CollisionShape2D.position = size * 0.5
	var shape: RectangleShape2D = $CollisionShape2D.shape
	shape.size = size
	queue_redraw()


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(position.round())) + 257
	var columns := maxi(1, roundi(size.x / 61.0))
	var tiers := maxi(1, roundi(size.y / 47.0))
	var spacing := size / Vector2(columns, tiers)
	var previous: PackedVector2Array
	for row in range(tiers + 1):
		var points := PackedVector2Array()
		for column in range(columns + 1):
			var p := Vector2(column, row) * spacing
			if column > 0 and column < columns:
				p.x += spacing.x * rng.randf_range(-0.30, 0.30)
			if row > 0 and row < tiers:
				p.y += spacing.y * rng.randf_range(-0.19, 0.19)
			points.append(p)
		if row > 0:
			var depth := (row - 0.5) / float(tiers)
			var stone := Color("#384950").lerp(Color("#18232d"), depth)
			for c in columns:
				var mineral := rng.randf_range(-0.085, 0.10)
				var face := stone.lerp(Color("#a69b7d"), mineral)
				var a := previous[c]
				var b := previous[c + 1]
				var d := points[c]
				var e := points[c + 1]
				draw_colored_polygon(PackedVector2Array([a,b,d]), face)
				draw_colored_polygon(PackedVector2Array([b,e,d]), face.darkened(rng.randf_range(0.03, 0.12)))
				if c > 0 and rng.randf() < 0.34:
					draw_line(a, a.lerp(d, rng.randf_range(0.32, 0.88)), Color("#233038"), 1.4, true)
		previous = points

	if hanging_rock:
		var underside := PackedVector2Array()
		for c in range(columns + 1):
			var point := previous[c]
			var envelope := sin(PI * c / columns)
			point.y += minf(size.y, 125.0) * rng.randf_range(0.4, 1.05) * envelope
			underside.append(point)
		for c in columns:
			var left := previous[c]
			var right := previous[c + 1]
			if c > 0:
				draw_colored_polygon(PackedVector2Array([left, right, underside[c]]), Color("#26363d"))
			if c + 1 < columns:
				draw_colored_polygon(PackedVector2Array([right, underside[c + 1], underside[c]]), Color("#192831"))

	# A broken mineral seam immediately below the traversable edge.
	var top := minf(4.0, size.y * 0.20)
	draw_rect(Rect2(0.0, 0.0, size.x, top), Color("#778980"))
	var x := 0.0
	while x < size.x:
		var end := minf(x + rng.randf_range(18, 86), size.x)
		draw_line(Vector2(x, 0.5), Vector2(end, 0.5), Color("#a0ad97"), 1.0)
		x = end + rng.randf_range(4.0, 21.0)
