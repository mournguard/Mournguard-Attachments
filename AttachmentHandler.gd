@tool
class_name AttachmentHandler extends Node

@export var skeleton: Skeleton3D:
	set(v):
		skeleton = v
		notify_property_list_changed()
		if !skeleton:
			bone_name = ""
		_configure_bone()

var bone_name: String
var _bone_idx: int

func _set(property: StringName, value: Variant) -> bool:
	if property == "bone_name":
		bone_name = value
		_configure_bone()
		for child in get_children():
			if child is BoneAttachment3D:
				_configure_attachment.call_deferred(child)
		return true
	return false

func _get_property_list() -> Array:
	return [{"name": "bone_name", "type": TYPE_STRING, "hint": PROPERTY_HINT_ENUM, "hint_string": ",".join(_list_bones())}]

func _list_bones() -> Array:
	if not skeleton: return []
	var bones := []
	for bone in skeleton.get_bone_count():
		bones.append(skeleton.get_bone_name(bone))
	return bones

func _ready() -> void:
	child_entered_tree.connect(_on_child_entered_tree)
	_configure_bone()
	for child in get_children():
		if child is BoneAttachment3D:
			_configure_attachment.call_deferred(child)

func _on_child_entered_tree(child: Node) -> void:
	if child is BoneAttachment3D and skeleton:
		for c in get_children():
			if c != child:
				remove_child.call_deferred(c)
				c.queue_free()

		_configure_attachment.call_deferred(child)

func _configure_bone() -> void:
	_bone_idx = skeleton.find_bone(bone_name) if skeleton else -1

func _configure_attachment(child: BoneAttachment3D) -> void:
	if !is_instance_valid(child) or !skeleton:
		return

	var authored_basis := child.basis
	_configure_bone()
	child.use_external_skeleton = true
	child.external_skeleton = child.get_path_to(skeleton)
	child.bone_name = bone_name
	child.bone_idx = _bone_idx
	var bone_position := child.position
	child.basis = authored_basis
	_restore_attachment_transform.call_deferred(child, bone_position, authored_basis)

func _restore_attachment_transform(child: BoneAttachment3D, bone_position: Vector3, authored_basis: Basis) -> void:
	if is_instance_valid(child):
		child.position = bone_position
		child.basis = authored_basis
