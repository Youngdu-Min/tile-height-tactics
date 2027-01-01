class_name UnitView
extends Node3D
## 유닛 하나의 3D 모습. 모델과 애니메이션은 KayKit 모험가·해골 팩(CC0)을 쓴다.

const ADVENTURERS: String = "res://assets/models/kaykit_adventurers/"
const SKELETONS: String = "res://assets/models/kaykit_skeletons/"
const MODEL_SCALE: float = 0.44
const ELITE_SCALE: float = 1.2
const TURN_TIME: float = 0.12
const OUTLINE_ALPHA: float = 0.75
const PLAYER_COLOR: Color = Color("49a0ff")
const ENEMY_COLOR: Color = Color("ff4a3d")

## shown: 모델에 들어 있는 장비 중 남길 것, held: 손에 쥐일 장비(오른손·왼손)
const MODELS: Dictionary[StringName, Dictionary] = {
	&"marksman": {path = ADVENTURERS + "Rogue_Hooded.glb", shown = ["2H_Crossbow"], attack = &"2H_Ranged_Shoot"},
	&"binder": {path = ADVENTURERS + "Knight.glb", shown = ["1H_Sword", "Round_Shield"], attack = &"1H_Melee_Attack_Stab"},
	&"sapper": {path = ADVENTURERS + "Barbarian.glb", shown = ["2H_Axe"], attack = &"Unarmed_Melee_Attack_Kick"},
	&"melee": {path = SKELETONS + "Skeleton_Minion.glb", held = ["Skeleton_Blade", ""], attack = &"1H_Melee_Attack_Chop"},
	&"direct": {path = SKELETONS + "Skeleton_Rogue.glb", held = ["Skeleton_Crossbow", ""], attack = &"2H_Ranged_Shoot"},
	&"arc": {path = SKELETONS + "Skeleton_Mage.glb", held = ["Skeleton_Staff", ""], attack = &"Spellcast_Shoot"},
	&"charge": {path = SKELETONS + "Skeleton_Warrior.glb", held = ["Skeleton_Axe", "Skeleton_Shield_Large_A"], attack = &"1H_Melee_Attack_Chop"},
}
const LOOPS: Array[StringName] = [&"Idle", &"Walking_A", &"Running_A", &"Jump_Idle"]

var type: StringName

var m_animation: AnimationPlayer
var m_meshes: Array[MeshInstance3D] = []
var m_tween: Tween
var m_outline_color: Color
## 속박된 동안 몸을 감는 사슬. 처음 묶일 때 만든다.
var m_chain: Node3D


static func create(unit_type: StringName, is_player: bool) -> UnitView:
	var view: UnitView = UnitView.new()
	view.type = unit_type
	view._load_model()
	view._apply_outline(PLAYER_COLOR if is_player else ENEMY_COLOR)
	view.play(&"Idle")
	return view


## 초상화용. 가려질 일이 없어 실루엣을 넣지 않는다.
static func create_portrait(unit_type: StringName) -> UnitView:
	var view: UnitView = UnitView.new()
	view.type = unit_type
	view._load_model()
	view.play(&"Idle")
	return view


## 도착 칸에 세울 반투명 복제
static func create_ghost(unit_type: StringName, is_player: bool) -> UnitView:
	var view: UnitView = UnitView.new()
	view.type = unit_type
	view._load_model()
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	material.albedo_color = Color((PLAYER_COLOR if is_player else ENEMY_COLOR).lightened(0.35), 0.75)
	material.render_priority = 2  # 바닥 표시보다 나중에 그린다
	for part: MeshInstance3D in view.m_meshes:
		part.material_override = material
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.play(&"Idle")
	return view


## 반복 동작은 이미 재생 중이면 그대로 두고, 한 번짜리는 처음부터 다시 재생한 뒤 대기로 돌아간다.
func play(animation: StringName, speed: float = 1.0) -> void:
	if LOOPS.has(animation) and m_animation.current_animation == animation:
		return
	m_animation.stop(true)
	m_animation.clear_queue()
	m_animation.play(animation, 0.08, speed)
	if not LOOPS.has(animation) and animation != &"Death_A":
		m_animation.queue(&"Idle")


func play_attack() -> void:
	play(MODELS[type].attack, 1.6)


## 쓰러져 바닥에 묻히고 투명해지는 동안에는 실루엣을 끈다.
func play_death() -> void:
	set_bound(false)
	for part: MeshInstance3D in m_meshes:
		(part.get_surface_override_material(0) as StandardMaterial3D).stencil_mode = BaseMaterial3D.STENCIL_MODE_DISABLED
	play(&"Death_A", 2.4)


## 걷기·밀림 같은 반복 동작을 끝낸다.
func rest() -> void:
	if LOOPS.has(m_animation.current_animation):
		play(&"Idle")


func face(direction: Vector2i, is_instant: bool = false) -> void:
	if direction == Vector2i.ZERO:
		return
	var angle: float = rotation.y + angle_difference(rotation.y, atan2(direction.x, direction.y))
	if m_tween:
		m_tween.kill()
	if is_instant:
		rotation.y = angle
		return
	m_tween = create_tween()
	m_tween.tween_property(self, "rotation:y", angle, TURN_TIME)


