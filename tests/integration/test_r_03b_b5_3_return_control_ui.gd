extends TestCase
## MainScene legacy HUD integration through viewport GUI input.

const MAIN_SCENE: PackedScene = preload("res://src/main/main.tscn")
const TOGGLE_PATH: NodePath = ^"Margin/VBox/SingleUnitContent/AutomaticWorkReturn"


func _boot_ui(size: Vector2i = Vector2i(1280, 720)) -> MainScene:
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = size
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_test_child(view)
	var main := MAIN_SCENE.instantiate() as MainScene
	view.add_child(main)
	assert_true(await _until(func() -> bool: return main.get_test_map().get_navigation().is_navigation_ready()))
	assert_false(main.use_d2_2_hud)
	return main


func _until(predicate: Callable, frames: int = 720) -> bool:
	for _frame: int in range(frames):
		if predicate.call():
			return true
		await wait_physics_frames(1)
	return predicate.call()


func _panel(main: MainScene) -> SelectedUnitPanel:
	return main.get_resource_hud().get_selected_unit_panel()


func _toggle(main: MainScene) -> CheckButton:
	return _panel(main).get_node_or_null(TOGGLE_PATH) as CheckButton


func _leader(main: MainScene, name: String = "LeaderA") -> Unit:
	return main.get_node("Units/" + name) as Unit


func _mouse(view: Viewport, point: Vector2, button: MouseButton, down: bool, mask: int = 0) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	event.position = point
	event.global_position = point
	event.button_mask = mask
	view.push_input(event, true)


func _hover(view: Viewport, point: Vector2, relative: Vector2 = Vector2.ZERO) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	event.relative = relative
	view.push_input(event, true)


