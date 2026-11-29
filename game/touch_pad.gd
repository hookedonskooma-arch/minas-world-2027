extends Control

var stick := Vector2.ZERO
var finger := -1
var action_fingers := {}

signal action(name: String)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visibility_changed.connect(reset)
	resized.connect(queue_redraw)

func reset() -> void:
	finger = -1
	stick = Vector2.ZERO
	action_fingers.clear()
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		reset()

func center() -> Vector2:
	return Vector2(106,size.y-112)

func action_rect(index: int) -> Rect2:
	return Rect2(size.x-180-(index%2)*146,size.y-85-floori(index*.5)*69,132,58)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event is InputEventScreenTouch:
		var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if event.pressed:
			if finger < 0 and at.distance_to(center()) < 90:
				finger = event.index
				update_stick(at)
			else:
				for i in 4:
					if action_rect(i).has_point(at):
						action_fingers[event.index] = i
						queue_redraw()
						break
		elif event.index == finger:
			finger = -1
			stick = Vector2.ZERO
			queue_redraw()
		elif action_fingers.has(event.index):
			var slot: int = action_fingers[event.index]
			action_fingers.erase(event.index)
			if not event.canceled and action_rect(slot).has_point(at):
				action.emit(["interact","notebook","build","remove"][slot])
			queue_redraw()
	elif event is InputEventScreenDrag and event.index == finger:
		update_stick(get_global_transform_with_canvas().affine_inverse() * event.position)

func update_stick(at: Vector2) -> void:
	var raw := (at-center())/60.0
	stick = raw.limit_length()
	if stick.length() < .12: stick = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	var base := Color("#50364f")
	base.a = .74
	draw_circle(center(),78,base,true,-1,true)
	draw_arc(center(),78,0,TAU,56,Color("#fbc7d9"),3,true)
	draw_circle(center()+stick*54,29,Color("#f8bad3"),true,-1,true)
	var font: Font = get_theme_default_font()
	var labels := ["Interact","Notebook","Build / Place","Remove"]
	for i in 4:
		var rect := action_rect(i)
		var paper := StyleBoxFlat.new()
		paper.set_corner_radius_all(18)
		paper.bg_color = Color("#87516c") if not i in action_fingers.values() else Color("#bb6b95")
		draw_style_box(paper,rect)
		var label := tr(labels[i])
		var width := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
		draw_string(font,rect.position+Vector2((rect.size.x-width)/2,35),label,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color.WHITE)
