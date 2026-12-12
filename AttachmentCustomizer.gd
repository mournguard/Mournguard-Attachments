@tool
class_name AttachmentCustomizer extends Node

signal gravity_offset_changed(new_offset: float)

@export_category("Configuration")

@export var entity: Entity

## Make sure the supplied attachment sockets are AttachmentHandlers
@export var attachments: Array[AttachmentHandler]:
	set(v):
		attachments = v
		notify_property_list_changed()

@export_storage var _attachment_list: Dictionary[String, Array] = {}
@export_storage var _attachment_values: Dictionary[String, NodePath] = {}

@export_range(0.0, 1.0) var _gravity_offset: float = 0.0:
	set(v):
		_gravity_offset = v
		gravity_offset_changed.emit(v)

func _get_names(attachment: String) -> Array:
	var names := []
	attachment += "List"
	if !_attachment_list.has(attachment): _attachment_list[attachment] = []
	for packed_scene: PackedScene in _attachment_list[attachment]:
		names.append(packed_scene.get_state().get_node_name(0))
	return names

func _get_default(attachment: String) -> NodePath: return _attachment_list[attachment][0]

func _scene_from_name(attachment: String, scene_name: String) -> Node:
	attachment += "List"
	if !_attachment_list.has(attachment): _attachment_list[attachment] = []
	for packed_scene: PackedScene in _attachment_list[attachment]:
		if packed_scene.get_state().get_node_name(0) == scene_name:
			return packed_scene.instantiate()
	return null

func _get_property_list() -> Array:
	var props := []
	for node in attachments:
		if node: props.append({"name": node.name + "List", "type": TYPE_ARRAY, "hint": PROPERTY_HINT_ARRAY_TYPE, "hint_string": "PackedScene"})
	props.append({"name": "Customization", "type": TYPE_NIL, "usage": PROPERTY_USAGE_CATEGORY})
	for node in attachments:
		if node: props.append({"name": node.name, "type": TYPE_STRING, "hint": PROPERTY_HINT_ENUM, "hint_string": ",".join(_get_names(node.name)), "usage": PROPERTY_USAGE_DEFAULT})
	return props

func _get(property: StringName) -> Variant:
	for node in attachments:
		if node and node.name + "List" == property:
			if !_attachment_list.has(property): _attachment_list[property] = []
			return _attachment_list[property]

	if _attachment_values.has(property):
		return _attachment_values[property]

	return null

func _set(property: StringName, value: Variant) -> bool:
	notify_property_list_changed()

	if property.ends_with("List"):
		_attachment_list[property] = value
		return true

	for node in attachments:
		if node.name + "List" == property:
			_attachment_list[property] = value
			return true

		if node.name == property:
			if value is String:
				if value == "":
					_attachment_values[property] = value
					return true

				var scene := _scene_from_name(property, value)
				node.add_child(scene)
				scene.owner = node.owner
				_attachment_values[property] = get_path_to(scene)
				return true

	return false