func _click(view: Viewport, point: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	_hover(view, point)
	_mouse(view, point, button, true, 1 << (int(button) - 1))
	_mouse(view, point, button, false)


func _select(main: MainScene, unit: Unit) -> void:
	main.get_selection_manager().select_single(unit)
	await wait_process_frames(2)


func test_u01_real_toggle_controls_selected_founder() -> void:
	var main := await _boot_ui()
	var leader := _leader(main)
	await _select(main, leader)
	var toggle := _toggle(main)
	if not assert_not_null(toggle, "B5-U01: absent functional return switch in MainScene"):
		return
	assert_true(toggle.is_visible_in_tree())
	assert_false(toggle.button_pressed)
	assert_true(toggle.text.ends_with("Desligado"))
	var revision := leader.get_order_revision()
	_click(main.get_viewport(), toggle.get_global_rect().get_center())
	assert_true(leader.is_automatic_work_return_enabled(), "B5-U01: actual left GUI click changes the Unit")
	assert_true(toggle.button_pressed)
	assert_true(toggle.text.ends_with("Ligado"))
	assert_eq(leader.get_order_revision(), revision)
	assert_null(leader.get_current_order())
	assert_eq(main.get_selection_manager().get_selected_units(), [leader])


func _switch(main: MainScene) -> void:
	_click(main.get_viewport(), _toggle(main).get_global_rect().get_center())


func _key(view: Viewport, code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	view.push_input(event, true)


func _tap_key(view: Viewport, code: Key) -> void:
	_key(view, code, true)
	_key(view, code, false)


func _source(main: MainScene, id: StringName) -> ResourceSource:
	for source: ResourceSource in main.get_test_map().get_all_region_resource_sources():
		if source.get_source_id() == id:
			return source
	return null


func _authorize(main: MainScene, source: ResourceSource) -> WorkTask:
	var gather := main.get_input_controller() as AutonomousGatherInput
	var selection := gather.get_source_selection_model()
	selection.select_single(source)
	assert_true(gather.authorize_selected_category(source.get_resource_id()).get("ok", false))
	return main.get_community_work_board().get_active_task_for_source(source)


func test_u02_individual_and_multi_selection_permissions_and_independence() -> void:
	var main := await _boot_ui()
	var selection := main.get_selection_manager()
	var card := _panel(main)
	var toggle := _toggle(main)
	var a := _leader(main)
	var b := _leader(main, "LeaderB")
	assert_false(card.visible)
	assert_false(toggle.is_visible_in_tree())
	await _select(main, a)
	assert_true(toggle.is_visible_in_tree())
	assert_false(toggle.button_pressed)
	_switch(main)
	await _select(main, b)
	assert_false(toggle.button_pressed)
	_switch(main)
	assert_true(a.is_automatic_work_return_enabled())
	assert_true(b.is_automatic_work_return_enabled())
	selection.set_selection([a, b])
	assert_eq(card.get_selection_mode(), SelectedUnitPanel.SelectionMode.MULTI)
	assert_eq(card.get_header_text(), "2 selecionados")
	assert_false(toggle.is_visible_in_tree())
	assert_null(main.get_viewport().gui_get_focus_owner())
	await _select(main, a)
	assert_true(toggle.button_pressed)
	_switch(main)
	assert_false(a.is_automatic_work_return_enabled())
	assert_true(b.is_automatic_work_return_enabled())
	selection.set_selection([a, b])
	assert_false(toggle.is_visible_in_tree())
	assert_true(card.is_multi_summary_visible())
	assert_true(b.set_automatic_work_return(false))
	await wait_process_frames(2)
	assert_false(toggle.is_visible_in_tree())
	assert_false(a.is_automatic_work_return_enabled())
	assert_false(b.is_automatic_work_return_enabled())

	var spawned := main._test_workers_controller.spawn_temporary_workers()
	if not assert_true(spawned.get("ok", false)):
		return
	var resident: Unit = spawned["workers"][0]
	var other_resident: Unit = spawned["workers"][1]
	await _select(main, resident)
	assert_true(card.is_single_details_visible())
	assert_true(card.get_inspection_meta_text().contains("somente leitura"))
	assert_false(toggle.is_visible_in_tree())
	_tap_key(main.get_viewport(), KEY_SPACE)
	assert_false(resident.is_automatic_work_return_enabled())
	selection.set_selection([a, resident])
	assert_false(toggle.is_visible_in_tree())
	assert_true(card.is_multi_summary_visible())
	selection.set_selection([resident, other_resident])
	assert_false(toggle.is_visible_in_tree())
	assert_true(card.is_multi_summary_visible())
	var baby := a.definition.duplicate() as CharacterDefinition
	baby.age_stage = CharacterDefinition.AgeStage.BABY
	baby.founding_house_origin = CharacterDefinition.FoundingHouseOrigin.DIRECT_DESCENDANT
	a.apply_definition(baby)
	selection.select_single(a)
	await wait_process_frames(2)
	assert_false(selection.is_selected(a))
	assert_false(toggle.is_visible_in_tree())
	selection.clear_selection()
	assert_eq(card.get_selection_mode(), SelectedUnitPanel.SelectionMode.EMPTY)
	assert_false(card.visible)


func test_u02_shared_definition_keeps_gui_preference_per_unit() -> void:
	# Isolate the two same-identity fixtures from the real economy's unique ID domain.
	var view := SubViewport.new()
	view.size = Vector2i(1280, 720)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_test_child(view)
	var panel_scene: PackedScene = preload("res://src/ui/selected_unit_panel.tscn")
	var unit_scene: PackedScene = preload("res://src/units/unit.tscn")
	var card := panel_scene.instantiate() as SelectedUnitPanel
	var a := unit_scene.instantiate() as Unit
	var b := unit_scene.instantiate() as Unit
	var definition := CharacterDefinition.new()
	definition.character_id = &"shared_return_fixture"
	definition.display_name = "Fundador"
	definition.founding_house_origin = CharacterDefinition.FoundingHouseOrigin.ORIGINAL_FOUNDER
	definition.house_affiliation = CharacterDefinition.HouseAffiliation.FOUNDING_HOUSE
	a.definition = definition
	b.definition = definition
	view.add_child(a)
	view.add_child(b)
	view.add_child(card)
	card.set_selected_units([a])
	await wait_process_frames(2)
	var toggle := card.get_node(TOGGLE_PATH) as CheckButton
	assert_true(a.get_definition() == b.get_definition())
	assert_false(toggle.button_pressed)
	_click(view, toggle.get_global_rect().get_center())
	assert_true(a.is_automatic_work_return_enabled())
	assert_false(b.is_automatic_work_return_enabled())
	card.set_selected_units([b])
	assert_false(toggle.button_pressed)
	_click(view, toggle.get_global_rect().get_center())
	assert_true(b.is_automatic_work_return_enabled())
	card.set_selected_units([a])
	_click(view, toggle.get_global_rect().get_center())
	assert_false(a.is_automatic_work_return_enabled())
	assert_true(b.is_automatic_work_return_enabled())


func test_u03_external_events_deduplicate_and_rapid_clicks_follow_domain() -> void:
	var main := await _boot_ui()
	var a := _leader(main)
	var b := _leader(main, "LeaderB")
	await _select(main, a)
	var panel := _panel(main)
	var toggle := _toggle(main)
	var changes: Array[bool] = []
	a.work_policy_changed.connect(func() -> void: changes.append(a.is_automatic_work_return_enabled()))
	var apply_count := panel.get_apply_count()
	assert_true(a.set_automatic_work_return(true))
	assert_true(a.set_automatic_work_return(true))
	await wait_process_frames(3)
	assert_eq(panel.get_apply_count(), apply_count + 1)
	assert_eq(changes, [true])
	assert_eq(a.get_control_mode(), UnitControlState.ControlMode.COMMUNITY_FREE)
	assert_true(toggle.button_pressed)
	assert_true(toggle.text.ends_with("Ligado"))
	apply_count = panel.get_apply_count()
	assert_true(a.set_automatic_work_return(false))
	assert_true(a.set_automatic_work_return(true))
	assert_true(b.set_automatic_work_return(true))
	await wait_process_frames(3)
	assert_eq(panel.get_apply_count(), apply_count)
	assert_eq(changes, [true])
	assert_false(panel.is_processing())
	assert_false(panel.is_physics_processing())
	var revision := a.get_order_revision()
	var visual_events: Array[bool] = []
	toggle.toggled.connect(func(enabled: bool) -> void: visual_events.append(enabled))
	for _repeat: int in range(3):
		_switch(main)
	assert_false(a.is_automatic_work_return_enabled())
	assert_false(toggle.button_pressed)
	assert_true(toggle.text.ends_with("Desligado"))
	await wait_process_frames(3)
	assert_eq(changes, [true, false], "Three clicks produce one consolidated domain publication")
	assert_eq(visual_events, [false, true, false], "Programmatic refresh does not emit toggled")
	assert_eq(panel.get_apply_count(), apply_count + 3)
	assert_eq(a.get_order_revision(), revision)


func test_u03_stale_press_identity_permission_removal_and_teardown() -> void:
	var main := await _boot_ui()
	var a := _leader(main)
	var b := _leader(main, "LeaderB")
	var card := _panel(main)
	var toggle := _toggle(main)
	var view := main.get_viewport()
	await _select(main, a)
	var point := toggle.get_global_rect().get_center()
	var old := card._work_return_pressed
	_hover(view, point)
	_mouse(view, point, MOUSE_BUTTON_LEFT, true, MOUSE_BUTTON_MASK_LEFT)
	await _select(main, b)
	assert_false(a.work_policy_changed.is_connected(card._on_unit_work_policy_changed))
	assert_true(b.work_policy_changed.is_connected(card._on_unit_work_policy_changed))
	old.call()
	_mouse(view, point, MOUSE_BUTTON_LEFT, false)
	assert_false(a.is_automatic_work_return_enabled())
	assert_false(b.is_automatic_work_return_enabled())
	assert_false(toggle.button_pressed)

	# A still apt replacement with a different definition cannot inherit a press that began before the change.
	point = toggle.get_global_rect().get_center()
	_hover(view, point)
	_mouse(view, point, MOUSE_BUTTON_LEFT, true, MOUSE_BUTTON_MASK_LEFT)
	var valid := b.definition.duplicate() as CharacterDefinition
	valid.display_name = "Brena"
	b.apply_definition(valid)
	_mouse(view, point, MOUSE_BUTTON_LEFT, false)
	assert_false(b.is_automatic_work_return_enabled())
	assert_false(toggle.button_pressed)
	assert_true(toggle.text.ends_with("Desligado"))

	_hover(view, point)
	_mouse(view, point, MOUSE_BUTTON_LEFT, true, MOUSE_BUTTON_MASK_LEFT)
	b.apply_definition(null)
	_mouse(view, point, MOUSE_BUTTON_LEFT, false)
	await wait_process_frames(2)
	assert_false(toggle.is_visible_in_tree())
	assert_false(toggle.button_pressed)
	assert_null(view.gui_get_focus_owner())
	assert_false(b.has_individual_work_control())

	await _select(main, a)
	var removed := card._work_return_pressed
	point = toggle.get_global_rect().get_center()
	_hover(view, point)
	_mouse(view, point, MOUSE_BUTTON_LEFT, true, MOUSE_BUTTON_MASK_LEFT)
	assert_true(a.set_automatic_work_return(true))
	a.queue_free()
	removed.call()
	_mouse(view, point, MOUSE_BUTTON_LEFT, false)
	assert_true(a.is_automatic_work_return_enabled())
	await wait_process_frames(3)
	assert_false(toggle.is_visible_in_tree())
	assert_false(card.visible)
	assert_null(card.get_tracked_unit())
	assert_false(is_instance_valid(a))

	b.apply_definition(valid)
	await _select(main, b)
	assert_true(b.set_automatic_work_return(true))
	var closing := card._work_return_pressed
	assert_true(main.request_controlled_teardown().get("ok", false))
	assert_false(b.work_policy_changed.is_connected(card._on_unit_work_policy_changed))
	closing.call()
	assert_true(b.is_automatic_work_return_enabled())
	await wait_process_frames(2)
	assert_false(is_instance_valid(main))


func test_u01_real_toggle_preserves_wood_collection_transport_and_cargo() -> void:
	var main := await _boot_ui()
	var a := _leader(main)
	var tree := _source(main, &"wood_tree_01")
	tree.initial_amount = 20
	tree.max_extract_per_operation = 1
	tree.chop_duration_sec = 0.3
	tree.felling_duration_sec = 0.12
	tree.set_gather_cycle_timings(0.3, 0.0)
	var navigation := main.get_test_map().get_navigation()
	a.global_position = navigation.snap_to_navmesh(tree.global_position + Vector3(-2.05, 0, 0))
	await _select(main, a)
	_switch(main)
	var task := _authorize(main, tree)
	if not assert_true(await _until(func() -> bool: return task.assigned_unit == a and a.get_carry_load().get_amount(&"wood") > 0, 1250)):
		return
	var order := a.get_current_order()
	var revision := a.get_order_revision()
	var load := a.get_carry_load().provenance_snapshot()
	assert_eq(a.get_state(), Unit.State.WORKING)
	_switch(main)
	assert_false(a.is_automatic_work_return_enabled())
	assert_eq(a.get_current_order(), order)
	assert_eq(a.get_order_revision(), revision)
	assert_true(tree.is_worker_reserved(a))
	assert_eq(a.get_carry_load().provenance_snapshot(), load)
	assert_eq(_panel(main).get_state_text(), "Trabalhando")
	_switch(main)
	if not assert_true(await _until(func() -> bool: return a.get_state() == Unit.State.TRANSPORTING, 1250)):
		return
	var transit := a.get_carry_load().provenance_snapshot()
	assert_gt(a.get_carry_load().get_current_weight(), 0)
	_switch(main)
	assert_false(a.is_automatic_work_return_enabled())
	assert_eq(a.get_current_order(), order)
	assert_eq(a.get_order_revision(), revision)
	assert_eq(a.get_carry_load().provenance_snapshot(), transit)
	assert_eq(_panel(main).get_state_text(), "Transportando")
	var inventory := main.get_settlement_inventory()
	var credited := inventory.get_physical_amount(&"wood")
	var discharge: Array[Dictionary] = []
	var on_load := func() -> void:
		if a.get_current_order() != order or not a.get_carry_load().is_empty() or not discharge.is_empty():
			return
		var observed := a.get_carry_load().provenance_snapshot()
		var stock := inventory.get_physical_amount(&"wood")
		_switch(main)
		discharge.append({"revision": a.get_order_revision(), "order": a.get_current_order().get_instance_id(),
			"before": stock, "after": inventory.get_physical_amount(&"wood"),
			"same_load": a.get_carry_load().provenance_snapshot() == observed, "on": a.is_automatic_work_return_enabled()})
	a.get_carry_load().load_changed.connect(on_load)
	var arrived := await _until(func() -> bool: return inventory.get_physical_amount(&"wood") > credited and not discharge.is_empty(), 1650)
	a.get_carry_load().load_changed.disconnect(on_load)
	if assert_true(arrived, "A real GUI click occurs in the protected load_changed discharge"):
		assert_eq(discharge, [{"revision": revision, "order": order.get_instance_id(), "before": credited + int(transit["amounts"]["wood"]),
			"after": credited + int(transit["amounts"]["wood"]), "same_load": true, "on": true}])
	assert_eq(a.get_work_continuity_resource(), &"wood")
	print("B53_GUI ", JSON.stringify({"case": "U01_material", "load": load, "transit": transit, "discharge": discharge,
		"order": order.get_instance_id(), "revision": revision, "wood_before": credited}))



func test_u01_real_toggle_during_construction_and_recovery() -> void:
	var main := await _boot_ui()
	var a := _leader(main)
	var manager := main.get_construction_manager()
	var inventory := main.get_settlement_inventory()
	assert_true(inventory.deposit(&"wood", 12))
	assert_true(inventory.deposit(&"stone", 6))
	var building := preload("res://data/buildings/shelter_basic.tres") as BuildingDefinition
	var plan := manager.try_create_site_from_placement(building, Vector3(-6.0, 0.0, 1.5))
	if not assert_true(plan.get("ok", false)):
		return
	var site: ConstructionSite = plan["site"]
	a.global_position = main.get_camp_storage_zone().global_position
	await _select(main, a)
	_switch(main)
	if not assert_true(main.get_command_controller().command_units_to_site(site, [a])):
		return
	var order := a.get_current_order()
	if not assert_true(await _until(func() -> bool: return site.has_deliverable_transit_claim_for_unit(a), 1250)):
		return
	var revision := a.get_order_revision()
	var cargo := a.get_carry_load().provenance_snapshot()
	var reserved := inventory.get_reservation_amounts(site.reservation_id)
	_switch(main)
	assert_false(a.is_automatic_work_return_enabled())
	assert_true(site.has_deliverable_transit_claim_for_unit(a))
	assert_eq(a.get_current_order(), order)
	assert_eq(a.get_order_revision(), revision)
	assert_eq(a.get_carry_load().provenance_snapshot(), cargo)
	assert_eq(inventory.get_reservation_amounts(site.reservation_id), reserved)
	var cancelled := SiteCancellationTransaction.execute(site, &"b53_gui_t1b")
	if not assert_true(cancelled.get("ok", false)):
		return
	if not assert_true(await _until(func() -> bool: return a.get_current_order() is RecoveryOrder)):
		return
	var recovery := a.get_current_order()
	var recovered_cargo := a.get_carry_load().provenance_snapshot()
	var recovery_revision := a.get_order_revision()
	_switch(main)
	assert_true(a.is_automatic_work_return_enabled())
	_switch(main)
	assert_false(a.is_automatic_work_return_enabled())
	assert_eq(a.get_current_order(), recovery)
	assert_eq(a.get_order_revision(), recovery_revision)
	assert_eq(a.get_carry_load().provenance_snapshot(), recovered_cargo)
	assert_true(await _until(func() -> bool: return recovery.is_finished(), 1650))
	assert_true(recovery.is_succeeded())
	assert_true(a.get_carry_load().is_empty())


func test_u01_movement_retention_real_wait_and_automatic_dispatch_from_gui() -> void:
	var main := await _boot_ui()
	var a := _leader(main)
	var b := _leader(main, "LeaderB")
	var nav := main.get_test_map().get_navigation()
	await _select(main, a)
	var held := MoveOrder.new(nav.snap_to_navmesh(a.global_position + Vector3(-4.0, 0.0, 3.0)))
	assert_true(a.issue_personal_order(held))
	assert_true(await _until(func() -> bool: return held.is_finished()))
	assert_true(held.is_succeeded())
	assert_false(a.has_personal_wait_timer())
	assert_false(a.is_community_dispatch_eligible())
	assert_eq(_panel(main).get_inspection_meta_text(), "Aguardando ordens")
	_switch(main)
	assert_true(a.is_community_dispatch_eligible())
	assert_eq(_panel(main).get_inspection_meta_text(), "Trabalho comunitário")
	assert_false(a.has_personal_wait_timer())
	var back := MoveOrder.new(nav.snap_to_navmesh(a.global_position + Vector3(4.0, 0.0, -3.0)))
	assert_true(a.issue_personal_order(back))
	assert_true(back.is_active())
	assert_false(a.is_personal_wait_timer_active())
	var motion_revision := a.get_order_revision()
	_switch(main)
	assert_false(a.is_automatic_work_return_enabled())
	_switch(main)
	assert_true(a.is_automatic_work_return_enabled())
	assert_eq(a.get_current_order(), back)
	assert_eq(a.get_order_revision(), motion_revision)
	assert_false(a.is_personal_wait_timer_active())
	await _select(main, b)
	assert_false(_toggle(main).button_pressed)
	await _select(main, a)
	assert_true(_toggle(main).button_pressed)
	assert_true(await _until(func() -> bool: return back.is_finished()))
	assert_true(back.is_succeeded())
	assert_true(a.is_personal_wait_timer_active())
	assert_gt(a.get_personal_wait_time_left(), 9.5)
	assert_eq(_panel(main).get_inspection_meta_text(), "Aguardando retorno")
	var revision := a.get_order_revision()
	_switch(main)
	assert_false(a.is_personal_wait_timer_active())
	assert_false(a.is_community_dispatch_eligible())
	assert_eq(a.get_order_revision(), revision)
	var stone := _source(main, &"stone_rock_01")
	var task := _authorize(main, stone)
	assert_null(task.assigned_unit)
	_switch(main)
	assert_true(a.is_community_dispatch_eligible())
	assert_true(await _until(func() -> bool: return task.assigned_unit == a))
	assert_eq(task.assigned_order, a.get_current_order())
	assert_false(b.is_automatic_work_return_enabled())


func _between_button_and_world(rig: RtsCameraRig, screen: Vector2, target: Vector3) -> void:
	var camera := rig.get_camera()
	var plane := Plane(Vector3.UP, target.y)
	var on_plane: Variant = plane.intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))
	if on_plane is Vector3:
		var shift: Vector3 = target - on_plane
		rig.set_focus_position(rig.get_focus_position() + Vector2(shift.x, shift.z))


