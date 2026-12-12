@tool
class_name Attachment extends BoneAttachment3D

@export var meshes: Array[GeometryInstance3D] = []

var _customizer: AttachmentCustomizer

func _ready() -> void:
	var grandparent := get_parent().get_parent()
	if grandparent is AttachmentCustomizer:
		_customizer = grandparent
		var highlight: Node = grandparent.entity.C(Highlight)
		if highlight:
			var temp_meshes = highlight.meshes
			temp_meshes.append_array(meshes)
			highlight.meshes = temp_meshes
