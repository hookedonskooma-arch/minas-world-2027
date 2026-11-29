extends Node3D

const AVATAR_SHADER = preload("res://avatar.gdshader")
const HAIR := ["#e49aaf", "#9868df", "#613950", "#7fbc9c"]
const EYES := ["#aa854c", "#55a0e5", "#66a86f", "#9570c4"]
const SEED_SPOTS := [Vector3(1.5,0,3.8), Vector3(3.6,0,1.9), Vector3(-3.2,0,1.2)]
const FLOWER_BEDS := [Vector3(4.25,0,5.5), Vector3(5.35,0,5.5), Vector3(6.45,0,5.5)]
const MURAL = preload("res://mural.gd")
const CHIBITEK = preload("res://assets/chibitek.jpg")
const LOGO = preload("res://assets/minas-logo.jpg")
const ART_WALL := Vector3(7.3,0,.35)
const TOUCH_PAD = preload("res://touch_pad.gd")
const LOCALE = preload("res://mina_locale.gd")
const UI_FONT = preload("res://assets/NotoSansJP.ttf")
const PREFS := "user://mina-language.cfg"
const SAVE := "user://minas-town.json"
const CHARACTER = preload("res://assets/chibi-rigged.glb")
const OUTFITS := [
	null,
	preload("res://assets/lace-dress-fitted.glb"),
	preload("res://assets/raincoat-fitted.glb"),
	preload("res://assets/overalls-fitted.glb"),
]
const MASKS := [
	[], ["DefaultTop", "DefaultShorts", "UpperLegs", "MidLegs"],
	["DefaultShorts", "UpperLegs"], ["DefaultShorts", "UpperLegs", "MidLegs", "LowerLegs"],
]
const PALETTE := ["#e490af", "#83bcb0", "#aaa0dd", "#f0b87e", "#82b6d9"]
const DECOR := ["Flowers", "Tree", "Bench", "Lamp"]
const HOME := Vector3(-5, 0, -5)
const SCHOOL := Vector3(5, 0, -5)
const PARK := Vector3(5, 0, 4)
const ENTRY := Vector3(0, 0, 3.8)
const CLASSROOM := Vector3(45, 0, 3)
const INSIDE := Vector3(32, 0, 3)
const BUILDINGS := [HOME, SCHOOL]
const OUTFIT_NAMES := ["Mint starter set", "White lace dress", "Mint raincoat", "Lavender overalls"]

var player: Node3D
var skeleton: Skeleton3D
var avatar: Node3D
var camera: Camera3D
var reticle: MeshInstance3D
var spots: Node3D
var house_material: StandardMaterial3D
var ui: VBoxContainer
var status: Label
var location_hint: Label
var town_title: Label
var town_field: LineEdit
var outfit_picker: OptionButton
var color_picker: OptionButton
var decor_picker: OptionButton
var mode_button: Button
var world_sound: AudioStreamPlayer
var save_sound: AudioStreamPlayer
var voice: AudioStreamPlayer
var garment_nodes: Array[Node] = []
var pieces := {}
var indoors := false
var build_mode := false
var wardrobe_view := false
var view_button: Button
var cursor_cell := Vector3.ZERO
var build_kind := 0
var color_id := 0
var outfit := 0
var town_name := "Mina’s Town"
var gait := 0.0
var room_center := 32.0
var appearance: ShaderMaterial
var hair_picker: OptionButton
var eye_picker: OptionButton
var hair := 0
var eyes := 0
var park_count := 0
var status_timer := 0.0
var playing := false
var touch_pad: Control
var touch_enabled := false
var welcome: AudioStreamPlayer
var profiles: Array[Dictionary] = []
var active_profile := 0
var profile_name := "Mina"
var profile_picker: OptionButton
var name_field: LineEdit
var tint_picker: OptionButton
var accessory_picker: OptionButton
var outfit_tint := 0
var accessory := 0
var worn_accessory: Node3D
var preview_turn := 0.0
const TINTS := [Color.WHITE,Color("#f7acd9"),Color("#8cafef"),Color("#c199ef")]
const LOOKS := [[1,1,3,1,1],[3,2,1,2,2],[2,3,2,0,3]]
var language := 0
var ui_theme: Theme
var title_card: PanelContainer
var title_settings: VBoxContainer
var notebook: PanelContainer
var prompts: PanelContainer
var page_list: TabContainer
var garden_note: Label
var seeds := 0
var collected: Array[int] = []
var planted: Array[int] = []
var seed_nodes: Array[Node3D] = []
var living_leaves: Array[Node3D] = []
var scene_clock := 0.0
var studio: PanelContainer
var mural: TextureRect
var mural_surface: StandardMaterial3D
var beat: AudioStreamPlayer
var menu_tap: AudioStreamPlayer
var spray_hiss: AudioStreamPlayer
var can_shake: AudioStreamPlayer
var sound_on := true
var drift_on := true

func _ready() -> void:
	LOCALE.register()
	var preferences := ConfigFile.new()
	if preferences.load(PREFS) == OK:
		language = clampi(int(preferences.get_value("language","choice",0)),0,2)
	apply_language(language)
	if TranslationServer.get_locale() == "ja": town_name = tr("Mina’s Town")
	ui_theme = Theme.new()
	var ui_font := FontVariation.new()
	ui_font.base_font = UI_FONT
	ui_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 500}
	ui_theme.default_font = ui_font
	touch_enabled = OS.has_feature("ios") or DisplayServer.is_touchscreen_available() or "--touch-controls" in OS.get_cmdline_user_args()
	make_town()
	make_avatar()
	make_ui()
	world_sound = make_audio(preload("res://assets/block-placement-take-2.wav"), -12)
	save_sound = make_audio(preload("res://assets/town-saved-take-2.wav"), -12)
	voice = make_audio(preload("res://assets/town-guide-take-2.wav"), -10)
	restore()
	make_garden()
	make_title()
	make_studio()
	make_touch_pad()
	welcome = make_audio(preload("res://assets/mina-ja-welcome.wav"),-7)
	setup_graffiti_audio()
	refresh_garden()
	apply_sound()
	select_profile(active_profile)
	update_title()
	apply_color()
	apply_appearance()
	camera.position = player.position + Vector3(0, 7.4, 8.8)
	camera.look_at(player.position + Vector3.UP * .55)
	say("Welcome! Make the town yours.")