func _same_world_target(pick: PickResult, node: Node3D) -> bool:
	return pick.resource_source == node or pick.unit == node or pick.construction_site == node


func _probe_world_under_switch(rig: RtsCameraRig, point: Vector2, target: Node3D) -> PickResult:
	var camera := rig.get_camera()
	var picker := WorldPicker.new()
	for height: float in [0.55, 0.22, 0.9, 1.4, 0.05]:
		_between_button_and_world(rig, point, target.global_position + Vector3.UP * height)
		await wait_physics_frames(2)
		var pick := picker.pick_at_screen_pos(camera, point)
		if _same_world_target(pick, target):
			return pick
	return picker.pick_at_screen_pos(camera, point)


func _assert_switch_input_isolated(main: MainScene, a: Unit, switch_point: Vector2) -> void:
	var view := main.get_viewport()
	var rig := main.get_node("RtsCameraRig") as RtsCameraRig
	var selection := main.get_selection_manager()
	var order := a.get_current_order()
	var revision := a.get_order_revision()
	var preference := a.is_automatic_work_return_enabled()
	var anchor := rig.get_focus_position()
	var distance := rig.get_target_zoom_distance()
	_hover(view, switch_point, Vector2(1, 1))
	assert_eq(view.gui_get_hovered_control(), _toggle(main))
	_click(view, switch_point, MOUSE_BUTTON_RIGHT)
	assert_eq(a.is_automatic_work_return_enabled(), preference)
	_click(view, switch_point)
	assert_eq(a.is_automatic_work_return_enabled(), not preference)
	assert_eq(selection.get_selected_units(), [a])
	assert_eq(a.get_order_revision(), revision)
	assert_eq(a.get_current_order(), order)
	assert_false(main.get_input_controller().is_drag_gesture_active())
	assert_eq(rig.get_focus_position(), anchor)
	assert_eq(rig.get_target_zoom_distance(), distance)
	assert_eq((main.get_input_controller() as AutonomousGatherInput).get_source_selection_model().get_selected_sources().size(), 0)


