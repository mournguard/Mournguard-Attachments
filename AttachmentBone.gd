@tool
class_name AttachmentBone extends Node3D

const OVERRIDE_AMOUNT := 0.5
const GRAVITY := Vector3(0, -9.81, 0)

enum Axis {X_Plus, Y_Plus, Z_Plus, X_Minus, Y_Minus, Z_Minus}

@export var enabled: bool = true:
	set(v):
		enabled = v
		if enabled: _enable()
		else: _disable()
@export_range(0.0, 100.0) var stiffness: float = 1
@export_range(0.0, 100.0) var damping: float = 0
@export_range(0.0, 360.0) var max_rotation: float = 90.0
@export_range(0.0, 1.0) var offset_blend: float = 1.0
@export var forward_axis: Axis = Axis.Z_Minus
@export var skeleton: Skeleton3D:
	set(v):
		skeleton = v
		notify_property_list_changed()

var bone_name : String:
	set(name):
		bone_name = name
		if skeleton:
			skeleton.clear_bones_global_pose_override()
			var temp_bone_id := skeleton.find_bone(bone_name)
			if temp_bone_id != -1:
				bone_id = temp_bone_id
				bone_id_parent = skeleton.get_bone_parent(bone_id)

var bone_id: int
var bone_id_parent: int
var prev_pos: Vector3

var _customizer: AttachmentCustomizer
var _attachment: BoneAttachment3D
var _gravity_offset: float

func _get_property_list() -> Array:
	return [{"name": "bone_name", "type": TYPE_STRING, "hint": PROPERTY_HINT_ENUM, "hint_string": ",".join(list_bones())}]

func _is_enabled() -> bool:
	if ( skeleton and
		 bone_id >= 0 and
		 bone_id < skeleton.get_bone_count() and
		_customizer and
		_attachment
	) : return enabled
	return false

func _toggle(on: bool) -> void:
	if skeleton:
		if _customizer:
			if _customizer.gravity_offset_changed.is_connected(_on_gravity_offset_changed):
				_customizer.gravity_offset_changed.disconnect(_on_gravity_offset_changed)

		_customizer = NodeTools.GetFirstAncestorOfType(self, AttachmentCustomizer)

		if _customizer:
			_customizer.gravity_offset_changed.connect(_on_gravity_offset_changed)

		_attachment = NodeTools.GetFirstAncestorOfType(self, BoneAttachment3D)

		global_transform.basis = skeleton.get_bone_rest(bone_id).basis
		prev_pos = global_transform.origin

		skeleton.clear_bones_global_pose_override()
		bone_id = skeleton.find_bone(bone_name)
		bone_id_parent = skeleton.get_bone_parent(bone_id)

		set_process(on)
		set_physics_process(on)

func _on_gravity_offset_changed(new_offset: float) -> void:
	_gravity_offset = new_offset

func _enable() -> void: _toggle(true)
func _disable() -> void: _toggle(false)

func list_bones() -> Array:
	if not skeleton: return []
	var bones := []
	for bone in skeleton.get_bone_count():
		bones.append(skeleton.get_bone_name(bone))
	return bones

func _ready() -> void:
	_enable()

func _physics_process(delta: float) -> void:
	if !_is_enabled():
		return

	var bone_transf_obj: Transform3D = skeleton.get_bone_global_pose(bone_id) # Object space bone pose
	var bone_transf_world: Transform3D = skeleton.global_transform * bone_transf_obj

	#var bone_transf_rest_local: Transform3D = skeleton.get_bone_rest(bone_id)
	#var bone_transf_rest_obj: Transform3D = skeleton.get_bone_global_pose(bone_id_parent) * bone_transf_rest_local
	#var bone_transf_rest_world: Transform3D = skeleton.global_transform * bone_transf_rest_obj

	var offset_direction := _attachment.global_position.direction_to(global_position)
	offset_direction = Vector3(offset_direction.x, 0.0, offset_direction.z)
	var grav := GRAVITY.normalized().lerp(offset_direction.normalized(), _gravity_offset * offset_blend) * GRAVITY.length()
	var vel: Vector3 = (global_transform.origin - prev_pos) / delta
	vel += grav * stiffness
	vel -= vel * damping * delta

	prev_pos = global_transform.origin
	global_transform.origin += vel * delta

	var goal_pos: Vector3 = skeleton.to_global(skeleton.get_bone_global_pose(bone_id).origin)
	global_transform.origin = goal_pos + (global_transform.origin - goal_pos).normalized()

	var diff_vec_local: Vector3 = (bone_transf_world.affine_inverse() * global_transform.origin).normalized()
	var bone_forward_local: Vector3 = get_bone_forward_local()

	var bone_rotate_axis: Vector3 = bone_forward_local.cross(diff_vec_local)
	var bone_rotate_angle: float = acos(bone_forward_local.dot(diff_vec_local))

	bone_rotate_angle = min(bone_rotate_angle, deg_to_rad(max_rotation))

	if bone_rotate_axis.is_zero_approx():
		return

	bone_rotate_axis = bone_rotate_axis.normalized()

	var bone_rotate_axis_obj: Vector3 = (bone_transf_obj.basis * bone_rotate_axis).normalized()
	var bone_new_transf_obj: Transform3D = Transform3D(bone_transf_obj.basis.rotated(bone_rotate_axis_obj, bone_rotate_angle), bone_transf_obj.origin)

	skeleton.set_bone_global_pose_override(bone_id, bone_new_transf_obj, OVERRIDE_AMOUNT, true)

	global_transform.basis = (skeleton.global_transform * skeleton.get_bone_global_pose(bone_id)).basis

func _exit_tree() -> void:
	_disable()

func get_bone_forward_local() -> Vector3:
	match forward_axis:
		Axis.X_Plus: return Vector3(1,0,0)
		Axis.Y_Plus: return Vector3(0,1,0)
		Axis.Z_Plus: return Vector3(0,0,1)
		Axis.X_Minus: return Vector3(-1,0,0)
		Axis.Y_Minus: return Vector3(0,-1,0)
		_, Axis.Z_Minus: return Vector3(0,0,-1)
