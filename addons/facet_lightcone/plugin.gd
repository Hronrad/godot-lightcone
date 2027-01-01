# Copyright (c) 2027 Hronrad
# SPDX-License-Identifier: MPL-2.0

@tool
extends EditorPlugin

const Lens = preload("relativistic_lens.gd")
const TITLE := "Attach Relativistic Lens"

func _enter_tree() -> void:
	add_tool_menu_item(TITLE, _attach)

func _exit_tree() -> void:
	remove_tool_menu_item(TITLE)

func _attach() -> void:
	var nodes := EditorInterface.get_selection().get_selected_nodes()
	if nodes.size() != 1 or not nodes[0] is Camera3D:
		push_warning("Select one perspective Camera3D first.")
		return
	var camera := nodes[0] as Camera3D
	if camera.projection != Camera3D.PROJECTION_PERSPECTIVE:
		push_warning("Lightcone requires a perspective Camera3D.")
		return
	for child in camera.get_children():
		if child is Lens:
			EditorInterface.edit_node(child)
			return
	var lens := Lens.new()
	lens.name = "RelativisticLens"
	var undo := get_undo_redo()
	undo.create_action(TITLE)
	undo.add_do_method(camera, "add_child", lens, true)
	undo.add_do_method(lens, "set_owner", EditorInterface.get_edited_scene_root())
	undo.add_do_reference(lens)
	undo.add_undo_method(camera, "remove_child", lens)
	undo.commit_action()
	EditorInterface.edit_node(lens)