func test_u04_left_right_and_motion_do_not_reach_real_world_targets() -> void:
	var main := await _boot_ui()
	var a := _leader(main)
	var b := _leader(main, "LeaderB")
	var rig := main.get_node("RtsCameraRig") as RtsCameraRig
	var board := main.get_community_work_board()
	var commands := main.get_command_controller()
	var input := main.get_input_controller()
	var events: Array[String] = []
	commands.command_issued.connect(func(_hit: PickResult, _point: Vector3, _count: int, _all: bool) -> void: events.append("order"))
	commands.command_rejected.connect(func(_hit: PickResult, _reason: String) -> void: events.append("rejected"))
	input.construction_site_picked.connect(func(_site: ConstructionSite) -> void: events.append("site"))
	board.task_registered.connect(func(_task: WorkTask) -> void: events.append("registered"))
	board.task_closed.connect(func(_task: WorkTask) -> void: events.append("closed"))
	var inventory := main.get_settlement_inventory()
	assert_true(inventory.deposit(&"wood", 12))
	assert_true(inventory.deposit(&"stone", 6))
	var building := preload("res://data/buildings/shelter_basic.tres") as BuildingDefinition
	var created := main.get_construction_manager().try_create_site_from_placement(building, Vector3(-6.0, 0.0, 1.5))
	if not assert_true(created.get("ok", false)):
		return
	await _select(main, a)
	var point := _toggle(main).get_global_rect().get_center()
	rig.set_map_bounds(Rect2(-180.0, -180.0, 360.0, 360.0))
	var picker := WorldPicker.new()
	_between_button_and_world(rig, point, Vector3(2.0, 0.0, 7.0))
	await wait_physics_frames(2)
	var ground := picker.pick_at_screen_pos(rig.get_camera(), point)
	assert_eq(ground.kind, PickResult.Kind.GROUND, "The camera's real ray through the button hits terrain")
	_assert_switch_input_isolated(main, a, point)
	var nodes: Array[Node3D] = [_source(main, &"wood_tree_01"), _source(main, &"stone_rock_01"),
		_source(main, &"food_bush_01"), b, created["site"] as ConstructionSite]
	var verified: Array[StringName] = []
	for target: Node3D in nodes:
		if not assert_not_null(target):
			continue
		var actual := await _probe_world_under_switch(rig, point, target)
		if assert_true(_same_world_target(actual, target), "The physical ray passes through the toggle to %s (observed %s)" % [target.name, actual.kind]):
			verified.append(target.name)
			_assert_switch_input_isolated(main, a, point)
	assert_eq(verified.size(), 5)
	assert_true(events.is_empty(), "Neither valid nor rejected commands can follow the button events")
	assert_true(board.get_active_tasks().is_empty())
	var gap := _panel(main).get_global_rect().position + Vector2(3, 3)
	_hover(main.get_viewport(), gap)
	assert_ne(main.get_viewport().gui_get_hovered_control(), _toggle(main))
	assert_eq(_panel(main).mouse_filter, Control.MOUSE_FILTER_IGNORE)
	print("B53_GUI ", JSON.stringify({"case": "U04", "ground": ground.kind, "world_targets": verified, "world_events": events}))