func _process(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(studio):
		return
	scene_clock += delta
	for i in living_leaves.size():
		living_leaves[i].rotation.z = sin(scene_clock * 1.14 + i * .66) * .075
	for i in seed_nodes.size():
		seed_nodes[i].position.y = .24 + sin(scene_clock * 2.1 + i) * .07
		seed_nodes[i].rotation.y = scene_clock * .8
	if not playing:
		var sway := sin(scene_clock * .25) if drift_on else 0.0
		camera.position = Vector3(5.8 + sway * 1.15, 6.5, 9.2 - sway * .45)
		camera.look_at(Vector3(2.2,.55,-.45))
		animate_walk(false)
		return
	if studio.visible:
		return
	var move := Vector2.ZERO
	if not wardrobe_view and not get_viewport().gui_get_focus_owner() is LineEdit and not Input.is_key_pressed(KEY_CTRL):
		move.x = float(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		move.y = float(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	if touch_enabled and touch_pad.visible and not wardrobe_view:
		move += touch_pad.stick
	var moving := move.length_squared() > 0.0
	if moving:
		move = move.limit_length()
		var target := player.position + Vector3(move.x, 0, move.y) * delta * 3.8
		if indoors:
			target.x = clampf(target.x, room_center-3.7, room_center+3.7)
			target.z = clampf(target.z, -3.7, 3.65)
		else:
			target.x = clampf(target.x, -10.4, 10.4)
			target.z = clampf(target.z, -8.4, 8.4)
			for center in BUILDINGS:
				if absf(target.x-center.x) < 2.2 and absf(target.z-center.z) < 1.65:
					target = player.position
					break
		player.position = target
		player.rotation.y = lerp_angle(player.rotation.y, atan2(move.x, move.y), minf(delta * 13, 1))
	gait += delta * (10.0 if moving else 2.5)
	animate_walk(moving)
	var zoom := Vector3(0, 5.6, 6.8) if indoors else Vector3(0, 6.3, 7.7)
	if wardrobe_view:
		zoom = Vector3(.0, 1.12, 2.65).rotated(Vector3.UP, player.rotation.y + preview_turn)
	camera.position = camera.position.lerp(player.position + zoom, minf(delta * 6, 1))
	camera.look_at(player.position + Vector3.UP * (.69 if wardrobe_view else .58))
	var forward := Vector3(sin(player.rotation.y), 0, cos(player.rotation.y))
	var ahead := player.position + forward * 1.55
	cursor_cell = Vector3(roundf(ahead.x), .02, roundf(ahead.z))
	reticle.position = cursor_cell + Vector3.UP * .035
	reticle.visible = build_mode
	(reticle.material_override as StandardMaterial3D).albedo_color = Color("#a4edaf") if editable(cursor_cell) else Color("#ed9492")
	var place := nearby()
	location_hint.text = "E  Leave the room" if indoors else ("E  Visit " + place if place != "" else "Find the house, school, or park")
	if near_mural():
		location_hint.text = "E  Paint the park mural"
	var activity := garden_action()
	if not activity.is_empty() and not build_mode:
		location_hint.text = activity
	if wardrobe_view:
		location_hint.text = "Try on an outfit or change colors     Esc  Back"
	if build_mode:
		location_hint.text = "Space  Place or replace     X  Remove     B  Finish decorating"
	if touch_enabled:
		match location_hint.text:
			"E  Leave the room": location_hint.text = "Tap Interact to leave the room"
			"E  Paint the park mural": location_hint.text = "Tap Interact to paint the park mural"
			"E  Pick up a seed": location_hint.text = "Tap Interact to pick up a seed"
			"E  Plant a seed": location_hint.text = "Tap Interact to plant a seed"
			"Space  Place or replace     X  Remove     B  Finish decorating":
				location_hint.text = "Tap Build / Place to decorate. Tap Interact to finish."
			"Try on an outfit or change colors     Esc  Back":
				location_hint.text = "Try on an outfit or change colors"
			_:
				if location_hint.text.begins_with("E  Visit "):
					location_hint.text = tr("Tap Interact to visit %s") % tr(place)
	if not touch_enabled and location_hint.text.begins_with("E  Visit "):
		location_hint.text = tr("E  Visit %s") % tr(place)
	status_timer = maxf(0, status_timer - delta)
	status.visible = status_timer > 0

func _input(event: InputEvent) -> void:
	if playing and is_instance_valid(studio) and not studio.visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB:
		notebook.visible = not notebook.visible
		get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if not playing:
		if event.keycode == KEY_ENTER and not title_settings.visible:
			start_play()
		return
	if studio.visible:
		if event.keycode == KEY_ESCAPE:
			close_studio()
		return
	match event.keycode:
		KEY_B: set_build(not build_mode)
		KEY_ESCAPE:
			if wardrobe_view: toggle_wardrobe()
		KEY_E: visit()
		KEY_SPACE:
			if build_mode: place_decoration(false)
		KEY_X:
			if build_mode: place_decoration(true)
		KEY_1: choose_outfit(0)
		KEY_2: choose_outfit(1)
		KEY_3: choose_outfit(2)
		KEY_4: choose_outfit(3)
		KEY_S:
			if event.ctrl_pressed: save_town(true)

func make_avatar() -> void:
	player = Node3D.new()
	add_child(player)
	player.position = ENTRY
	player.scale = Vector3.ONE * 1.32
	avatar = CHARACTER.instantiate()
	player.add_child(avatar)
	var core := avatar.find_child("AvatarCore", true, false) as MeshInstance3D
	var base := core.mesh.surface_get_material(0) as StandardMaterial3D
	appearance = ShaderMaterial.new()
	appearance.shader = AVATAR_SHADER
	appearance.set_shader_parameter("avatar_texture", base.albedo_texture)
	core.material_override = appearance
	skeleton = avatar.find_children("*", "Skeleton3D", true, false)[0]
	camera = Camera3D.new()
	camera.fov = 50
	camera.current = true
	add_child(camera)

func animate_walk(moving: bool) -> void:
	var swing := sin(gait) * (.29 if moving else .02)
	pose("Thigh_L", swing)
	pose("Thigh_R", -swing)
	pose("Shin_L", maxf(0, -swing) * .85)
	pose("Shin_R", maxf(0, swing) * .85)
	pose("UpperArm_L", -swing * .55)
	pose("UpperArm_R", swing * .55)
	avatar.position.y = absf(cos(gait)) * (.026 if moving else .005)

func pose(bone_name: String, angle: float) -> void:
	var index := skeleton.find_bone(bone_name)
	if index >= 0:
		skeleton.set_bone_pose_rotation(index, Quaternion(Vector3.RIGHT, angle))

func choose_outfit(index: int) -> void:
	equip(index)
	say(OUTFIT_NAMES[index])
	save_town()

func equip(index: int) -> void:
	outfit = index
	outfit_picker.select(index)
	for old in garment_nodes:
		old.free()
	garment_nodes.clear()
	for item in avatar.find_children("*", "MeshInstance3D", true, false):
		item.visible = not String(item.name) in MASKS[index]
	if index == 0:
		style_avatar()
		return
	var source: Node = OUTFITS[index].instantiate()
	avatar.add_child(source)
	for item in source.find_children("*", "MeshInstance3D", true, false):
		var mesh := item as MeshInstance3D
		var binding := mesh.skin
		mesh.reparent(skeleton, true)
		mesh.skin = binding
		mesh.skeleton = mesh.get_path_to(skeleton)
		garment_nodes.append(mesh)
	source.free()
	style_avatar()

func mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = .86
	return material

func mesh(parent: Node3D, resource: Mesh, at: Vector3, material: StandardMaterial3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = resource
	node.material_override = material
	parent.add_child(node)
	node.position = at
	return node

func box(parent: Node3D, at: Vector3, size: Vector3, color: Color, shared: StandardMaterial3D = null) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return mesh(parent, shape, at, shared if shared else mat(color))

func ball(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radial_segments = 14
	shape.rings = 8
	var node := mesh(parent, shape, at, mat(color))
	node.scale = size
	return node

func cylinder(parent: Node3D, at: Vector3, radius: float, height: float, color: Color) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = height
	shape.radial_segments = 16
	mesh(parent, shape, at, mat(color))

func make_town() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, -28, 0)
	light.light_energy = .70
	light.shadow_enabled = true
	add_child(light)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#fff7f0")
	world.environment.ambient_light_energy = .40
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("#c8e5f4")
	add_child(world)
	box(self, Vector3(0,-.14,0), Vector3(22,.24,18), Color("#90b976"))
	box(self, Vector3(0,-.008,0), Vector3(2.2,.024,17.8), Color("#dfba8c"))
	box(self, Vector3(0,-.004,-2.3), Vector3(21.8,.025,1.9), Color("#dfba8c"))
	house_material = mat(Color(PALETTE[0]))
	building(HOME, "HOME", house_material, Color("#b96f93"))
	building(SCHOOL, "SCHOOL", mat(Color("#ffe1a4")), Color("#cf9563"))
	label_3d("PARK", PARK + Vector3(0,1.5,0))
	cylinder(self, PARK, 2, .05, Color("#dfeb99"))
	prop(1,PARK+Vector3(-1,0,-1),self)
	prop(2,PARK+Vector3(.5,0,-.7),self)
	prop(0,PARK+Vector3(1,0,1),self)
	for i in range(12):
		var x := -10.0 + fmod(i*3.9,20)
		prop(1,Vector3(x,0,-8.15 if i % 2 == 0 else 8.2),self)
	for x in [-8.8,8.8]:
		for z in [-6.9,1.5,6.0]:
			prop(0,Vector3(x,0,z),self)
	# A community art wall with mint framing and rose paint accents.
	box(self,ART_WALL+Vector3(0,1.11,0),Vector3(3.48,1.92,.22),Color("#548c83"))
	mural_surface = mat(Color.WHITE)
	mural_surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var face := QuadMesh.new()
	face.size = Vector2(3.2,1.6)
	mesh(self,face,ART_WALL+Vector3(0,1.11,.12),mural_surface)
	for x in [-1.50,1.50]:
		box(self,ART_WALL+Vector3(x,.15,0),Vector3(.16,.30,.22),Color("#a97466"))
	label_3d("PARK ART WALL",ART_WALL+Vector3(0,2.22,.13))
	make_room(32, false)
	make_room(45, true)
	spots = Node3D.new()
	add_child(spots)
	reticle = box(self, Vector3.ZERO, Vector3(.82,.018,.82), Color("#a4edaf"))
	reticle.hide()

func building(at: Vector3, title: String, wall: StandardMaterial3D, roof: Color) -> void:
	box(self, at+Vector3(0,1,0), Vector3(4.25,2,3.2), Color.WHITE, wall)
	for s in [-1,1]:
		var slab := box(self,at+Vector3(s*1.05,2.19,0),Vector3(2.44,.18,3.65),roof)
		slab.rotation.z = -s*.29
		box(self,at+Vector3(s*1.28,1.19,1.62),Vector3(.67,.68,.05),Color("#fff5db"))
		box(self,at+Vector3(s*1.28,1.19,1.66),Vector3(.51,.51,.05),Color("#a8d8e4"))
	box(self,at+Vector3(0,.58,1.63),Vector3(.78,1.16,.09),Color("#815973"))
	label_3d(title, at+Vector3(0,1.68,1.72))

func label_3d(value: String, at: Vector3) -> void:
	var sign := Label3D.new()
	sign.font = ui_theme.default_font
	sign.text = value
	sign.position = at
	sign.font_size = 54
	sign.pixel_size = .005
	sign.outline_size = 8
	sign.outline_modulate = Color("#4c3a53")
	add_child(sign)

func make_room(center: float, school: bool) -> void:
	var origin := Vector3(center,0,0)
	box(self,origin+Vector3(0,-.1,0),Vector3(8,.2,8),Color("#e4c49e"))
	box(self,origin+Vector3(0,1,-4),Vector3(8,2,.19),Color("#eab8ca") if not school else Color("#f5d28f"))
	box(self,origin+Vector3(-4,1,0),Vector3(.19,2,8),Color("#efc8d6"))
	box(self,origin+Vector3(4,1,0),Vector3(.19,2,8),Color("#efc8d6"))
	box(self,origin+Vector3(0,.011,-.55),Vector3(3.5,.025,2.5),Color("#c9b8e5"))
	if school:
		box(self,origin+Vector3(0,1.2,-3.85),Vector3(3.25,1.1,.13),Color("#467b70"))
		label_3d("ART CLASS",origin+Vector3(0,1.35,-3.76))
		for x in [-1.75,1.75]:
			box(self,origin+Vector3(x,.52,-2),Vector3(1.2,.14,.62),Color("#9ed8d1"))
			for leg in [-.42,.42]:
				box(self,origin+Vector3(x+leg,.24,-2),Vector3(.12,.48,.37),Color("#a97e63"))
	else:
		box(self,origin+Vector3(2,.3,-2.9),Vector3(1.7,.6,1.1),Color("#8bbdb0"))
		box(self,origin+Vector3(2,.7,-3.38),Vector3(1.7,.42,.22),Color("#a6d3bd"))
	prop(3,origin+Vector3(-3,0,-3),self)
	label_3d("BACK TO TOWN",origin+Vector3(0,.35,3.65))

func prop(kind: int, at: Vector3, parent: Node3D) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.position = at
	match kind:
		0:
			for i in range(5):
				var p := Vector3(cos(i*TAU/5)*.28,0,sin(i*TAU/5)*.28)
				cylinder(root,p+Vector3.UP*.14,.025,.28,Color("#6aa168"))
				ball(root,p+Vector3.UP*.29,Vector3(.22,.16,.22),Color(PALETTE[(i+color_id)%PALETTE.size()]))
		1:
			cylinder(root,Vector3.UP*.55,.12,1.1,Color("#956d55"))
			living_leaves.append(ball(root,Vector3.UP*1.38,Vector3(1.35,1.48,1.34),Color("#77ae75")))
			living_leaves.append(ball(root,Vector3(.39,1.21,.07),Vector3(.78,.83,.78),Color("#99c88a")))
		2:
			box(root,Vector3(0,.34,0),Vector3(.93,.1,.42),Color("#d59972"))
			box(root,Vector3(0,.56,-.16),Vector3(.93,.24,.085),Color("#e6aa7d"))
			for x in [-.33,.33]:
				box(root,Vector3(x,.17,0),Vector3(.085,.32,.35),Color("#8f6955"))
		3:
			cylinder(root,Vector3.UP*.54,.065,1.08,Color("#786789"))
			cylinder(root,Vector3.UP*.08,.16,.16,Color("#786789"))
			ball(root,Vector3.UP*1.16,Vector3(.37,.37,.37),Color("#fff0af"))
	return root

func nearby() -> String:
	if player.position.distance_to(HOME+Vector3(0,0,2.25)) < 1.55: return "Home"
	if player.position.distance_to(SCHOOL+Vector3(0,0,2.25)) < 1.55: return "School"
	if player.position.distance_to(PARK) < 2.15: return "Park"
	return ""

func visit() -> void:
	if near_mural():
		studio.show()
		touch_pad.hide()
		play_effect(can_shake)
		notebook.hide()
		prompts.hide()
		return
	if garden_interact():
		return
	if indoors:
		player.position = (HOME if room_center == 32 else SCHOOL)+Vector3(0,0,2.5)
		indoors = false
		say("Back in town")
	else:
		match nearby():
			"Home":
				room_center = 32
				player.position = INSIDE
				indoors = true
				say("Welcome home! Press B to furnish it.")
			"School":
				room_center = 45
				player.position = CLASSROOM
				indoors = true
				say("Welcome to art class! Decorate your classroom.")
			"Park":
				if park_count > 0:
					say("Park picnic ready! You decorated the park.")
				else:
					say("Park picnic! Place a bench or flowers nearby.")
			_:
				say("Walk up to the house, school, or park.")
	camera.position = player.position + Vector3(0,7.4,8.8)

func editable(at: Vector3) -> bool:
	if indoors:
		return at.x >= room_center-3 and at.x <= room_center+3 and absf(at.z) <= 3
	if at.distance_to(ART_WALL) < 1.85 or absf(at.x) > 10 or absf(at.z) > 7:
		return false
	for region in BUILDINGS:
		if absf(at.x-region.x) <= 2.6 and absf(at.z-region.z) <= 2.0:
			return false
	return true

func toggle_wardrobe() -> void:
	if not playing: start_play()
	wardrobe_view = not wardrobe_view
	preview_turn = 0.0
	view_button.text = "Back to town view" if wardrobe_view else "View avatar"
	if wardrobe_view and build_mode:
		set_build(false)

func set_build(on: bool) -> void:
	if on and not playing: start_play()
	if on and wardrobe_view:
		toggle_wardrobe()
	build_mode = on
	mode_button.text = "Finish decorating" if on else "Decorate town"
	mode_button.set_pressed_no_signal(on)

func piece_key(at: Vector3) -> String:
	return "%d,%d" % [int(at.x),int(at.z)]

func place_decoration(remove: bool) -> void:
	if not editable(cursor_cell):
		say("Try a clear spot nearby.")
		return
	var k := piece_key(cursor_cell)
	if pieces.has(k):
		for leaf in pieces[k].node.get_children():
			living_leaves.erase(leaf)
		pieces[k].node.free()
		pieces.erase(k)
	elif remove:
		return
	if not remove:
		pieces[k] = {"kind":build_kind,"color":color_id,"node":prop(build_kind,cursor_cell,spots)}
	park_count = 0
	for key in pieces:
		if pieces[key].node.position.distance_to(PARK) < 3:
			park_count += 1
	if sound_on: world_sound.play()
	save_town()

func update_title() -> void:
	town_title.text = town_name
	town_field.text = town_name

func apply_color() -> void:
	color_picker.select(color_id)
	house_material.albedo_color = Color(PALETTE[color_id])

func apply_appearance() -> void:
	hair_picker.select(hair)
	eye_picker.select(eyes)
	appearance.set_shader_parameter("dye_hair", hair != 0)
	appearance.set_shader_parameter("dye_eyes", eyes != 0)
	appearance.set_shader_parameter("hair_color", Color(HAIR[hair]))
	appearance.set_shader_parameter("eye_color", Color(EYES[eyes]))

func save_town(feedback := false) -> void:
	if not profiles.is_empty():
		profiles[active_profile] = avatar_settings()
	var saved := {}
	for k in pieces:
		saved[k] = {"kind":pieces[k].kind,"color":pieces[k].color}
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	if file == null:
		say("Couldn’t save this town.")
		return
	file.store_string(JSON.stringify({"name":town_name,"outfit":outfit,"color":color_id,"hair":hair,"eyes":eyes,"decor":saved,"seeds":seeds,"collected":collected,"planted":planted,"sound":sound_on,"drift":drift_on,"profiles":profiles,"active_avatar":active_profile}))
	file.close()
	if feedback:
		if sound_on: save_sound.play()
		say("Town saved")

func restore() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not data is Dictionary:
		return
	town_name = str(data.get("name",town_name)).left(26)
	outfit = clampi(int(data.get("outfit",0)),0,3)
	hair = clampi(int(data.get("hair",0)),0,3)
	eyes = clampi(int(data.get("eyes",0)),0,3)
	seeds = clampi(int(data.get("seeds",0)),0,SEED_SPOTS.size())
	sound_on = bool(data.get("sound",true))
	drift_on = bool(data.get("drift",true))
	var provenance: Array = [data.get("collected", []), data.get("planted", [])]
	var lists: Array = [collected, planted]
	for n in provenance.size():
		if provenance[n] is Array:
			for value in provenance[n]:
				var index := int(value)
				if index >= 0 and index < SEED_SPOTS.size() and not index in lists[n]:
					lists[n].append(index)
	var stored_profiles = data.get("profiles",[])
	if stored_profiles is Array:
		for record in stored_profiles:
			if record is Dictionary and profiles.size() < 12:
				profiles.append(record)
	active_profile = clampi(int(data.get("active_avatar",0)),0,maxi(0,profiles.size()-1))
	var saved_color := clampi(int(data.get("color",0)),0,4)
	var decor = data.get("decor", {})
	if decor is Dictionary:
		for k in decor:
			var coords := str(k).split(",")
			if coords.size() != 2 or not coords[0].is_valid_int() or not coords[1].is_valid_int() or not decor[k] is Dictionary:
				continue
			var at := Vector3(coords[0].to_int(),.02,coords[1].to_int())
			indoors = at.x > 20
			room_center = 45 if at.x >= 40 else 32
			if not editable(at):
				continue
			var kind := clampi(int(decor[k].get("kind",0)),0,3)
			color_id = clampi(int(decor[k].get("color",0)),0,4)
			pieces[k] = {"kind":kind,"color":color_id,"node":prop(kind,at,spots)}
			if at.distance_to(PARK) < 3:
				park_count += 1
	indoors = false
	color_id = saved_color

func say(message: String) -> void:
	status.text = message
	status.visible = true
	status_timer = 4.0

func make_audio(stream: AudioStream, volume: float) -> AudioStreamPlayer:
	var audio := AudioStreamPlayer.new()
	audio.stream = stream
	audio.volume_db = volume
	add_child(audio)
	return audio

func caption(parent: Control, value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)
	parent.add_child(label)
	return label

func make_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#fff3df")
	style.border_color = Color("#925877")
	style.set_border_width_all(3)
	style.shadow_color = Color(0.25,0.18,0.13,.24)
	style.shadow_size = 7
	style.set_corner_radius_all(20)
	style.set_content_margin_all(18)
	var panel := PanelContainer.new()
	notebook = panel
	panel.theme = ui_theme
	panel.position = Vector2(900,54)
	panel.custom_minimum_size.x = 330
	panel.add_theme_stylebox_override("panel",style)
	layer.add_child(panel)
	ui = VBoxContainer.new()
	ui.add_theme_constant_override("separation",9)
	panel.add_child(ui)
	var sticker := caption(ui,"TOWN NOTEBOOK",18,Color("#8d4367"))
	sticker.add_theme_constant_override("outline_size",3)
	sticker.add_theme_color_override("font_outline_color",Color("#ffd8e4"))
	town_title = caption(ui,town_name,27,Color("#403b31"))
	town_title.clip_text = true
	page_list = TabContainer.new()
	var bookmark := StyleBoxFlat.new()
	bookmark.bg_color = Color("#87516c")
	bookmark.set_corner_radius_all(8)
	bookmark.set_content_margin_all(6)
	page_list.add_theme_stylebox_override("tab_selected",bookmark)
	page_list.add_theme_stylebox_override("tab_unselected",bookmark)
	page_list.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	ui.add_child(page_list)
	var town_page := notebook_page("Town")
	var wardrobe_page := notebook_page("Avatar")
	var garden_page := notebook_page("Garden")
	ui = town_page
	town_field = LineEdit.new()
	town_field.max_length = 26
	town_field.placeholder_text = "Name your town"
	ui.add_child(town_field)
	town_field.text_submitted.connect(func(value: String):
		town_name = value.strip_edges() if not value.strip_edges().is_empty() else "Mina’s Town"
		update_title()
		town_field.release_focus()
		save_town()
	)
	town_field.focus_exited.connect(func():
		var value := town_field.text.strip_edges()
		if not value.is_empty() and value != town_name:
			town_name = value
			update_title()
			save_town()
	)
	ui = wardrobe_page
	caption(ui,"Saved avatars",13,Color("#596747"))
	var roster := HBoxContainer.new()
	ui.add_child(roster)
	profile_picker = picker([],roster)
	profile_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile_picker.item_selected.connect(func(index: int):
		select_profile(index)
		save_town()
	)
	var add := Button.new()
	add.text = "New avatar"
	add.custom_minimum_size.y = 42
	add.pressed.connect(add_profile)
	roster.add_child(add)
	name_field = LineEdit.new()
	name_field.placeholder_text = "Avatar name"
	name_field.max_length = 22
	ui.add_child(name_field)
	name_field.text_submitted.connect(func(_name: String): name_field.release_focus())
	name_field.focus_exited.connect(func():
		profile_name = name_field.text.strip_edges().left(22)
		if profile_name.is_empty(): profile_name = "Mina"
		save_town()
		refresh_roster()
	)
	var looks := picker(["Choose a look","Harajuku Pop","Brooklyn Blue","Tokyo Rain"])
	looks.item_selected.connect(func(index: int):
		if index > 0: apply_look(index-1)
		looks.select(0)
	)
	caption(ui,"OUTFIT",13,Color("#596747"))
	outfit_picker = picker(OUTFIT_NAMES)
	outfit_picker.item_selected.connect(choose_outfit)
	var colors := HBoxContainer.new()
	ui.add_child(colors)
	hair_picker = picker(["Pink hair","Lilac hair","Plum hair","Mint hair"],colors)
	hair_picker.item_selected.connect(func(index: int):
		hair = index
		apply_appearance()
		save_town()
	)
	eye_picker = picker(["Hazel eyes","Blue eyes","Green eyes","Violet eyes"],colors)
	eye_picker.item_selected.connect(func(index: int):
		eyes = index
		apply_appearance()
		save_town()
	)
	caption(ui,"Outfit color",13,Color("#596747"))
	tint_picker = picker(["Original","Bubblegum","Cobalt","Grape"])
	tint_picker.item_selected.connect(func(index: int):
		outfit_tint = index
		style_avatar()
		save_town()
	)
	caption(ui,"Accessories",13,Color("#596747"))
	accessory_picker = picker(["No accessory","Bow clips","Crossbody pouch","Bead bracelet"])
	accessory_picker.item_selected.connect(func(index: int):
		accessory = index
		style_avatar()
		save_town()
	)
	view_button = make_button("View avatar",toggle_wardrobe)
	var turns := HBoxContainer.new()
	ui.add_child(turns)
	for direction in [-1,1]:
		var turn := Button.new()
		turn.text = "Rotate left" if direction < 0 else "Rotate right"
		turn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		turn.custom_minimum_size.y = 42
		turn.pressed.connect(func():
			if not wardrobe_view: toggle_wardrobe()
			preview_turn += direction * PI / 4
		)
		turns.add_child(turn)
	ui = town_page
	caption(ui,"HOUSE COLOR",13,Color("#596747"))
	color_picker = picker(["Rose","Mint","Lavender","Peach","Sky"])
	color_picker.item_selected.connect(func(index: int):
		color_id = index
		apply_color()
		save_town()
	)
	caption(ui,"DECORATION",13,Color("#596747"))
	decor_picker = picker(DECOR)
	decor_picker.item_selected.connect(func(index: int): build_kind = index)
	mode_button = make_button("Decorate town",func(): set_build(not build_mode))
	mode_button.toggle_mode = true
	make_button("Save town",func(): save_town(true))
	make_button("Hear town guide",func():
		if sound_on: voice.play()
	)
	ui = garden_page
	garden_note = caption(ui,"",15,Color("#403b31"))
	garden_note.custom_minimum_size.x = 228
	garden_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	make_button("Close notebook",func(): notebook.hide())
	var hint_panel := PanelContainer.new()
	prompts = hint_panel
	hint_panel.theme = ui_theme
	prompts.hide()
	hint_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint_panel.offset_left = -280
	hint_panel.offset_right = 280
	hint_panel.offset_top = -115
	hint_panel.offset_bottom = -22
	hint_panel.add_theme_stylebox_override("panel",style)
	layer.add_child(hint_panel)
	var hints := VBoxContainer.new()
	hint_panel.add_child(hints)
	var common := caption(hints,"Move with the stick" if touch_enabled else "WASD / arrows  Move    Tab  Notebook",15,Color("#596747"))
	common.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	location_hint = caption(hints,"",17,Color("#403b31"))
	location_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status = caption(hints,"",15,Color("#54704a"))
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func notebook_page(title: String) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = title
	page.add_theme_constant_override("separation",8)
	page_list.add_child(page)
	page_list.set_tab_title(page.get_index(),tr(title))
	return page

func picker(items: Array, parent: Control = null) -> OptionButton:
	var pick := OptionButton.new()
	pick.focus_mode = Control.FOCUS_NONE
	pick.custom_minimum_size.y = 42 if touch_enabled else 33
	for title in items:
		pick.add_item(title)
	(parent if parent else ui).add_child(pick)
	return pick

func make_button(value: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 44 if touch_enabled else 34
	button.pressed.connect(func():
		play_effect(menu_tap)
		callback.call()
	)
	button.mouse_entered.connect(func():
		var tween := button.create_tween().set_trans(Tween.TRANS_QUAD)
		tween.tween_property(button,"modulate",Color("#dcebd6"),.12)
	)
	button.mouse_exited.connect(func():
		button.create_tween().tween_property(button,"modulate",Color.WHITE,.14)
	)
	ui.add_child(button)
	return button


func make_title() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	title_card = PanelContainer.new()
	title_card.theme = ui_theme
	title_card.position = Vector2(48,54)
	title_card.custom_minimum_size.x = 305
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("#fde0eb")
	paper.border_color = Color("#925877")
	paper.set_border_width_all(2)
	paper.set_corner_radius_all(28)
	paper.set_content_margin_all(24)
	title_card.add_theme_stylebox_override("panel",paper)
	layer.add_child(title_card)
	var original := ui
	ui = VBoxContainer.new()
	ui.add_theme_constant_override("separation",12)
	title_card.add_child(ui)
	var logo := TextureRect.new()
	logo.texture = LOGO
	logo.custom_minimum_size = Vector2(320,320)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(logo)
	var main := ui
	make_button("Play",start_play)
	make_button("Paint a mural",open_title_mural)
	make_button("Settings",func(): title_settings.visible = not title_settings.visible)
	title_settings = VBoxContainer.new()
	title_settings.hide()
	main.add_child(title_settings)
	var sound := CheckButton.new()
	sound.text = "Game audio"
	sound.button_pressed = sound_on
	sound.add_theme_color_override("font_hover_color",Color("#494437"))
	sound.add_theme_color_override("font_color",Color("#494437"))
	sound.toggled.connect(func(on: bool):
		sound_on = on
		apply_sound()
		save_town()
	)
	title_settings.add_child(sound)
	var drift := CheckButton.new()
	drift.text = "Camera drift"
	drift.button_pressed = drift_on
	drift.add_theme_color_override("font_color",Color("#494437"))
	drift.toggled.connect(func(on: bool):
		drift_on = on
		save_town()
	)
	title_settings.add_child(drift)
	var languages := OptionButton.new()
	for item in ["Device language / 端末の言語","English","日本語"]:
		languages.add_item(item)
	languages.select(language)
	languages.item_selected.connect(apply_language)
	title_settings.add_child(languages)
	var credit := HBoxContainer.new()
	credit.alignment = BoxContainer.ALIGNMENT_CENTER
	credit.add_theme_constant_override("separation",8)
	ui.add_child(credit)
	var mark := TextureRect.new()
	mark.texture = CHIBITEK
	mark.custom_minimum_size = Vector2(54,38)
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	credit.add_child(mark)
	caption(credit,"Powered by Chibitek",14,Color("#654150"))
	ui = original

func apply_sound() -> void:
	if not sound_on:
		for track in [world_sound,save_sound,voice,beat,menu_tap,spray_hiss,can_shake,welcome]:
			if is_instance_valid(track): track.stop()
	elif is_instance_valid(beat) and beat.stream and not beat.playing:
		beat.play()

func start_play() -> void:
	if playing: return
	playing = true
	prompts.show()
	touch_pad.visible = touch_enabled
	notebook.position = Vector2(22,22)
	notebook.show()
	var fade := title_card.create_tween()
	fade.tween_property(title_card,"modulate:a",0.0,.28)
	fade.tween_callback(title_card.hide)
	if sound_on: welcome.play()
	say("Welcome to Mina’s World!")

func make_garden() -> void:
	for i in SEED_SPOTS.size():
		var marker := Node3D.new()
		add_child(marker)
		marker.position = SEED_SPOTS[i]
		marker.visible = not i in collected
		ball(marker,Vector3.ZERO,Vector3(.24,.17,.19),Color("#dca957"))
		ball(marker,Vector3(.06,.11,0),Vector3(.13,.06,.08),Color("#77a66d"))
		seed_nodes.append(marker)
	for i in FLOWER_BEDS.size():
		var at: Vector3 = FLOWER_BEDS[i]
		cylinder(self,at+Vector3.UP*.015,.42,.045,Color("#ae8161"))
		if i in planted: garden_flower(i,false)

func garden_action() -> String:
	if indoors: return ""
	for i in SEED_SPOTS.size():
		if not i in collected and player.position.distance_to(SEED_SPOTS[i]) < .9:
			return "E  Pick up a seed"
	for i in FLOWER_BEDS.size():
		if not i in planted and player.position.distance_to(FLOWER_BEDS[i]) < .65:
			return "E  Plant a seed" if seeds > 0 else "Find a seed for this flower bed"
	return ""

func garden_interact() -> bool:
	if indoors or build_mode: return false
	for i in SEED_SPOTS.size():
		if not i in collected and player.position.distance_to(SEED_SPOTS[i]) < .9:
			collected.append(i)
			seeds += 1
			seed_nodes[i].hide()
			if sound_on: world_sound.play()
			say("Seed found! Look for a flower bed by the park bench.")
			refresh_garden()
			save_town()
			return true
	for i in FLOWER_BEDS.size():
		if not i in planted and player.position.distance_to(FLOWER_BEDS[i]) < .65:
			if seeds <= 0:
				say("Try looking near the town paths for a seed.")
				return true
			seeds -= 1
			planted.append(i)
			garden_flower(i,true)
			refresh_garden()
			save_town()
			say("The park garden is blooming!" if planted.size() == FLOWER_BEDS.size() else "Your flowers are growing!")
			return true
	return false

func garden_flower(index: int, animate: bool) -> void:
	var bloom := prop(0,FLOWER_BEDS[index],self)
	if animate:
		bloom.scale = Vector3(.15,.05,.15)
		var growth := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		growth.tween_property(bloom,"scale",Vector3.ONE,.95)
		growth.tween_callback(func():
			if sound_on: save_sound.play()
		)

func refresh_garden() -> void:
	garden_note.text = ("ポケットのタネ：%d\n公園の花だん：%d / %d\n\n道でタネをひろって、公園のベンチのそばにまこう。" if TranslationServer.get_locale() == "ja" else "Seeds in pocket  %d\nPark flower beds  %d / %d\n\nPick up a seed on a walk, then plant it near the park bench. Press E when the prompt appears.") % [seeds,planted.size(),FLOWER_BEDS.size()]



func near_mural() -> bool:
	return not indoors and not build_mode and player.position.distance_to(ART_WALL+Vector3(0,0,1.1)) < 1.45

func make_studio() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	studio = PanelContainer.new()
	studio.theme = ui_theme
	studio.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	studio.offset_left = -324
	studio.offset_top = -252
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("#f9dfeb")
	paper.border_color = Color("#925877")
	paper.set_border_width_all(2)
	paper.set_corner_radius_all(22)
	paper.set_content_margin_all(20)
	studio.add_theme_stylebox_override("panel",paper)
	layer.add_child(studio)
	var tools := VBoxContainer.new()
	tools.add_theme_constant_override("separation",8)
	studio.add_child(tools)
	caption(tools,"Park mural studio",28,Color("#563d4c"))
	var tools_row := HBoxContainer.new()
	tools.add_child(tools_row)
	var tool_choice := OptionButton.new()
	tool_choice.focus_mode = Control.FOCUS_NONE
	for label in ["Spray can","Solid brush","Heart stamp","Star stamp"]:
		tool_choice.add_item(label)
	tools_row.add_child(tool_choice)
	caption(tools_row,"Drag to paint • Tap to stamp" if touch_enabled else "Drag to paint • Click to stamp",14,Color("#563d4c"))
	tool_choice.item_selected.connect(func(index: int):
		mural.end_stroke()
		mural.tool = [MURAL.Tool.SPRAY,MURAL.Tool.BRUSH,MURAL.Tool.HEART,MURAL.Tool.STAR][index]
		play_effect(can_shake if index == 0 else menu_tap)
	)
	mural = MURAL.new()
	tools.add_child(mural)
	mural_surface.albedo_texture = mural.texture
	var palette_bar := HBoxContainer.new()
	tools.add_child(palette_bar)
	var colors := ["#d54e8a","#53a797","#638bd3","#8559aa","#e6a136","#49354d","#fff1dc"]
	var names := ["Rose","Mint","Blue","Plum","Gold","Ink","Eraser"]
	var swatches := ButtonGroup.new()
	for i in colors.size():
		var swatch := Button.new()
		swatch.text = names[i]
		swatch.toggle_mode = true
		swatch.button_group = swatches
		swatch.button_pressed = i == 0
		swatch.add_theme_color_override("font_color",Color(colors[i]).lightened(.28))
		var color := Color(colors[i])
		swatch.pressed.connect(func():
			mural.ink = color
			play_effect(can_shake if mural.tool == MURAL.Tool.SPRAY else menu_tap)
		)
		palette_bar.add_child(swatch)
	var size_picker := OptionButton.new()
	for label in ["Thick brush","Fine brush","Wide brush"]:
		size_picker.add_item(label)
	size_picker.item_selected.connect(func(index: int): mural.radius = [9,4,17][index])
	palette_bar.add_child(size_picker)
	var actions := HBoxContainer.new()
	tools.add_child(actions)
	for label in ["Undo","Redo","Clear","Save and return"]:
		var button := Button.new()
		button.text = label
		actions.add_child(button)
		match label:
			"Undo": button.pressed.connect(mural.undo)
			"Redo": button.pressed.connect(mural.redo)
			"Clear": button.pressed.connect(mural.clear_paint)
			_: button.pressed.connect(close_studio)
	studio.hide()

func close_studio() -> void:
	if mural.save_mural() != OK:
		say("Couldn’t save the mural.")
	else:
		say("Mural saved. Take a look at the wall!")
		if sound_on: save_sound.play()
	studio.hide()
	prompts.show()
	touch_pad.visible = touch_enabled


func play_effect(track: AudioStreamPlayer) -> void:
	if sound_on and is_instance_valid(track) and track.stream:
		track.play()

func graffiti_audio(file_name: String, volume: float, looping := false) -> AudioStreamPlayer:
	var location := "res://assets/" + file_name
	var stream: AudioStream = load(location) if ResourceLoader.exists(location) else null
	if stream is AudioStreamMP3: stream.loop = looping
	if stream is AudioStreamWAV and looping:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length()*stream.mix_rate)
	return make_audio(stream,volume)

func setup_graffiti_audio() -> void:
	beat = graffiti_audio("sidewalk-sugar.mp3",-19,true)
	menu_tap = graffiti_audio("sticker-tap.mp3",-15)
	spray_hiss = graffiti_audio("spray-hiss.mp3",-20,true)
	can_shake = graffiti_audio("can-shake.mp3",-15)
	if not menu_tap.stream: menu_tap.stream = world_sound.stream
	if not can_shake.stream: can_shake.stream = world_sound.stream
	mural.tool_active.connect(func(active: bool):
		if active: play_effect(spray_hiss)
		else: spray_hiss.stop()
	)
	mural.stamped.connect(func(): play_effect(menu_tap))


func open_title_mural() -> void:
	start_play()
	player.position = ART_WALL + Vector3(0,0,1.1)
	camera.position = player.position + Vector3(0,6.3,7.7)
	camera.look_at(player.position + Vector3.UP * .58)
	visit()


func make_touch_pad() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	touch_pad = TOUCH_PAD.new()
	touch_pad.theme = ui_theme
	layer.add_child(touch_pad)
	touch_pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch_pad.hide()
	touch_pad.action.connect(perform_touch_action)

func perform_touch_action(name: String) -> void:
	match name:
		"interact":
			if wardrobe_view: toggle_wardrobe()
			elif build_mode: set_build(false)
			else: visit()
		"notebook":
			notebook.visible = not notebook.visible
		"build":
			if build_mode: place_decoration(false)
			else: set_build(true)
		"remove":
			if build_mode: place_decoration(true)


func apply_language(choice: int) -> void:
	language = choice
	TranslationServer.set_locale("ja" if choice == 2 or (choice == 0 and OS.get_locale_language() == "ja") else "en")
	var preferences := ConfigFile.new()
	preferences.set_value("language","choice",language)
	preferences.save(PREFS)
	if is_instance_valid(touch_pad): touch_pad.queue_redraw()
	if is_instance_valid(garden_note): refresh_garden()
	if is_instance_valid(page_list):
		for i in 3:
			page_list.set_tab_title(i,tr(["Town","Avatar","Garden"][i]))


func avatar_settings() -> Dictionary:
	return {"name":profile_name,"outfit":outfit,"hair":hair,"eyes":eyes,"tint":outfit_tint,"accessory":accessory}

func refresh_roster() -> void:
	profile_picker.clear()
	for record in profiles:
		profile_picker.add_item(str(record.get("name","Mina")))
	profile_picker.select(active_profile)
	name_field.text = profile_name

func select_profile(index: int) -> void:
	if profiles.is_empty():
		profiles.append(avatar_settings())
	active_profile = clampi(index,0,profiles.size()-1)
	var record := profiles[active_profile]
	profile_name = str(record.get("name","Mina")).left(22)
	hair = clampi(int(record.get("hair",0)),0,3)
	eyes = clampi(int(record.get("eyes",0)),0,3)
	outfit_tint = clampi(int(record.get("tint",0)),0,3)
	accessory = clampi(int(record.get("accessory",0)),0,3)
	equip(clampi(int(record.get("outfit",0)),0,3))
	apply_appearance()
	refresh_roster()

func add_profile() -> void:
	if profiles.size() >= 12: return
	var n := profiles.size()
	profiles.append({"name":"アバター %d" % (n+1) if TranslationServer.get_locale() == "ja" else "Avatar %d" % (n+1)})
	select_profile(n)
	apply_look((n-1)%LOOKS.size())
	name_field.grab_focus()
	name_field.select_all()

func apply_look(index: int) -> void:
	var look: Array = LOOKS[index]
	hair = look[1]
	eyes = look[2]
	outfit_tint = look[3]
	accessory = look[4]
	equip(look[0])
	apply_appearance()
	save_town()

func style_avatar() -> void:
	if is_instance_valid(tint_picker): tint_picker.select(outfit_tint)
	if is_instance_valid(accessory_picker): accessory_picker.select(accessory)
	var styling: Array = garment_nodes if outfit != 0 else [avatar.find_child("DefaultTop",true,false),avatar.find_child("DefaultShorts",true,false)]
	for part in styling:
		if not is_instance_valid(part) or part.name == "IvoryUndershirt": continue
		var original = part.mesh.surface_get_material(0)
		if original is StandardMaterial3D:
			if outfit_tint == 0:
				part.material_override = null
			else:
				var tinted: StandardMaterial3D = original.duplicate()
				tinted.albedo_color = TINTS[outfit_tint]
				part.material_override = tinted
	if is_instance_valid(worn_accessory): worn_accessory.free()
	if accessory == 0: return
	var binding := BoneAttachment3D.new()
	skeleton.add_child(binding)
	binding.bone_name = ["","Head","Chest","Hand_L"][accessory]
	worn_accessory = binding
	match accessory:
		1:
			for x in [-.108,.108]:
				ball(binding,Vector3(x,.116,.086),Vector3(.076,.034,.024),Color("#f58bac"))
				ball(binding,Vector3(x,.116,.098),Vector3(.022,.028,.022),Color("#ffd687"))
		2:
			var strap := box(binding,Vector3(0,-.008,.085),Vector3(.025,.20,.013),Color("#f3ca82"))
			strap.rotation.z = -.62
			box(binding,Vector3(.063,-.087,.078),Vector3(.09,.092,.054),Color("#9b8bd0"))
			ball(binding,Vector3(.063,-.077,.109),Vector3(.023,.023,.017),Color("#f5d27c"))
		3:
			for i in 8:
				var point := Vector3(cos(i*TAU/8)*.026,.012,sin(i*TAU/8)*.026)
				ball(binding,point,Vector3.ONE*.016,TINTS[(i%3)+1])
