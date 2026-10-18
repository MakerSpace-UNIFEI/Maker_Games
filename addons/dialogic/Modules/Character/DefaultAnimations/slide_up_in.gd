extends DialogicAnimation

func animate() -> void:
	if node == null or not is_instance_valid(node):
		finished_once.emit()
		return

	var tween := (node.create_tween() as Tween)
	if tween == null:
		finished_once.emit()
		return

	tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

	var start_position_y: float = get_viewport_size().y + get_node_origin().y
	var parent_pos_y: float = node.get_parent().global_position.y if (node.get_parent() != null and "global_position" in node.get_parent()) else 0.0
	var end_position_y: float = base_position.y + parent_pos_y

	if is_reversed:
		tween.set_ease(Tween.EASE_IN)
		start_position_y = end_position_y
		end_position_y = get_viewport_size().y + get_node_origin().y

	node.global_position.y = start_position_y
	tween.tween_property(node, 'global_position:y', end_position_y, time)

	await tween.finished
	finished_once.emit()


func _get_named_variations() -> Dictionary:
	return {
		"slide in up": {"reversed": false, "type": AnimationType.IN},
		"slide out down": {"reversed": true, "type": AnimationType.OUT},
	}