func test_u04_keyboard_escape_and_cooperative_pause() -> void:
	var main := await _boot_ui()
	var view := main.get_viewport()
	var a := _leader(main)
	await _select(main, a)
	var toggle := _toggle(main)
	# Headless SubViewport has no platform focus. Start native Tab navigation from a focused GUI control.
	var focus_origin := Button.new()
	focus_origin.name = "HarnessFocusOrigin"
	focus_origin.position = Vector2(20, 100)
	view.add_child(focus_origin)
	focus_origin.focus_next = focus_origin.get_path_to(toggle)
	focus_origin.grab_focus()
	assert_eq(toggle.focus_mode, Control.FOCUS_ALL)
	_tap_key(view, KEY_TAB)
	if not assert_eq(view.gui_get_focus_owner(), toggle, "Native Tab moves focus to the switch"):
		return
	_tap_key(view, KEY_SPACE)
	assert_true(a.is_automatic_work_return_enabled())
	assert_true(toggle.button_pressed)
	_tap_key(view, KEY_ESCAPE)
	assert_eq(main.get_selection_manager().get_selection_count(), 0)
	assert_null(view.gui_get_focus_owner())
	assert_false(toggle.is_visible_in_tree())
	await _select(main, a)
	assert_true(toggle.button_pressed)
	assert_true(a.issue_personal_order(MoveOrder.new(a.global_position)))
	assert_true(a.is_personal_wait_timer_active())
	var before := a.get_personal_wait_time_left()
	var token := a.get_personal_wait_token_id()
	var revision := a.get_order_revision()
	var position := a.global_position
	var clock := main.get_economy_clock()
	var pause := D2SimulationPauseController.new()
	add_test_child(pause)
	var rig := main.get_node("RtsCameraRig") as RtsCameraRig
	pause.configure(rig, clock)
	assert_true(pause.request_pause(D2SimulationPauseController.REASON_HUD_PAUSE))
	assert_true(rig.is_input_locked())
	_switch(main)
	_tap_key(view, KEY_SPACE)
	await wait_process_frames(4)
	assert_true(a.is_automatic_work_return_enabled())
	assert_eq(a.get_personal_wait_time_left(), before)
	assert_eq(a.get_personal_wait_token_id(), token)
	assert_eq(a.get_order_revision(), revision)
	assert_eq(a.global_position, position)
	assert_true(pause.has_reason(D2SimulationPauseController.REASON_HUD_PAUSE))
	pause.release_all_owned_pauses()
	assert_false(rig.is_input_locked())
	_switch(main)
	assert_false(a.is_automatic_work_return_enabled())
	assert_false(a.is_personal_wait_timer_active())
	var nav := main.get_test_map().get_navigation()
	var motion := MoveOrder.new(nav.snap_to_navmesh(a.global_position + Vector3(-4.0, 0.0, 3.0)))
	assert_true(a.issue_personal_order(motion))
	assert_true(motion.is_active())
	var paused_position := a.global_position
	assert_true(pause.request_pause(D2SimulationPauseController.REASON_HUD_PAUSE))
	_switch(main)
	await wait_process_frames(4)
	assert_eq(a.global_position, paused_position)
	assert_eq(a.get_current_order(), motion)
	assert_false(a.is_automatic_work_return_enabled())
	pause.release_all_owned_pauses()
	assert_true(await _until(func() -> bool: return motion.is_succeeded()))