func set_fade(amount: float) -> void:
	visible = amount < 1.0
	for part: MeshInstance3D in m_meshes:
		part.transparency = amount


func set_dimmed(is_dimmed: bool) -> void:
	for part: MeshInstance3D in m_meshes:
		var material: StandardMaterial3D = part.get_surface_override_material(0) as StandardMaterial3D
		if material:
			material.albedo_color = Color(0.5, 0.5, 0.55) if is_dimmed else Color.WHITE


## 가려진 몸의 실루엣을 밝힌다(0~1).
func glow_outline(amount: float) -> void:
	for part: MeshInstance3D in m_meshes:
		var material: StandardMaterial3D = part.get_surface_override_material(0) as StandardMaterial3D
		if material and material.stencil_mode == BaseMaterial3D.STENCIL_MODE_XRAY:
			material.stencil_color = Color(m_outline_color.lerp(Color.WHITE, amount * 0.7), lerpf(OUTLINE_ALPHA, 1.0, amount))


## 사슬은 바깥에서 조여들며 나타난다.
func set_bound(is_bound: bool) -> void:
	if not m_chain:
		if not is_bound:
			return
		m_chain = _create_chain()
		m_chain.hide()
		add_child(m_chain)
	if is_bound and not m_chain.visible:
		m_chain.scale = Vector3.ONE * 2.2
		create_tween().tween_property(m_chain, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	m_chain.visible = is_bound


## 몸통에 엇갈려 감긴 사슬 두 줄
static func _create_chain() -> Node3D:
	const LINKS: int = 14
	const RADIUS: float = 0.31
	var mesh: TorusMesh = TorusMesh.new()
	mesh.inner_radius = 0.034
	mesh.outer_radius = 0.072
	mesh.rings = 12
	mesh.ring_segments = 6
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = BoardView.BIND
	material.emission_enabled = true
	material.emission = BoardView.BIND
	material.emission_energy_multiplier = 0.45
	# 사슬에 가려진 몸에 진영 색 실루엣이 비치지 않게 한다.
	material.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM
	material.stencil_flags = BaseMaterial3D.STENCIL_FLAG_WRITE
	mesh.material = material
	var chain: Node3D = Node3D.new()
	for tilt: float in [-0.38, 0.38]:
		var loop: Node3D = Node3D.new()
		loop.position.y = 0.36
		loop.rotation.z = tilt
		chain.add_child(loop)
		for index: int in LINKS:
			var link: MeshInstance3D = MeshInstance3D.new()
			link.mesh = mesh
			link.position = Vector3(RADIUS, 0.0, 0.0).rotated(Vector3.UP, TAU * index / LINKS)
			link.basis = Basis(Vector3.UP, TAU * index / LINKS) * Basis(Vector3.BACK, PI / 2.0 * (index % 2)) * Basis.from_scale(Vector3(0.8, 1.0, 1.35))
			loop.add_child(link)
	return chain


func _load_model() -> void:
	var config: Dictionary = MODELS[type]
	var model: Node3D = (load(PrivateAssets.pick(config.path)) as PackedScene).instantiate()
	model.scale = Vector3.ONE * MODEL_SCALE
	add_child(model)
	m_animation = model.find_child("AnimationPlayer")
	for loop: StringName in LOOPS:
		m_animation.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
	for slot: Node in model.find_children("handslot*", "BoneAttachment3D"):
		for item: Node3D in slot.get_children():
			item.visible = config.get("shown", []).has(String(item.name))
	if config.has("held"):
		_hold(model, "handslot.r", config.held[0])
		_hold(model, "handslot.l", config.held[1])
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if part.visible:
			m_meshes.append(part)


func _hold(model: Node3D, bone: String, item: String) -> void:
	if item.is_empty():
		return
	var slot: BoneAttachment3D = BoneAttachment3D.new()
	(model.find_child("Skeleton3D") as Skeleton3D).add_child(slot)
	slot.bone_name = bone
	slot.add_child((load(PrivateAssets.pick(SKELETONS + item + ".gltf")) as PackedScene).instantiate())


## 앞 지형에 가려진 부분은 진영 색 실루엣으로 비쳐 보인다.
func _apply_outline(color: Color) -> void:
	m_outline_color = color
	for part: MeshInstance3D in m_meshes:
		var material: StandardMaterial3D = part.mesh.surface_get_material(0).duplicate()
		if part.owner == null or String(part.get_parent().name).begins_with("handslot"):
			# 손에 든 장비는 바닥에 살짝 묻히므로 비치지 않게 하고, 몸의 실루엣만 가린다.
			material.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM
			material.stencil_flags = BaseMaterial3D.STENCIL_FLAG_WRITE
		else:
			material.stencil_mode = BaseMaterial3D.STENCIL_MODE_XRAY
			material.stencil_color = Color(color, OUTLINE_ALPHA)
		part.set_surface_override_material(0, material)
