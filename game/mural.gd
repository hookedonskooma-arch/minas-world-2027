extends TextureRect

signal tool_active(active: bool)
signal stamped

enum Tool { BRUSH, SPRAY, HEART, STAR }
var tool := Tool.SPRAY
var latest := Vector2.ZERO
var spray_tick := 0.0
var random := RandomNumberGenerator.new()

var canvas := Image.create(600, 300, false, Image.FORMAT_RGBA8)
var ink := Color("#d54e8a")
var radius := 9
var previous := Vector2i(-1,-1)
var history: Array[Image] = []
var brush_down := false
var paint_finger := -1
var future: Array[Image] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	custom_minimum_size = Vector2(600,300)
	canvas.fill(Color("#fff1dc"))
	var path := "user://park-mural.png"
	if FileAccess.file_exists(path):
		var existing := Image.load_from_file(path)
		if existing != null and existing.get_size() == canvas.get_size():
			existing.convert(Image.FORMAT_RGBA8)
			canvas = existing
	texture = ImageTexture.create_from_image(canvas)
	mouse_exited.connect(func():
		if paint_finger < 0: end_stroke()
	)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event is InputEventScreenTouch:
		var local: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if event.pressed and paint_finger < 0 and Rect2(Vector2.ZERO,size).has_point(local):
			paint_finger = event.index
			begin_stroke(local)
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == paint_finger:
			end_stroke()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == paint_finger:
		var local: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if brush_down:
			latest = local.clamp(Vector2.ZERO,size-Vector2.ONE)
			stroke(latest)
		get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed: begin_stroke(event.position)
		else: end_stroke()
		accept_event()
	elif event is InputEventMouseMotion and brush_down and paint_finger < 0:
		latest = event.position
		stroke(latest)
		accept_event()

func begin_stroke(at: Vector2) -> void:
	checkpoint()
	latest = at
	if tool == Tool.HEART or tool == Tool.STAR:
		stamp(to_pixel(latest))
		stamped.emit()
	else:
		brush_down = true
		if tool == Tool.SPRAY: tool_active.emit(true)
		stroke(latest)

func _process(delta: float) -> void:
	if not brush_down or tool != Tool.SPRAY: return
	spray_tick += delta
	if spray_tick < .035: return
	spray_tick = 0.0
	spray(to_pixel(latest))
	texture.update(canvas)

func to_pixel(point: Vector2) -> Vector2i:
	return Vector2i(point / size * Vector2(canvas.get_size()))

func end_stroke() -> void:
	paint_finger = -1
	if brush_down and tool == Tool.SPRAY: tool_active.emit(false)
	brush_down = false
	previous = Vector2i(-1,-1)

func checkpoint() -> void:
	future.clear()
	history.push_back(canvas.duplicate())
	if history.size() > 16:
		history.pop_front()

func stroke(position_on_control: Vector2) -> void:
	var point := to_pixel(position_on_control)
	var start := previous if previous.x >= 0 else point
	var count := maxi(1,ceili(Vector2(start).distance_to(Vector2(point)) / 3))
	for i in range(count+1):
		var center := Vector2i(Vector2(start).lerp(Vector2(point),float(i)/count))
		if tool == Tool.SPRAY:
			spray(center)
		else:
			for y in range(maxi(0,center.y-radius),mini(canvas.get_height(),center.y+radius+1)):
				for x in range(maxi(0,center.x-radius),mini(canvas.get_width(),center.x+radius+1)):
					if Vector2i(x,y).distance_squared_to(center) <= radius*radius:
						canvas.set_pixel(x,y,ink)
	previous = point
	texture.update(canvas)

func undo() -> void:
	if not history.is_empty():
		future.push_back(canvas.duplicate())
		canvas = history.pop_back()
		texture.update(canvas)

func clear_paint() -> void:
	checkpoint()
	canvas.fill(Color("#fff1dc"))
	texture.update(canvas)

func save_mural() -> Error:
	end_stroke()
	return canvas.save_png("user://park-mural.png")


func redo() -> void:
	if not future.is_empty():
		history.push_back(canvas.duplicate())
		canvas = future.pop_back()
		texture.update(canvas)

func spray(center: Vector2i) -> void:
	var spread := float(radius) * 2.1
	for i in range(radius * 5):
		var offset := Vector2.from_angle(random.randf_range(0,TAU))
		offset *= pow(random.randf(),1.35) * spread
		var at := center + Vector2i(offset)
		if Rect2i(Vector2i.ZERO,canvas.get_size()).has_point(at):
			var opacity := .18 + .31 * (1.0-offset.length()/spread)
			canvas.set_pixelv(at,canvas.get_pixelv(at).lerp(ink,opacity))

func stamp(center: Vector2i) -> void:
	var reach := radius * 3
	var polygon := PackedVector2Array()
	if tool == Tool.STAR:
		for i in range(10):
			polygon.append(Vector2.from_angle(i*TAU/10-PI/2) * reach * (1.0 if i%2==0 else .43))
	for y in range(-reach,reach+1):
		for x in range(-reach,reach+1):
			var at := center + Vector2i(x,y)
			if not Rect2i(Vector2i.ZERO,canvas.get_size()).has_point(at): continue
			var part := Vector2(x,y)
			if tool == Tool.HEART:
				var uv := Vector2(x,-y)/float(reach)*1.28
				var edge := uv.length_squared()-1.0
				if edge*edge*edge-uv.x*uv.x*uv.y*uv.y*uv.y > 0.0: continue
			elif not Geometry2D.is_point_in_polygon(part,polygon): continue
			canvas.set_pixelv(at,ink)
	texture.update(canvas)