func test_u05_card_and_control_fit_both_resolution_layouts() -> void:
	var main := await _boot_ui()
	var view := main.get_viewport() as SubViewport
	var a := _leader(main)
	await _select(main, a)
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		view.size = size
		main.get_autonomous_gather_feedback().show_message("Madeira autorizada para coleta.")
		await wait_process_frames(3)
		var panel := _panel(main)
		var toggle := _toggle(main)
		var visible_area := view.get_visible_rect()
		assert_true(visible_area.encloses(panel.get_global_rect()))
		assert_true(panel.get_global_rect().encloses(toggle.get_global_rect()))
		assert_true(toggle.size.x >= toggle.get_combined_minimum_size().x)
		assert_true(toggle.size.y >= toggle.get_combined_minimum_size().y)
		assert_false(toggle.get_global_rect().intersects(panel._weight_label.get_global_rect()))
		assert_false(panel.get_global_rect().intersects(main.get_resource_hud().get_stockpile_panel().get_global_rect()))
		assert_false(panel.get_global_rect().intersects(main.get_autonomous_gather_feedback().get_global_rect()))
		assert_true(panel.get_inspection_meta_text().length() > 0)
		assert_true(panel.get_carried_text(&"wood").contains("Madeira"))
		assert_false(main.use_d2_2_hud)
		var previous := a.is_automatic_work_return_enabled()
		_switch(main)
		assert_eq(a.is_automatic_work_return_enabled(), not previous)
		assert_eq(toggle.button_pressed, not previous)


func test_b54_p03_membership_age_and_orders_agree_with_visible_control() -> void:
	var main := await _boot_ui()
	var unit := _leader(main)
	var selection := main.get_selection_manager()
	var original := unit.get_definition()
	var control := _toggle(main)
	var cases := [
		["spouse", CharacterDefinition.FoundingHouseOrigin.EXTERNAL_SPOUSE, CharacterDefinition.AgeStage.ADULT, true, true],
		["youth", CharacterDefinition.FoundingHouseOrigin.DIRECT_DESCENDANT, CharacterDefinition.AgeStage.YOUTH, true, true],
		["child", CharacterDefinition.FoundingHouseOrigin.DIRECT_DESCENDANT, CharacterDefinition.AgeStage.CHILD, true, false],
		["resident_child", CharacterDefinition.FoundingHouseOrigin.NONE, CharacterDefinition.AgeStage.CHILD, false, false],
		["baby", CharacterDefinition.FoundingHouseOrigin.DIRECT_DESCENDANT, CharacterDefinition.AgeStage.BABY, false, false],
		["resident_adult", CharacterDefinition.FoundingHouseOrigin.NONE, CharacterDefinition.AgeStage.ADULT, false, false],
	]
	for profile: Array in cases:
		var definition := original.duplicate() as CharacterDefinition
		definition.character_id = StringName("b54_" + str(profile[0]))
		definition.age_stage = profile[2]
		definition.founding_house_origin = profile[1]
		if definition.founding_house_origin == CharacterDefinition.FoundingHouseOrigin.NONE:
			definition.house_affiliation = CharacterDefinition.HouseAffiliation.COMMUNITY
		selection.clear_selection()
		unit.apply_definition(definition)
		if not assert_true(definition.is_valid(), str(profile[0])):
			continue
		selection.select_single(unit)
		await wait_process_frames(2)
		var apt: bool = profile[3]
		assert_eq(selection.is_selected(unit), definition.age_stage != CharacterDefinition.AgeStage.BABY)
		assert_eq(control.is_visible_in_tree(), apt, str(profile[0]))
		assert_false(unit.is_automatic_work_return_enabled())
		assert_eq(unit.issue_personal_order(MoveOrder.new(unit.global_position)), apt, str(profile[0]))
		assert_eq(UnitControlPermissions.can_receive_personal_order(unit, UnitControlPermissions.PersonalCommandKind.GATHER_FOOD), apt)
		for kind: UnitControlPermissions.PersonalCommandKind in [
			UnitControlPermissions.PersonalCommandKind.GATHER_WOOD,
			UnitControlPermissions.PersonalCommandKind.GATHER_STONE,
			UnitControlPermissions.PersonalCommandKind.CONSTRUCT_SITE,
		]:
			assert_eq(UnitControlPermissions.can_receive_personal_order(unit, kind), profile[4])
		if apt:
			_switch(main)
			assert_true(control.button_pressed)
			assert_true(unit.is_automatic_work_return_enabled())
		else:
			assert_false(unit.set_automatic_work_return(true))
			assert_eq(UnitControlPermissions.can_participate_in_community_work(unit, WorkTask.Kind.GATHER_FOOD),
				definition.age_stage != CharacterDefinition.AgeStage.BABY)


func test_b54_t06_invalid_definition_revokes_wait_but_preserves_physical_custody() -> void:
	var main := await _boot_ui()
	var unit := _leader(main)
	var definition := unit.get_definition()
	var tree := _source(main, &"wood_tree_01")
	tree.chop_duration_sec = 0.16
	tree.felling_duration_sec = 0.10
	tree.max_extract_per_operation = 1
	tree.set_gather_cycle_timings(0.24, 0.0)
	var nav := main.get_test_map().get_navigation()
	unit.global_position = nav.snap_to_navmesh(tree.global_position + Vector3(-2.1, 0.0, 0.0))
	assert_true(unit.set_automatic_work_return(true))
	var task := _authorize(main, tree)
	if not assert_not_null(task):
		return
	if not assert_true(await _until(func() -> bool: return unit.get_carry_load().get_amount(&"wood") > 0, 1000)):
		return
	var load := unit.get_carry_load()
	var before := load.provenance_snapshot()
	var weight := load.get_current_weight()
	var stock := main.get_settlement_inventory().get_all_physical_amounts()
	assert_true(unit.issue_personal_order(MoveOrder.new(unit.global_position)))
	if not assert_true(unit.is_personal_wait_timer_active()):
		return
	var token := unit.get_personal_wait_token_id()
	var revision := unit.get_order_revision()
	var same_character := definition.duplicate() as CharacterDefinition
	same_character.display_name = "Fundador em espera"
	unit.apply_definition(same_character)
	assert_true(unit.is_automatic_work_return_enabled(), "Valid changes for the same eligible identity retain preference")
	assert_eq(unit.get_personal_wait_token_id(), token)
	assert_eq(unit.get_order_revision(), revision)
	await _select(main, unit)
	assert_true(_toggle(main).is_visible_in_tree())
	assert_true(_toggle(main).button_pressed)
	var invalid := same_character.duplicate() as CharacterDefinition
	invalid.move_speed = 0.0
	assert_eq(invalid.character_id, definition.character_id)
	assert_false(invalid.is_valid())
	unit.apply_definition(invalid)
	unit._on_personal_wait_timeout(token, revision)
	await wait_process_frames(3)
	assert_false(unit.is_personal_wait_timer_active())
	assert_false(unit.is_automatic_work_return_enabled())
	assert_false(unit.is_community_dispatch_eligible())
	assert_false(unit.is_community_dispatch_eligible(task))
	assert_null(unit.get_current_order())
	assert_false(_toggle(main).is_visible_in_tree())
	assert_eq(load.provenance_snapshot(), before)
	assert_eq(load.get_current_weight(), weight)
	assert_eq(main.get_settlement_inventory().get_all_physical_amounts(), stock)
	unit.apply_definition(definition)
	await _select(main, unit)
	assert_true(_toggle(main).is_visible_in_tree())
	assert_false(_toggle(main).button_pressed, "Invalid identity revoked permission and a fresh eligible entry defaults off")
	unit._on_personal_wait_timeout(token, revision)
	assert_false(unit.is_personal_wait_timer_active())
	assert_false(unit.is_community_dispatch_eligible(task))
	assert_eq(load.provenance_snapshot(), before)
	print("B54_T06 ", JSON.stringify({"token": token, "revision": revision, "load": before, "stock": stock}))
