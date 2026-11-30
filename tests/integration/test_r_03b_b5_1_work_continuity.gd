extends TestCase

const MAIN_SCENE: PackedScene = preload("res://src/main/main.tscn")


func _boot() -> MainScene:
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(1280, 720)
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_test_child(view)
	var main := MAIN_SCENE.instantiate() as MainScene
	view.add_child(main)
	assert_true(await _until(func() -> bool: return main.get_test_map().get_navigation().is_navigation_ready()))
	return main


func _until(predicate: Callable, steps: int = 480) -> bool:
	for _step: int in range(steps):
		if predicate.call():
			return true
		await wait_physics_frames(1)
	return predicate.call()


func _source(main: MainScene, source_id: StringName) -> ResourceSource:
	for source: ResourceSource in main.get_test_map().get_all_region_resource_sources():
		if source.get_source_id() == source_id:
			return source
	return null


func _authorize(main: MainScene, resource_id: StringName, sources: Array[ResourceSource]) -> void:
	var input := main.get_input_controller() as AutonomousGatherInput
	var selection := input.get_source_selection_model()
	selection.clear()
	selection.add_sources(sources)
	assert_true(bool(input.authorize_selected_category(resource_id).get("ok", false)))


func test_b5_p01_default_founders_do_not_join_authorized_work() -> void:
	var main := await _boot()
	var stone := _source(main, &"stone_rock_01")
	_authorize(main, &"stone", [stone])
	await wait_process_frames(4)
	var task := main.get_community_work_board().get_active_task_for_source(stone)
	if assert_not_null(task):
		assert_null(task.assigned_unit, "B5-P01: authorizing community work does not command either founder")
		assert_eq(task.state, WorkTask.State.PENDING_WORKERS)
	for unit: Unit in main.get_units():
		assert_false(unit.has_personal_wait_timer())


func test_b5_o01_default_founder_finishes_move_without_wait() -> void:
	var main := await _boot()
	var leader := main.get_node("Units/LeaderA") as Unit
	var move := MoveOrder.new(leader.global_position)
	assert_true(leader.issue_personal_order(move))
	assert_true(await _until(func() -> bool: return move.is_finished()))
	assert_true(move.is_succeeded())
	assert_false(leader.has_personal_wait_timer(), "B5-O01: initially disabled founder must remain without a D-05 timer")
	assert_eq(leader.get_control_mode(), UnitControlState.ControlMode.COMMUNITY_FREE)


func _leader(main: MainScene, path: String = "Units/LeaderA") -> Unit:
	return main.get_node(path) as Unit


func _cancel(main: MainScene, resource_id: StringName, sources: Array[ResourceSource]) -> int:
	var input := main.get_input_controller() as AutonomousGatherInput
	var selection := input.get_source_selection_model()
	selection.clear()
	selection.add_sources(sources)
	return int(input.cancel_selected_category(resource_id).get("cancelled_count", 0))


func _start_personal_gather(main: MainScene, unit: Unit, source: ResourceSource) -> bool:
	main.get_selection_manager().select_single(unit)
	return main.get_command_controller().command_at(PickResult.from_resource_source(
		source, source.global_position, Vector3.UP
	))


func _short_tree(tree: ResourceSource, amount: int) -> void:
	tree.initial_amount = amount
	tree.max_extract_per_operation = 1
	tree.chop_duration_sec = 0.22
	tree.felling_duration_sec = 0.12
	tree.set_gather_cycle_timings(0.20, 0.0)


func _snapshot(unit: Unit, source: ResourceSource = null) -> Dictionary:
	var load := unit.get_carry_load()
	var order := unit.get_current_order()
	return {
		"unit": unit.get_character_id(),
		"revision": unit.get_order_revision(),
		"order": order.get_instance_id() if order != null else 0,
		"origin": unit.get_active_order_origin(),
		"category": unit.get_work_continuity_resource(),
		"region": unit.get_meta(&"region_id", &""),
		"weight": load.get_current_weight(),
		"amounts": load.get_all_amounts(),
		"provenance": load.provenance_snapshot(),
		"source": source.get_source_id() if source != null else &"",
		"slot": source.is_worker_reserved(unit) if source != null else false,
	}


func _deliver(main: MainScene, unit: Unit) -> bool:
	var region := main.get_construction_manager().get_region_id()
	return unit.issue_personal_order(DeliverToCampOrder.new(
		main.get_camp_storage_zone(), main.get_settlement_inventory(), true, region
	))


func test_b5_p02_p05_policy_permission_and_shared_definition_independence() -> void:
	var main := await _boot()
	var u1 := preload("res://src/units/unit.tscn").instantiate() as Unit
	var u2 := preload("res://src/units/unit.tscn").instantiate() as Unit
	var shared := _leader(main).get_definition()
	u1.definition = shared
	u2.definition = shared
	add_test_child(u1)
	add_test_child(u2)
	var changes: Array[bool] = []
	u1.work_policy_changed.connect(func() -> void: changes.append(u1.is_automatic_work_return_enabled()))
	assert_true(u1.get_definition() == u2.get_definition(), "One Resource instance")
	assert_true(u1.set_automatic_work_return(true))
	assert_true(u1.set_automatic_work_return(true))
	await wait_process_frames(2)
	assert_eq(changes, [true])
	assert_false(u2.is_automatic_work_return_enabled())
	assert_eq(u1.get_order_revision(), 0)
	var child := shared.duplicate() as CharacterDefinition
	child.character_id = &"b5_child"
	child.founding_house_origin = CharacterDefinition.FoundingHouseOrigin.DIRECT_DESCENDANT
	child.age_stage = CharacterDefinition.AgeStage.CHILD
	u1.apply_definition(child)
	assert_true(u1.has_individual_work_control())
	assert_false(u1.is_automatic_work_return_enabled(), "A new identity defaults off")
	assert_true(UnitControlPermissions.can_receive_personal_order(u1, UnitControlPermissions.PersonalCommandKind.GATHER_FOOD))
	assert_false(UnitControlPermissions.can_receive_personal_order(u1, UnitControlPermissions.PersonalCommandKind.GATHER_WOOD))
	child = child.duplicate() as CharacterDefinition
	child.age_stage = CharacterDefinition.AgeStage.BABY
	u1.apply_definition(child)
	assert_false(u1.set_automatic_work_return(true))
	u1.apply_definition(null)
	assert_false(u1.set_automatic_work_return(true))
	var invalid := shared.duplicate() as CharacterDefinition
	invalid.character_id = &""
	u1.apply_definition(invalid)
	assert_false(u1.set_automatic_work_return(true))
	var spawned := main._test_workers_controller.spawn_temporary_workers()
	assert_true(bool(spawned.get("ok", false)))
	_authorize(main, &"stone", [_source(main, &"stone_rock_01")])
	await wait_process_frames(3)
	var task := main.get_community_work_board().get_active_task_for_source(_source(main, &"stone_rock_01"))
	if assert_not_null(task.assigned_unit):
		assert_false(task.assigned_unit.set_automatic_work_return(true))
		assert_false(task.assigned_unit.has_individual_work_control())
		assert_false(task.assigned_unit.issue_personal_order(MoveOrder.new(task.assigned_unit.global_position)))


func test_b5_c01_c03_e01_e02_toggle_and_refused_move_preserve_material_and_order() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var tree := _source(main, &"wood_tree_01")
	_short_tree(tree, 3)
	var nav := main.get_test_map().get_navigation()
	leader.global_position = nav.snap_to_navmesh(tree.global_position + Vector3(-2.1, 0.0, 0.0))
	assert_true(leader.set_automatic_work_return(true))
	_authorize(main, &"wood", [tree])
	var task := main.get_community_work_board().get_active_task_for_source(tree)
	var material_event: Array[Dictionary] = []
	var authorization := task.tree_cut_authorization
	tree.amount_changed.connect(func(_source_arg: ResourceSource, _amount: int, delta: int) -> void:
		if delta >= 0 or not material_event.is_empty():
			return
		var before := _snapshot(leader, tree)
		var changed := leader.set_automatic_work_return(false)
		var refused := not leader.issue_personal_order(MoveOrder.new(leader.global_position))
		material_event.append({
			"before": before, "after": _snapshot(leader, tree), "refused": refused,
			"changed": changed, "authorization_preserved": task.tree_cut_authorization == authorization,
		})
	)
	if not assert_true(await _until(func() -> bool: return not material_event.is_empty(), 1100), "Real tree extraction"):
		return
	assert_true(material_event[0]["refused"])
	assert_true(material_event[0]["changed"])
	assert_true(material_event[0]["authorization_preserved"])
	assert_eq(material_event[0]["after"], material_event[0]["before"])
	assert_true(bool(material_event[0]["before"]["slot"]))
	assert_gt(int(material_event[0]["before"]["weight"]), 0)
	assert_gt((material_event[0]["before"]["provenance"]["ledger"]["lots"] as Dictionary).size(), 0)
	print("B5_ECONOMY C01_E01_E02 ", JSON.stringify(material_event[0]))
	var foreign_identity := leader.get_definition().duplicate() as CharacterDefinition
	foreign_identity.character_id = &"b5_unrelated_cargo_owner"
	leader.apply_definition(foreign_identity)
	assert_eq(leader.get_character_id(), material_event[0]["before"]["unit"])
	assert_eq(leader.get_carry_load().provenance_snapshot(), material_event[0]["before"]["provenance"])
	var gather := leader.get_current_order() as GatherResourceOrder
	if not assert_not_null(gather):
		return
	var revision := leader.get_order_revision()
	assert_true(await _until(func() -> bool: return leader.get_state() == Unit.State.TRANSPORTING or leader.get_current_order() != gather))
	if assert_true(leader.get_current_order() == gather, "Transportation actually observed"):
		var before_transit := _snapshot(leader, tree)
		assert_true(leader.set_automatic_work_return(true))
		assert_true(leader.set_automatic_work_return(false))
		assert_eq(_snapshot(leader, tree), before_transit)
		assert_eq(leader.get_order_revision(), revision)
	var discharge: Array[Dictionary] = []
	var inventory := main.get_settlement_inventory()
	inventory.inventory_changed.connect(func() -> void:
		if leader.get_current_order() == gather and discharge.is_empty():
			var before := _snapshot(leader, tree)
			leader.set_automatic_work_return(true)
			leader.set_automatic_work_return(false)
			discharge.append({"before": before, "after": _snapshot(leader, tree)})
	)
	assert_true(await _until(func() -> bool: return gather.is_finished(), 1200))
	assert_true(gather.is_succeeded())
	if assert_eq(discharge.size(), 1, "Legitimate discharge event"):
		assert_eq(discharge[0]["before"], discharge[0]["after"])
		print("B5_ECONOMY C03 ", JSON.stringify(discharge[0]))
	assert_eq(leader.get_work_continuity_resource(), &"wood")


func test_b5_c05_c08_personal_wood_continues_groups_exhaustion_and_explicit_cancel() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var first := _source(main, &"wood_tree_01")
	var second := _source(main, &"wood_tree_02")
	var third := _source(main, &"wood_tree_03")
	var fourth := _source(main, &"wood_tree_04")
	var stone := _source(main, &"stone_rock_01")
	var board := main.get_community_work_board()
	var nav := main.get_test_map().get_navigation()
	_short_tree(first, 2)
	_short_tree(second, 2)
	leader.global_position = nav.snap_to_navmesh(first.global_position + Vector3(-2.1, 0.0, 0.0))
	_authorize(main, &"stone", [stone])
	if not assert_true(_start_personal_gather(main, leader, first)):
		return
	assert_eq(leader.get_work_continuity_resource(), &"wood")
	_authorize(main, &"wood", [second])
	var second_task := board.get_active_task_for_source(second)
	var first_order := leader.get_current_order()
	assert_true(await _until(func() -> bool: return first_order.is_finished(), 1500), "Natural first tree plus physical discharge")
	assert_true(first_order.is_succeeded())
	assert_true(await _until(func() -> bool: return second_task.assigned_unit == leader), "A new community group of the same category is eligible")
	assert_null(board.get_active_task_for_source(stone).assigned_unit)
	assert_true(await _until(func() -> bool: return second.is_depleted() and leader.get_current_order() == null, 1500))
	assert_eq(leader.get_work_continuity_resource(), &"wood")
	_authorize(main, &"wood", [third])
	_authorize(main, &"wood", [fourth])
	var third_task := board.get_active_task_for_source(third)
	var fourth_task := board.get_active_task_for_source(fourth)
	assert_ne(third_task.group_id, fourth_task.group_id)
	assert_true(await _until(func() -> bool: return third_task.assigned_unit == leader), "Natural exhaustion retains wood for a later authorization")
	assert_eq(_cancel(main, &"wood", [fourth]), 1)
	assert_eq(leader.get_work_continuity_resource(), &"wood", "Partial cancellation keeps the rest of the scope")
	assert_eq(_cancel(main, &"wood", [third]), 1)
	assert_eq(leader.get_work_continuity_resource(), &"", "Explicit cancellation ends the last wood scope")
	_authorize(main, &"wood", [fourth])
	await wait_process_frames(4)
	assert_null(board.get_active_task_for_source(fourth).assigned_unit, "Fresh authorization alone does not resurrect prior continuity")
	assert_null(board.get_active_task_for_source(stone).assigned_unit)


func test_b5_o06_personal_delivery_preserves_existing_context_and_cannot_create_one() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var tree := _source(main, &"wood_tree_01")
	_short_tree(tree, 7)
	var nav := main.get_test_map().get_navigation()
	leader.global_position = nav.snap_to_navmesh(tree.global_position + Vector3(-2.0, 0.0, 0.0))
	if not assert_true(_start_personal_gather(main, leader, tree)):
		return
	if not assert_true(await _until(func() -> bool: return leader.get_carry_load().get_amount(&"wood") > 0, 1150)):
		return
	var cargo := _snapshot(leader, tree)
	assert_gt(int(cargo["weight"]), 0)
	assert_true(_deliver(main, leader))
	assert_eq(leader.get_work_continuity_resource(), &"wood")
	assert_false(tree.is_worker_reserved(leader))
	assert_eq(leader.get_carry_load().provenance_snapshot(), cargo["provenance"], "Delivery begins with the same exact cargo")
	print("B5_ECONOMY Q04 ", JSON.stringify({"before": cargo, "delivery": _snapshot(leader, tree)}))
	assert_true(await _until(func() -> bool: return leader.get_current_order() == null, 1200))
	assert_true(leader.get_carry_load().is_empty())
	assert_eq(leader.get_work_continuity_resource(), &"wood")
	var stone := _source(main, &"stone_rock_01")
	stone.set_gather_cycle_timings(0.20, 0.0)
	assert_true(_start_personal_gather(main, leader, stone))
	assert_eq(leader.get_work_continuity_resource(), &"stone")
	assert_true(await _until(func() -> bool: return leader.get_carry_load().get_amount(&"stone") > 0, 1200))
	var before_move := _snapshot(leader, stone)
	assert_gt(int(before_move["weight"]), 0)
	assert_true(leader.issue_personal_order(MoveOrder.new(leader.global_position)))
	var held := _snapshot(leader, stone)
	assert_eq(held["provenance"], before_move["provenance"])
	assert_eq(held["weight"], before_move["weight"])
	assert_false(stone.is_worker_reserved(leader))
	assert_false(leader.has_personal_wait_timer())
	assert_eq(leader.get_work_continuity_resource(), &"")
	print("B5_ECONOMY O01 ", JSON.stringify({"before": before_move, "held": held}))
	assert_true(_deliver(main, leader))
	assert_true(await _until(func() -> bool: return leader.get_current_order() == null, 1200))
	assert_true(leader.get_carry_load().is_empty())
	assert_eq(leader.get_work_continuity_resource(), &"")
	assert_false(leader.is_community_dispatch_eligible())


func test_b5_t01_t06_live_preference_pause_and_obsolete_wait_callbacks() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var nav := main.get_test_map().get_navigation()
	var target := nav.snap_to_navmesh(leader.global_position + Vector3(-4.0, 0.0, 3.0))
	var move := MoveOrder.new(target)
	assert_true(leader.issue_personal_order(move))
	assert_eq(leader.get_current_order(), move)
	assert_false(leader.has_personal_wait_timer())
	assert_true(leader.set_automatic_work_return(true), "The preference at arrival controls the decision")
	assert_true(await _until(func() -> bool: return move.is_finished()))
	assert_true(move.is_succeeded())
	assert_true(leader.is_personal_wait_timer_active())
	assert_gt(leader.get_personal_wait_time_left(), 9.5)
	var token := leader.get_personal_wait_token_id()
	var revision := leader.get_order_revision()
	assert_false(leader.issue_personal_order(null))
	assert_eq(leader.get_personal_wait_token_id(), token)
	var timer_left := leader.get_personal_wait_time_left()
	var pause := D2SimulationPauseController.new()
	add_test_child(pause)
	pause.configure(main.get_node("RtsCameraRig") as RtsCameraRig, main.get_economy_clock())
	pause.request_pause(D2SimulationPauseController.REASON_HUD_PAUSE)
	await wait_process_frames(4)
	assert_eq(leader.get_personal_wait_time_left(), timer_left)
	pause.release_all_owned_pauses()
	assert_true(leader.set_automatic_work_return(false))
	assert_false(leader.is_personal_wait_timer_active())
	assert_eq(leader.get_order_revision(), revision)
	assert_true(leader.set_automatic_work_return(true))
	assert_true(leader.is_community_dispatch_eligible())
	assert_false(leader.is_personal_wait_timer_active())
	assert_true(leader.issue_personal_order(MoveOrder.new(leader.global_position)))
	assert_true(leader.is_personal_wait_timer_active())
	leader._on_personal_wait_timeout(token, revision)
	assert_true(leader.is_personal_wait_timer_active(), "Obsolete timer cannot release a fresh wait")
	leader.apply_definition(null)
	assert_false(leader.has_individual_work_control())
	assert_false(leader.is_personal_wait_timer_active())
	assert_false(leader.is_community_dispatch_eligible())


func test_b5_o05_failed_movement_distinguishes_started_and_never_started() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var nav := main.get_test_map().get_navigation()
	var tree := _source(main, &"wood_tree_01")
	for enabled: bool in [false, true]:
		assert_true(leader.set_automatic_work_return(enabled))
		assert_true(_start_personal_gather(main, leader, tree))
		assert_eq(leader.get_work_continuity_resource(), &"wood")
		assert_false(leader.issue_personal_order(MoveOrder.new(Vector3.INF)))
		assert_eq(leader.get_work_continuity_resource(), &"wood", "Synchronous failure before starting preserves context")
		assert_null(leader.get_current_order(), "A finished predecessor is never resurrected")
		var target := nav.snap_to_navmesh(leader.global_position + Vector3(-3.0, 0.0, 2.0))
		var moving := MoveOrder.new(target)
		assert_true(leader.issue_personal_order(moving))
		if not assert_eq(moving.status, UnitOrder.Status.RUNNING):
			return
		assert_eq(leader.get_work_continuity_resource(), &"", "An effective repositioning ends continuity")
		var origin := leader.global_position
		if not assert_true(await _until(func() -> bool: return leader.global_position.distance_to(origin) > 0.4)):
			return
		assert_false(moving.is_finished(), "Q06 requires real travel before congestion")
		var direction := (moving.resolved_target - leader.global_position).slide(Vector3.UP).normalized()
		var blocker := StaticBody3D.new()
		blocker.collision_layer = CollisionLayers.MASK_OBSTACLES
		blocker.collision_mask = 0
		var shape := CollisionShape3D.new()
		var wall := BoxShape3D.new()
		wall.size = Vector3(12.0, 3.0, 0.32)
		shape.shape = wall
		blocker.add_child(shape)
		main.get_test_map().add_child(blocker)
		blocker.global_position = leader.global_position + direction * 0.9 + Vector3.UP
		blocker.look_at(blocker.global_position + direction)
		var failed := await _until(func() -> bool: return moving.is_finished(), 900)
		blocker.queue_free()
		await wait_physics_frames(2)
		assert_true(failed)
		assert_eq(moving.status, UnitOrder.Status.FAILED)
		assert_eq(moving.failure_reason, UnitOrder.REASON_STUCK)
		assert_gt(leader.global_position.distance_to(moving.resolved_target), 0.6)
		assert_false(leader.is_personal_wait_timer_active())
		assert_eq(leader.is_community_dispatch_eligible(), enabled)


func test_b5_d01_d05_policy_rechecked_before_install_and_after_assumption() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var other := _leader(main, "Units/LeaderB")
	var stone := _source(main, &"stone_rock_01")
	var wood := _source(main, &"wood_tree_01")
	var board := main.get_community_work_board()
	var dispatch := main.get_community_task_dispatcher()
	var commands := main.get_command_controller()
	_authorize(main, &"stone", [stone])
	var task := board.get_active_task_for_source(stone)
	if not assert_not_null(task):
		return
	assert_true(leader.set_automatic_work_return(true))
	var lease := board.begin_task_dispatch(task, leader)
	if not assert_not_null(lease):
		return
	var revision := leader.get_order_revision()
	assert_true(leader.set_automatic_work_return(false))
	var refused := commands.dispatch_community_gather(stone, leader, null, lease)
	assert_false(bool(refused.get("ok", false)))
	assert_eq(refused.get("reason"), Unit.REASON_INDIVIDUAL_WORK_HELD)
	assert_eq(leader.get_order_revision(), revision)
	board.abort_task_dispatch(lease)
	assert_false(board.has_pending_dispatch_lease(task.task_id))
	assert_false(stone.is_worker_reserved(leader))
	assert_eq(leader.get_work_continuity_resource(), &"")

	var wake_on_wait: Array[bool] = []
	dispatch.task_waiting.connect(func(waiting: WorkTask, _reason: String) -> void:
		if waiting == task and wake_on_wait.is_empty():
			wake_on_wait.append(leader.set_automatic_work_return(true))
	)
	var after_assumption: Array[int] = []
	leader.state_changed.connect(func(_new: Unit.State, _old: Unit.State) -> void:
		if leader.get_current_order() is GatherResourceOrder and after_assumption.is_empty():
			after_assumption.append(leader.get_current_order().get_instance_id())
			leader.set_automatic_work_return(false)
	)
	dispatch.request_dispatch()
	if not assert_true(await _until(func() -> bool: return task.assigned_unit == leader), "A callback can make a held candidate eligible"):
		return
	assert_eq(wake_on_wait, [true])
	assert_eq(after_assumption, [leader.get_current_order().get_instance_id()])
	assert_eq(task.assigned_order, leader.get_current_order())
	assert_eq(task.assigned_order_revision, leader.get_order_revision())
	assert_false(board.has_pending_dispatch_lease(task.task_id))
	assert_false(task.excluded_unit_ids.has(leader.get_instance_id()))
	assert_false(leader.is_automatic_work_return_enabled())
	assert_eq(leader.get_work_continuity_resource(), &"stone")
	_authorize(main, &"wood", [wood])
	var other_task := board.get_active_task_for_source(wood)
	if not assert_not_null(other_task):
		return
	assert_true(other.set_automatic_work_return(true))
	assert_true(await _until(func() -> bool: return other_task.assigned_unit == other))
	assert_eq(task.assigned_unit, leader, "Other founder is independently eligible")


func _site_with_transit(main: MainScene, leader: Unit) -> ConstructionSite:
	var cm := main.get_construction_manager()
	var inventory := main.get_settlement_inventory()
	var shelter := preload("res://data/buildings/shelter_basic.tres") as BuildingDefinition
	assert_true(inventory.deposit(&"wood", 12))
	assert_true(inventory.deposit(&"stone", 6))
	var created := cm.try_create_site_from_placement(shelter, Vector3(-6.0, 0.0, 1.5))
	if not assert_true(bool(created.get("ok", false)), str(created)):
		return null
	var site := created["site"] as ConstructionSite
	leader.global_position = main.get_camp_storage_zone().global_position
	if not assert_true(main.get_command_controller().command_units_to_site(site, [leader])):
		return null
	if not assert_true(await _until(func() -> bool: return site.has_deliverable_transit_claim_for_unit(leader), 900)):
		return null
	return site


func test_b5_c04_e04_e06_e07_t1b_and_manual_recovery_preserve_custody() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var cm := main.get_construction_manager()
	assert_true(leader.set_automatic_work_return(true))
	var site := await _site_with_transit(main, leader)
	if not assert_not_null(site):
		return
	var before := _snapshot(leader)
	var transit := site.get_in_transit_amounts()
	var inventory := main.get_settlement_inventory()
	var reservation: StringName = site.reservation_id
	var reserved_before := inventory.get_reservation_amounts(reservation)
	assert_gt(int(before["weight"]), 0)
	assert_false(reserved_before.is_empty(), "Other construction materials remain genuinely reserved")
	assert_true(leader.set_automatic_work_return(false))
	assert_eq(_snapshot(leader), before)
	assert_eq(site.get_in_transit_amounts(), transit)
	var reserved_after_toggle := inventory.get_reservation_amounts(reservation)
	assert_eq(reserved_after_toggle, reserved_before)
	assert_true(site.has_deliverable_transit_claim_for_unit(leader))
	var canceled := SiteCancellationTransaction.execute(site, &"b5_t1b_cancel")
	if not assert_true(bool(canceled.get("ok", false)), str(canceled)):
		return
	var cancel_id: StringName = canceled["receipt"].cancel_id
	var record := CancellationRecoveryTransaction._record(main.get_world_3d(), cm.get_region_id(), cancel_id)
	if not assert_not_null(record):
		return
	if not assert_true(await _until(func() -> bool: return leader.get_current_order() is RecoveryOrder, 30), "Own site T1b remains valid when disabled"):
		return
	var in_recovery := _snapshot(leader)
	assert_eq(leader.get_active_order_origin(), UnitOrder.OrderOrigin.SYSTEM_RECOVERY)
	assert_true(leader.set_automatic_work_return(true))
	assert_true(leader.set_automatic_work_return(false))
	assert_eq(_snapshot(leader), in_recovery)
	assert_true(leader.issue_personal_order(MoveOrder.new(leader.global_position)))
	assert_eq(leader.get_carry_load().provenance_snapshot(), in_recovery["provenance"])
	assert_false(leader.has_personal_wait_timer())
	assert_true(cm._recovery_dispatcher._entries[leader.get_character_id()].manual)
	assert_true(leader.set_automatic_work_return(true))
	cm._recovery_dispatcher._on_safe_event()
	await wait_process_frames(2)
	assert_null(leader.get_current_order())
	assert_true(cm._recovery_dispatcher._entries[leader.get_character_id()].manual)
	assert_true(leader.set_automatic_work_return(false))
	var custody := _snapshot(leader)
	print("B5_ECONOMY T1B ", JSON.stringify({
		"before_cancel": before, "transit": transit, "in_recovery": in_recovery,
		"after_move": custody, "site": site.site_id, "cancel": cancel_id, "manual": true,
		"stock_reservation": reservation, "stock_reserved_before": reserved_before,
		"stock_reserved_after_toggle": reserved_after_toggle,
		"stock_reserved_after_cancellation": inventory.get_reservation_amounts(reservation),
	}))
	assert_false(bool(main.request_controlled_teardown().get("ok", false)), "Outstanding custody cannot be discarded")
	var assigned := cm.assign_cancellation_recovery(cancel_id, [leader])
	assert_true(bool(assigned.get("ok", false)), "Explicit recovery is allowed while held")
	assert_false(leader.is_automatic_work_return_enabled())
	assert_true(await _until(func() -> bool: return record.state == ConstructionCancellationMath.State.SETTLED and leader.get_current_order() == null, 1500))
	assert_true(bool(main.request_controlled_teardown().get("ok", false)), "Only settled custody permits teardown")


func test_b5_e03_e05_held_founder_refuses_new_automatic_recovery() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var cm := main.get_construction_manager()
	var site := await _site_with_transit(main, leader)
	if not assert_not_null(site):
		return
	assert_true(leader.issue_personal_order(MoveOrder.new(leader.global_position)))
	var canceled := SiteCancellationTransaction.execute(site, &"b5_held_cancel")
	if not assert_true(bool(canceled.get("ok", false)), str(canceled)):
		return
	var cancel_id: StringName = canceled["receipt"].cancel_id
	var record := CancellationRecoveryTransaction._record(main.get_world_3d(), cm.get_region_id(), cancel_id)
	if not assert_not_null(record):
		return
	var before := _snapshot(leader)
	var dispatcher := cm._recovery_dispatcher
	assert_true(record.has_unsettled_custody())
	assert_false(dispatcher._assign(cancel_id, leader, leader.get_order_revision(), false))
	assert_eq(_snapshot(leader), before)
	assert_false(dispatcher._entries.has(leader.get_character_id()), "Rejected attempt leaves no residual or manual entry")
	print("B5_ECONOMY HELD ", JSON.stringify({"before": before, "after": _snapshot(leader), "cancel": cancel_id, "site": site.site_id}))
	assert_true(leader.set_automatic_work_return(true))
	assert_true(dispatcher._assign(cancel_id, leader, leader.get_order_revision(), false), "Legitimate T1a remains possible when voluntarily available")
	assert_true(await _until(func() -> bool: return record.state == ConstructionCancellationMath.State.SETTLED and leader.get_current_order() == null, 1500))

func test_b5_c04_finishing_construction_does_not_start_another_site() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var cm := main.get_construction_manager()
	assert_true(leader.set_automatic_work_return(true))
	var first := await _site_with_transit(main, leader)
	if not assert_not_null(first):
		return
	var site_id := first.site_id
	var construction := leader.get_current_order() as ConstructOrder
	var rev := leader.get_order_revision()
	var inventory := main.get_settlement_inventory()
	assert_true(inventory.deposit(&"wood", 12))
	assert_true(inventory.deposit(&"stone", 6))
	var shelter := preload("res://data/buildings/shelter_basic.tres") as BuildingDefinition
	var result := cm.try_create_site_from_placement(shelter, Vector3(-10.0, 0.0, 4.0))
	if not assert_true(bool(result.get("ok", false)), str(result)):
		return
	var next_site := result["site"] as ConstructionSite
	var is_assembling := func() -> bool:
		return (first.get_assembly_substate() == ConstructionSite.AssemblySubstate.ASSEMBLING
			and first.get_consumed_amount(&"wood") > 0)
	if not assert_true(await _until(is_assembling, 1800), "C04 requires actual assembly with work incorporated"):
		return
	var progress := first.get_work_progress_sec()
	var consumed := first.get_consumed_amounts()
	var worker_slot := first.get_assigned_builder_slot_position(leader)
	var workers := first.get_assigned_worker_entries()
	var reserved := inventory.get_all_reserved_amounts()
	var next_reserved := next_site.get_reserved_in_piles_amounts()
	assert_gt(int(consumed.get(&"wood", 0)), 0, "First site has incorporated material")
	assert_false(worker_slot.is_empty())
	assert_eq(first.get_worker_role(leader), ConstructionSite.WorkerRole.BUILDER)
	assert_gt(int(next_reserved.get(&"wood", 0)) + int(next_reserved.get(&"stone", 0)), 0,
		"Second site has independent reservations")
	assert_true(leader.set_automatic_work_return(false))
	assert_eq(leader.get_current_order(), construction)
	assert_eq(leader.get_order_revision(), rev)
	assert_eq(first.get_assigned_builder_slot_position(leader), worker_slot)
	assert_eq(first.get_assigned_worker_entries(), workers)
	assert_eq(first.get_consumed_amounts(), consumed)
	assert_eq(first.get_work_progress_sec(), progress)
	assert_eq(inventory.get_all_reserved_amounts(), reserved)
	assert_eq(next_site.get_reserved_in_piles_amounts(), next_reserved)
	assert_true(await _until(func() -> bool: return first.get_work_progress_sec() > progress))
	Engine.time_scale = 3.0
	var completed := await _until(func() -> bool: return not cm.get_completed_buildings().is_empty() and leader.get_current_order() == null, 2800)
	Engine.time_scale = 1.0
	if assert_true(completed, "Current site completes physically with return disabled"):
		assert_true(construction.is_succeeded())
		assert_eq(cm.get_completed_buildings()[0].building_id, site_id)
	assert_eq(leader.get_work_continuity_resource(), &"")
	assert_eq(next_site.get_worker_role(leader), ConstructionSite.WorkerRole.UNASSIGNED)
	assert_eq(next_site.get_reserved_in_piles_amounts(), next_reserved)
	assert_null(leader.get_current_order(), "Other construction needs a new command")

func test_b5_c06_a_busy_source_does_not_end_the_founders_continuity() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var other := _leader(main, "Units/LeaderB")
	var first := _source(main, &"wood_tree_01")
	var occupied := _source(main, &"wood_tree_02")
	var board := main.get_community_work_board()
	var nav := main.get_test_map().get_navigation()
	_short_tree(first, 1)
	occupied.max_simultaneous_workers = 1
	occupied.chop_duration_sec = 45.0
	leader.global_position = nav.snap_to_navmesh(first.global_position + Vector3(-2.1, 0.0, 0.0))
	other.global_position = nav.snap_to_navmesh(occupied.global_position + Vector3(-2.1, 0.0, 0.0))
	assert_true(_start_personal_gather(main, other, occupied))
	assert_true(await _until(func() -> bool: return occupied.is_worker_reserved(other)))
	assert_true(_start_personal_gather(main, leader, first))
	var natural := leader.get_current_order()
	_authorize(main, &"wood", [occupied])
	var task := board.get_active_task_for_source(occupied)
	if not assert_true(await _until(func() -> bool: return natural.is_succeeded(), 1500)):
		return
	await wait_process_frames(3)
	assert_true(occupied.is_worker_reserved(other))
	assert_null(task.assigned_unit)
	assert_eq(task.state, WorkTask.State.PENDING_WORKERS)
	assert_eq(main.get_community_task_dispatcher()._check_pre_nav_eligibility(leader, task), "no_worker_slot")
	assert_eq(leader.get_work_continuity_resource(), &"wood")
	var destination := nav.snap_to_navmesh(other.global_position + Vector3(1.5, 0.0, 3.5))
	assert_true(other.issue_personal_order(MoveOrder.new(destination)))
	assert_true(await _until(func() -> bool: return task.assigned_unit == leader))
	assert_eq(leader.get_work_continuity_resource(), &"wood")


func test_b5_t01_default_wait_expires_after_ten_simulated_seconds() -> void:
	var main := await _boot()
	var leader := _leader(main)
	assert_true(leader.set_automatic_work_return(true))
	Engine.time_scale = 3.0
	assert_true(leader.issue_personal_order(MoveOrder.new(leader.global_position)))
	assert_true(leader.is_personal_wait_timer_active())
	await get_tree().create_timer(9.0).timeout
	assert_true(leader.is_personal_wait_timer_active(), "Nine simulated seconds are insufficient")
	assert_false(leader.is_community_dispatch_eligible())
	await get_tree().create_timer(1.4).timeout
	assert_false(leader.is_personal_wait_timer_active())
	assert_true(leader.is_community_dispatch_eligible(), "Native expiry releases eligibility")
	Engine.time_scale = 1.0


func _r1_loaded_community_wood(
	main: MainScene, leader: Unit, return_enabled: bool = false, wood_amount: int = 9
) -> WorkTask:
	var tree := _source(main, &"wood_tree_01")
	_short_tree(tree, wood_amount)
	tree.set_gather_cycle_timings(0.45, 0.0)
	var navigation := main.get_test_map().get_navigation()
	leader.global_position = navigation.snap_to_navmesh(tree.global_position + Vector3(-2.1, 0.0, 0.0))
	assert_false(leader.is_automatic_work_return_enabled())
	assert_eq(leader.get_work_continuity_resource(), &"")
	assert_true(leader.set_automatic_work_return(true))
	_authorize(main, &"wood", [tree])
	var task := main.get_community_work_board().get_active_task_for_source(tree)
	if not assert_not_null(task):
		return null
	if not assert_true(await _until(func() -> bool: return task.assigned_unit == leader)):
		return null
	assert_not_null(task.tree_cut_authorization)
	assert_eq(task.assigned_order, leader.get_current_order())
	assert_eq(task.assigned_order_revision, leader.get_order_revision())
	assert_eq(leader.get_active_order_origin(), UnitOrder.OrderOrigin.COMMUNITY)
	if not return_enabled:
		assert_true(leader.set_automatic_work_return(false), "Turn return off while the assigned gathering order is still running")
	if not assert_true(await _until(func() -> bool: return leader.get_carry_load().get_amount(&"wood") > 0, 1100)):
		return null
	assert_eq(task.assigned_order, leader.get_current_order())
	assert_true(tree.is_worker_reserved(leader))
	assert_eq(leader.get_work_continuity_resource(), &"wood")
	assert_true(task.is_source_usable(), "Authorized source still usable")
	return task


func _r1_delivery_order(main: MainScene) -> DeliverToCampOrder:
	return DeliverToCampOrder.new(main.get_camp_storage_zone(), main.get_settlement_inventory(), true,
		main.get_construction_manager().get_region_id())


func _r1_watch_interruption(unit: Unit, interrupted: UnitOrder) -> Array[Dictionary]:
	var order_id := interrupted.get_instance_id()
	var events: Array[Dictionary] = []
	unit.order_finished.connect(func(order: UnitOrder) -> void:
		if order.get_instance_id() == order_id:
			events.append({"event": "finished", "order": order_id, "cause": order.get_interruption_cause()})
	)
	unit.order_interruption_cause_committed.connect(func(order: UnitOrder, cause: UnitOrder.InterruptionCause) -> void:
		if order.get_instance_id() == order_id:
			events.append({"event": "committed", "order": order_id, "cause": cause})
	)
	return events


func _r1_check_receipt(order: DeliverToCampOrder, before: Dictionary) -> void:
	var lots: Dictionary = before["provenance"]["ledger"]["lots"]
	assert_gt(lots.size(), 0)
	var selected: Array = order.last_receipt.get("selected_lots", [])
	assert_eq(selected.size(), lots.size())
	var credited: Dictionary = {}
	for record: Dictionary in selected:
		var lot_id: StringName = record["lot_id"]
		if not assert_true(lots.has(lot_id), "R1-T14: each credited lot originates in this founder's load"):
			continue
		var carried: Dictionary = lots[lot_id]
		assert_false(credited.has(lot_id))
		credited[lot_id] = true
		assert_eq(record["resource_id"], carried["resource_id"])
		assert_eq(record["generation"], carried["generation"])
		assert_eq(record["origin"], carried["origin"])
		assert_eq(record["site_id"], carried["site_id"])
		assert_eq(record["selected_quantity"], carried["quantity"])
		assert_eq(carried["unit_id"], before["unit"])
		assert_eq(carried["origin"], CarryProvenanceLedger.FREE_GATHERED)
	var identity: Dictionary = order.last_receipt.get("identity", {})
	assert_eq(identity.get("region_id"), before["region"])
	assert_eq(order.last_delivered, before["amounts"])
	assert_false(order.last_replayed)


func test_r1_t01_t14_community_delivery_resumes_same_task() -> void:
	await _r1_run_same_task_delivery(false)


func _r1_run_same_task_delivery(return_enabled: bool) -> void:
	var main := await _boot()
	var leader := _leader(main)
	var task := await _r1_loaded_community_wood(main, leader, return_enabled)
	if not assert_not_null(task):
		return
	assert_false(_leader(main, "Units/LeaderB").is_community_dispatch_eligible(task))
	assert_eq(leader.is_automatic_work_return_enabled(), return_enabled)
	var tree := task.source
	var gather := task.assigned_order
	var authorization := task.tree_cut_authorization
	var epoch := task.authorization_epoch
	var before := _snapshot(leader, tree)
	var inventory := main.get_settlement_inventory()
	var stock_before := inventory.get_all_physical_amounts()
	var reserved_before := inventory.get_all_reserved_amounts()
	var events := _r1_watch_interruption(leader, gather)
	var dispatcher := main.get_community_task_dispatcher()
	var scheduled_before := dispatcher.get_deferred_flush_schedule_count()
	var order := _r1_delivery_order(main)
	var start_position := leader.global_position
	if not assert_true(leader.issue_personal_order(order), "R1-T01: personal delivery is admitted"):
		return
	assert_eq(leader.get_current_order(), order)
	assert_eq(leader.get_active_order_origin(), UnitOrder.OrderOrigin.PERSONAL)
	assert_eq(leader.get_order_revision(), int(before["revision"]) + 1)
	assert_true(gather.is_finished(), "Interrupted order is terminal")
	assert_null(task.assigned_order)
	assert_false(tree.is_worker_reserved(leader))
	assert_eq(task.tree_cut_authorization, authorization)
	assert_eq(task.authorization_epoch, epoch)
	assert_eq(leader.get_work_continuity_resource(), &"wood")
	assert_false(leader.has_personal_wait_timer())
	_r1_assert_interruption(events, gather, UnitOrder.InterruptionCause.PERSONAL_DELIVERY)
	assert_eq(dispatcher.get_pending_interruption_classification_count(), 0)
	assert_true(dispatcher.get_deferred_flush_schedule_count() - scheduled_before <= 1,
		"Order finish and committed cause share the existing deferred dispatch")
	var arrival: Array[Dictionary] = []
	leader.order_finished.connect(func(finished: UnitOrder) -> void:
		if finished == order:
			arrival.append({"load": _snapshot(leader, tree), "stock": inventory.get_all_physical_amounts(),
				"eligibility": dispatcher._check_pre_nav_eligibility(leader, task)})
	)
	assert_true(await _until(func() -> bool:
		return leader.global_position.distance_to(start_position) > 0.35 or order.is_finished()
	))
	assert_false(order.is_finished(), "R1-T14: observed physical transport before credit")
	var transit := _snapshot(leader, tree)
	var destination := order.resolved_target
	assert_true(destination.is_finite(), "Active delivery holds an actual approach slot")
	assert_eq(transit["weight"], before["weight"])
	assert_eq(transit["amounts"], before["amounts"])
	assert_eq(transit["provenance"], before["provenance"])
	assert_eq(inventory.get_all_physical_amounts(), stock_before)
	if not assert_true(await _until(func() -> bool: return order.is_finished(), 1600), "R1-T01: completes physical discharge"):
		return
	assert_true(order.is_succeeded(), order.failure_reason)
	assert_eq(order.get_delivered_trips(), 1)
	assert_gt(start_position.distance_to(destination), 0.35)
	assert_lt(leader.global_position.distance_to(destination), 2.0, "Discharges near the physical destination slot")
	_r1_check_receipt(order, before)
	assert_eq(inventory.get_physical_amount(&"wood"), int(stock_before.get(&"wood", 0)) + int(before["amounts"]["wood"]))
	assert_eq(inventory.get_all_reserved_amounts(), reserved_before)
	assert_true(leader.get_carry_load().is_empty(), "Discharge empties the carry load")
	assert_true(leader.get_carry_load().validate_provenance(), "Carry ledger remains reconciled after discharge")
	assert_true(task.is_source_usable(), "Authorized source still usable")
	assert_eq(main.get_community_work_board().get_active_task_for_source(tree), task)
	assert_eq(task.tree_cut_authorization, authorization)
	assert_eq(task.authorization_epoch, epoch)
	assert_eq(leader.get_work_continuity_resource(), &"wood")
	assert_false(leader.has_personal_wait_timer(), "R1-T02: delivery never arms a D-05 wait")
	assert_eq(arrival.size(), 1)
	var eligibility: String = arrival[0]["eligibility"] if not arrival.is_empty() else "missing_delivery_event"
	assert_false(task.excluded_unit_ids.has(leader.get_instance_id()), "R1-T01: an admitted delivery must not exclude the founder")
	assert_eq(eligibility, "", "R1-T01: dispatcher sees an eligible founder at the delivery's terminal event")
	var resumed := await _until(func() -> bool: return task.assigned_unit == leader, 120)
	assert_true(resumed, "R1-T01: same authorized task is assigned again by the dispatcher")
	if resumed:
		assert_ne(task.assigned_order, gather)
		assert_eq(task.assigned_order, leader.get_current_order())
		assert_eq(task.assigned_order_revision, leader.get_order_revision())
		assert_true(tree.is_worker_reserved(leader))
	print("B5_R1_EVIDENCE ", JSON.stringify({
		"cases": "T02/T14" if return_enabled else "T01/T14", "task": task.task_id, "group": task.group_id,
		"authorization": authorization.get_instance_id(), "authorization_epoch": epoch,
		"before": before, "transit": transit, "arrival": arrival, "receipt": order.last_receipt,
		"stock_before": stock_before, "stock_after": inventory.get_all_physical_amounts(),
		"destination_distance": leader.global_position.distance_to(destination),
		"reserved_before": reserved_before, "reserved_after": inventory.get_all_reserved_amounts(),
		"events": events, "excluded": task.excluded_unit_ids.has(leader.get_instance_id()),
		"resumed": resumed, "final_assignment": _snapshot(leader, tree),
	}))

func test_r1_t02_delivery_enabled_does_not_arm_move_wait() -> void:
	await _r1_run_same_task_delivery(true)


func test_r1_t03_natural_depletion_during_delivery_continues_in_another_group() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var peer := _leader(main, "Units/LeaderB")
	var task := await _r1_loaded_community_wood(main, leader, false, 2)
	if not assert_not_null(task):
		return
	assert_eq(task.source.get_remaining_amount(), 1)
	var next_tree := _source(main, &"wood_tree_02")
	_short_tree(next_tree, 6)
	var navigation := main.get_test_map().get_navigation()
	peer.global_position = navigation.snap_to_navmesh(task.source.global_position + Vector3(-1.7, 0.0, 0.0))
	var delivery := _r1_delivery_order(main)
	var depletion: Array[bool] = []
	task.source.depleted.connect(func(_source_arg: ResourceSource) -> void:
		depletion.append(delivery.is_active())
	)
	if not assert_true(leader.issue_personal_order(delivery)):
		return
	task.source.set_gather_cycle_timings(0.1, 0.0)
	assert_true(peer.set_automatic_work_return(true))
	if not assert_true(await _until(func() -> bool: return task.assigned_unit == peer)):
		return
	assert_true(peer.set_automatic_work_return(false))
	var peer_order_id := task.assigned_order.get_instance_id()
	var peer_held: Array[bool] = []
	peer.order_finished.connect(func(finished: UnitOrder) -> void:
		if finished.get_instance_id() == peer_order_id:
			peer_held.append(peer.issue_personal_order(MoveOrder.new(peer.global_position)))
	)
	_authorize(main, &"wood", [next_tree])
	var next_task := main.get_community_work_board().get_active_task_for_source(next_tree)
	assert_ne(next_task.group_id, task.group_id)
	assert_true(await _until(func() -> bool: return task.source.is_depleted(), 1100))
	assert_eq(depletion, [true], "R1-T03: peer physically exhausts the old source during delivery")
	assert_true(await _until(func() -> bool: return delivery.is_finished(), 1600))
	assert_true(delivery.is_succeeded())
	assert_eq(leader.get_work_continuity_resource(), &"wood")
	assert_true(await _until(func() -> bool: return next_task.assigned_unit == leader), "R1-T03: real assignment in the next authorized group")
	# The peer still owns the old task while physically delivering its final load.
	assert_true(await _until(func() -> bool: return not peer_held.is_empty(), 1600))
	assert_eq(peer_held, [true], "The peer is held by a real personal move only after the final load")
	assert_false(peer.is_community_dispatch_eligible())
	assert_eq(task.state, WorkTask.State.COMPLETED)
	assert_null(main.get_community_work_board().get_active_task_for_source(task.source))
	print("B5_R1_EVENTS ", JSON.stringify({"case": "T03", "depleted_while_delivering": depletion,
		"old_task": task.task_id, "old_state": task.state, "new_task": next_task.task_id,
		"new_worker": next_task.assigned_unit.get_character_id() if next_task.assigned_unit != null else &"", "peer_held": peer_held}))


func test_r1_t04_held_founder_delivers_without_creating_context() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var task := await _r1_loaded_community_wood(main, leader)
	if not assert_not_null(task):
		return
	var cargo := _snapshot(leader, task.source)
	assert_true(leader.issue_personal_order(MoveOrder.new(leader.global_position)))
	assert_eq(leader.get_work_continuity_resource(), &"")
	assert_eq(leader.get_carry_load().provenance_snapshot(), cargo["provenance"])
	assert_false(task.excluded_unit_ids.has(leader.get_instance_id()))
	var delivery := _r1_delivery_order(main)
	assert_true(leader.issue_personal_order(delivery))
	assert_true(await _until(func() -> bool: return delivery.is_finished(), 1600))
	assert_true(delivery.is_succeeded())
	await wait_process_frames(3)
	assert_eq(leader.get_work_continuity_resource(), &"")
	assert_false(leader.is_community_dispatch_eligible())
	assert_false(leader.has_personal_wait_timer())
	assert_null(leader.get_current_order())
	assert_null(task.assigned_unit)
	assert_true(task.is_active())


func test_r1_t05_productive_redirect_keeps_exclusion_and_new_context() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var task := await _r1_loaded_community_wood(main, leader)
	if not assert_not_null(task):
		return
	var previous := task.assigned_order
	var authorization := task.tree_cut_authorization
	var stone := _source(main, &"stone_rock_01")
	assert_true(_start_personal_gather(main, leader, stone))
	assert_eq(previous.get_interruption_cause(), UnitOrder.InterruptionCause.PERSONAL_OTHER)
	assert_true(task.excluded_unit_ids.has(leader.get_instance_id()))
	assert_eq(task.tree_cut_authorization, authorization)
	assert_eq(leader.get_work_continuity_resource(), &"stone")
	assert_eq(leader.get_active_order_origin(), UnitOrder.OrderOrigin.PERSONAL)
	assert_true(stone.is_worker_reserved(leader))
	assert_false(task.source.is_worker_reserved(leader))


func test_r1_t06_t08_administrative_exclusions_require_explicit_reauthorization() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var peer := _leader(main, "Units/LeaderB")
	var task := await _r1_loaded_community_wood(main, leader)
	if not assert_not_null(task):
		return
	var previous := task.assigned_order
	assert_true(peer.set_automatic_work_return(true))
	leader.cancel_current_order()
	assert_eq(previous.get_interruption_cause(), UnitOrder.InterruptionCause.ADMIN_CANCEL)
	assert_true(task.excluded_unit_ids.has(leader.get_instance_id()))
	if not assert_true(await _until(func() -> bool: return task.assigned_unit == peer)):
		return
	peer.cancel_current_order()
	if not assert_true(await _until(func() -> bool: return task.is_blocked_reauthorization()), "R1-T08: obtains a genuine block through both administrative cancellations"):
		return
	var blocked_epoch := task.authorization_epoch
	var exclusions := task.excluded_unit_ids.duplicate()
	assert_eq(exclusions, {leader.get_instance_id(): true, peer.get_instance_id(): true})
	assert_true(peer.set_automatic_work_return(false))
	var delivery := _r1_delivery_order(main)
	assert_true(leader.issue_personal_order(delivery))
	assert_true(await _until(func() -> bool: return delivery.is_finished(), 1600))
	assert_true(delivery.is_succeeded())
	await wait_process_frames(3)
	assert_true(task.is_blocked_reauthorization())
	assert_eq(task.authorization_epoch, blocked_epoch)
	assert_eq(task.excluded_unit_ids, exclusions)
	assert_null(task.assigned_unit)
	assert_eq(leader.get_work_continuity_resource(), &"wood")
	_authorize(main, &"wood", [task.source])
	assert_gt(task.authorization_epoch, blocked_epoch)
	assert_true(task.excluded_unit_ids.is_empty())
	assert_true(await _until(func() -> bool: return task.assigned_unit == leader), "R1-T08: the explicit authorization restores eligibility")


func test_r1_t07_cancel_last_task_during_delivery_does_not_revive_it() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var task := await _r1_loaded_community_wood(main, leader)
	if not assert_not_null(task):
		return
	var delivery := _r1_delivery_order(main)
	assert_true(leader.issue_personal_order(delivery))
	var admitted := _snapshot(leader, task.source)
	assert_eq(_cancel(main, &"wood", [task.source]), 1)
	assert_eq(task.state, WorkTask.State.CANCELLED)
	assert_null(task.tree_cut_authorization)
	assert_eq(leader.get_work_continuity_resource(), &"")
	assert_eq(leader.get_current_order(), delivery)
	assert_eq(leader.get_order_revision(), admitted["revision"])
	assert_eq(leader.get_carry_load().provenance_snapshot(), admitted["provenance"])
	assert_true(await _until(func() -> bool: return delivery.is_finished(), 1600))
	assert_true(delivery.is_succeeded())
	assert_null(main.get_community_work_board().get_active_task_for_source(task.source))
	_authorize(main, &"wood", [task.source])
	await wait_process_frames(4)
	var new_task := main.get_community_work_board().get_active_task_for_source(task.source)
	assert_ne(new_task, task)
	assert_null(new_task.assigned_unit)
	assert_null(task.assigned_unit)
	assert_eq(task.state, WorkTask.State.CANCELLED)


func test_r1_t09_delivery_refused_during_extraction_preserves_assignment() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var task := await _r1_loaded_community_wood(main, leader)
	if not assert_not_null(task):
		return
	var order := task.assigned_order
	var authorization := task.tree_cut_authorization
	var epoch := task.authorization_epoch
	var events := _r1_watch_interruption(leader, order)
	var outcomes: Array[Dictionary] = []
	task.source.amount_changed.connect(func(_source_arg: ResourceSource, _amount: int, delta: int) -> void:
		if delta >= 0 or not outcomes.is_empty():
			return
		var before := _snapshot(leader, task.source)
		var delivery := _r1_delivery_order(main)
		var admitted := leader.issue_personal_order(delivery)
		outcomes.append({"before": before, "after": _snapshot(leader, task.source), "admitted": admitted,
			"reason": leader.get_last_order_rejection_reason(), "delivery_status": delivery.status})
	)
	if not assert_true(await _until(func() -> bool: return not outcomes.is_empty())):
		return
	var outcome := outcomes[0]
	assert_false(outcome["admitted"])
	assert_eq(outcome["reason"], CommandController.REASON_UNIT_TRANSACTION_LOCKED)
	assert_eq(outcome["delivery_status"], UnitOrder.Status.PENDING)
	assert_eq(outcome["before"], outcome["after"])
	assert_gt(outcome["before"]["weight"], 0)
	assert_true(outcome["before"]["slot"])
	assert_eq(outcome["before"]["category"], &"wood")
	assert_eq(task.assigned_order, order)
	assert_eq(task.assigned_order_revision, leader.get_order_revision())
	assert_eq(task.tree_cut_authorization, authorization)
	assert_eq(task.authorization_epoch, epoch)
	assert_true(events.is_empty())
	assert_eq(order.get_interruption_cause(), UnitOrder.InterruptionCause.NONE)


func test_r1_t10_late_delivery_refusal_commits_only_administrative_cause() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var task := await _r1_loaded_community_wood(main, leader)
	if not assert_not_null(task):
		return
	var order := task.assigned_order
	var before := _snapshot(leader, task.source)
	var events := _r1_watch_interruption(leader, order)
	var load := leader.get_carry_load()
	leader.order_finished.connect(func(finished: UnitOrder) -> void:
		if finished == order:
			load._coordinator_transaction_locked = true
	)
	var delivery := _r1_delivery_order(main)
	var admitted := leader.issue_personal_order(delivery)
	load._coordinator_transaction_locked = false
	assert_false(admitted)
	assert_eq(leader.get_last_order_rejection_reason(), CommandController.REASON_UNIT_TRANSACTION_LOCKED)
	_r1_assert_interruption(events, order, UnitOrder.InterruptionCause.ADMIN_CANCEL)
	assert_null(leader.get_current_order())
	assert_false(leader.has_pending_control_transition())
	assert_eq(leader.get_order_revision(), int(before["revision"]) + 1)
	assert_eq(load.provenance_snapshot(), before["provenance"])
	assert_eq(leader.get_work_continuity_resource(), &"wood")
	assert_false(task.source.is_worker_reserved(leader))
	assert_true(task.excluded_unit_ids.has(leader.get_instance_id()))
	assert_eq(main.get_community_task_dispatcher().get_pending_interruption_classification_count(), 0)
	print("B5_R1_EVENTS ", JSON.stringify({"case": "T10", "events": events}))


func _r1_assert_interruption(events: Array[Dictionary], old_order: UnitOrder, cause: UnitOrder.InterruptionCause) -> void:
	var order_id := old_order.get_instance_id()
	assert_eq(events, [
		{"event": "finished", "order": order_id, "cause": UnitOrder.InterruptionCause.NONE},
		{"event": "committed", "order": order_id, "cause": cause},
	])
	assert_eq(old_order.get_interruption_cause(), cause)
	assert_eq(old_order.status, UnitOrder.Status.CANCELLED)


func test_r1_t11_t12_reentrant_productive_successor_controls_committed_cause() -> void:
	await _r1_run_reentrant_delivery(false)


func test_r1_t11_t12_reentrant_delivery_successor_controls_committed_cause() -> void:
	await _r1_run_reentrant_delivery(true)


func _r1_run_reentrant_delivery(delivery_wins: bool) -> void:
	var main := await _boot()
	var leader := _leader(main)
	var task := await _r1_loaded_community_wood(main, leader)
	if not assert_not_null(task):
		return
	var old := task.assigned_order
	var events := _r1_watch_interruption(leader, old)
	var revision := leader.get_order_revision()
	var delivery := _r1_delivery_order(main)
	var stone := _source(main, &"stone_rock_01")
	var redirect := GatherResourceOrder.new(stone, main.get_camp_storage_zone(), main.get_settlement_inventory(),
		-1.0, -1.0, true, task.region_id)
	var successor: UnitOrder = delivery if delivery_wins else redirect
	var attempted: UnitOrder = redirect if delivery_wins else delivery
	var admissions: Array[bool] = []
	leader.order_finished.connect(func(finished: UnitOrder) -> void:
		if finished == old:
			admissions.append(leader.issue_personal_order(successor))
	)
	assert_false(leader.issue_personal_order(attempted))
	assert_eq(admissions, [true])
	assert_eq(leader.get_current_order(), successor)
	assert_eq(leader.get_order_revision(), revision + 2)
	assert_eq(leader.get_work_continuity_resource(), &"wood" if delivery_wins else &"stone")
	assert_eq(task.excluded_unit_ids.has(leader.get_instance_id()), not delivery_wins)
	var cause := UnitOrder.InterruptionCause.PERSONAL_DELIVERY if delivery_wins else UnitOrder.InterruptionCause.PERSONAL_OTHER
	_r1_assert_interruption(events, old, cause)
	old.set_interruption_cause(UnitOrder.InterruptionCause.ADMIN_CANCEL)
	leader._emit_order_finished_once(old)
	leader._emit_interruption_cause_committed_once(old)
	_r1_assert_interruption(events, old, cause)
	assert_false(attempted.was_finished_notified())
	assert_false(leader.has_pending_control_transition())
	assert_eq(main.get_community_task_dispatcher().get_pending_interruption_classification_count(), 0)
	print("B5_R1_EVENTS ", JSON.stringify({"case": "T11/T12", "delivery_wins": delivery_wins, "events": events,
		"successor": successor.get_instance_id(), "revision_before": revision, "revision_after": leader.get_order_revision()}))
	if delivery_wins:
		assert_true(await _until(func() -> bool: return delivery.is_finished(), 1600))
		assert_true(delivery.is_succeeded())
		assert_true(await _until(func() -> bool: return task.assigned_unit == leader))


func test_r1_t13_competing_worker_keeps_fifo_distance_and_slot() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var peer := _leader(main, "Units/LeaderB")
	var older := await _r1_loaded_community_wood(main, leader)
	if not assert_not_null(older):
		return
	var newer_source := _source(main, &"wood_tree_02")
	_short_tree(newer_source, 7)
	_authorize(main, &"wood", [newer_source])
	var board := main.get_community_work_board()
	var newer := board.get_active_task_for_source(newer_source)
	assert_gt(newer.created_seq, older.created_seq)
	assert_ne(newer.group_id, older.group_id)
	var nav := main.get_test_map().get_navigation()
	peer.global_position = nav.snap_to_navmesh(older.source.global_position + Vector3(-1.7, 0.0, 0.0))
	var delivery := _r1_delivery_order(main)
	var eligible: Array[Dictionary] = []
	var assignment_sequence: Array[int] = []
	board.task_updated.connect(func(task: WorkTask) -> void:
		if task.state == WorkTask.State.IN_PROGRESS and (task == older or task == newer):
			assignment_sequence.append(task.task_id)
	)
	leader.order_finished.connect(func(finished: UnitOrder) -> void:
		if finished == delivery:
			var dispatcher := main.get_community_task_dispatcher()
			eligible.append({
				"leader": dispatcher._check_pre_nav_eligibility(leader, older),
				"peer_enabled": peer.set_automatic_work_return(true),
				"peer": dispatcher._check_pre_nav_eligibility(peer, older),
				"peer_nearer": peer.global_position.distance_squared_to(older.source.global_position)
					< leader.global_position.distance_squared_to(older.source.global_position),
			})
	)
	if not assert_true(leader.issue_personal_order(delivery)):
		return
	assert_true(await _until(func() -> bool: return delivery.is_finished(), 1600))
	assert_true(delivery.is_succeeded())
	assert_eq(eligible, [{"leader": "", "peer_enabled": true, "peer": "", "peer_nearer": true}])
	assert_true(await _until(func() -> bool: return older.assigned_unit == peer and newer.assigned_unit == leader))
	assert_eq(assignment_sequence, [older.task_id, newer.task_id])
	assert_true(older.source.is_worker_reserved(peer))
	assert_false(older.source.is_worker_reserved(leader))
	assert_true(newer.source.is_worker_reserved(leader))


func _adv_snapshot(main: MainScene, unit: Unit, site: ConstructionSite = null,
	record: ReservedWithdrawalCoordinator.CancellationCustodyRecord = null, source: ResourceSource = null) -> Dictionary:
	var snapshot := _snapshot(unit, source)
	var inventory := main.get_settlement_inventory()
	snapshot["mode"] = unit.get_control_mode()
	snapshot["return"] = unit.is_automatic_work_return_enabled()
	snapshot["world"] = unit.get_world_3d().get_instance_id()
	snapshot["stock"] = inventory.get_all_physical_amounts()
	snapshot["reserved_stock"] = inventory.get_all_reserved_amounts()
	if site != null:
		snapshot["site"] = site.site_id
		snapshot["site_generation"] = site.get_generation()
		snapshot["site_reserved"] = inventory.get_reservation_amounts(site.reservation_id)
	if record != null:
		snapshot["custody"] = record.to_snapshot_dict()
		var dispatcher := main.get_construction_manager()._recovery_dispatcher
		var entry: Dictionary = dispatcher._entries.get(unit.get_character_id(), {})
		snapshot["entry"] = {
			"manual": entry.get("manual", false), "revision": entry.get("revision", -1),
			"technical_retry": entry.get("technical_retry", false), "cancel_id": entry.get("cancel_id", &""),
		}
	return snapshot


func test_adv17_final_cancellation_cannot_erase_new_personal_wood_context() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var previous_task := await _r1_loaded_community_wood(main, leader)
	if not assert_not_null(previous_task):
		return
	var tree := _source(main, &"wood_tree_02")
	var board := main.get_community_work_board()
	var old_order := previous_task.assigned_order
	var before := _adv_snapshot(main, leader, null, null, previous_task.source)
	var callbacks: Array[Dictionary] = []
	board.task_closed.connect(func(task: WorkTask) -> void:
		if task != previous_task:
			return
		var accepted := _start_personal_gather(main, leader, tree)
		callbacks.append({"accepted": accepted, "state": task.state,
			"snapshot": _adv_snapshot(main, leader, null, null, tree)})
	)
	assert_eq(_cancel(main, &"wood", [previous_task.source]), 1)
	if not assert_eq(callbacks.size(), 1):
		return
	var after := _adv_snapshot(main, leader, null, null, tree)
	print("B52_ADV ", JSON.stringify({"case": "ADV-17", "before": before, "callback": callbacks[0], "after": after}))
	assert_true(callbacks[0]["accepted"])
	assert_eq(callbacks[0]["state"], WorkTask.State.CANCELLED)
	assert_eq(callbacks[0]["snapshot"]["category"], &"wood")
	assert_eq(after["order"], callbacks[0]["snapshot"]["order"])
	assert_eq(after["revision"], int(before["revision"]) + 1)
	assert_eq(after["origin"], UnitOrder.OrderOrigin.PERSONAL)
	assert_eq(after["provenance"], before["provenance"])
	assert_gt(after["weight"], 0)
	assert_true(after["slot"])
	assert_false(previous_task.source.is_worker_reserved(leader))
	assert_eq(old_order.get_interruption_cause(), UnitOrder.InterruptionCause.PERSONAL_OTHER)
	assert_false(previous_task.excluded_unit_ids.has(leader.get_instance_id()), "Closed authority cannot be mutated by the late cause")
	assert_eq(after["category"], &"wood", "ADV-17: older cancellation must preserve a new personal activity in the same category")
	assert_null(board.get_active_task_for_source(previous_task.source))
	assert_false(board.has_pending_dispatch_lease(previous_task.task_id))
	assert_eq(main.get_community_task_dispatcher().get_pending_interruption_classification_count(), 0)


func _adv_recovery_record(main: MainScene, site: ConstructionSite, op: StringName) -> ReservedWithdrawalCoordinator.CancellationCustodyRecord:
	var result := SiteCancellationTransaction.execute(site, op)
	if not assert_true(bool(result.get("ok", false)), str(result)):
		return null
	var receipt: Dictionary = result["receipt"]
	return CancellationRecoveryTransaction._record(main.get_world_3d(), receipt["region_id"], receipt["cancel_id"])


func _adv_run_retry(with_successor: bool) -> void:
	var main := await _boot()
	var leader := _leader(main)
	var site := await _site_with_transit(main, leader)
	if not assert_not_null(site):
		return
	assert_true(leader.issue_personal_order(MoveOrder.new(leader.global_position)))
	var record := _adv_recovery_record(main, site, &"adv_retry")
	if not assert_not_null(record):
		return
	await wait_process_frames(2)
	var manager := main.get_construction_manager()
	var dispatcher := manager._recovery_dispatcher
	var attempts: Array[Dictionary] = []
	var order_ref: Array[RecoveryOrder] = []
	leader.order_finished.connect(func(finished: UnitOrder) -> void:
		if order_ref.is_empty() or finished != order_ref[0]:
			return
		if with_successor:
			var move := MoveOrder.new(leader.global_position)
			var accepted := leader.issue_personal_order(move)
			assert_true(leader.set_automatic_work_return(true))
			attempts.append({"accepted": accepted, "move": move.get_instance_id(),
				"succeeded": move.is_succeeded(), "revision": leader.get_order_revision()})
	)
	assert_true(bool(manager.assign_cancellation_recovery(record.cancel_id, [leader]).get("ok", false)))
	var first := leader.get_current_order() as RecoveryOrder
	if not assert_not_null(first):
		return
	order_ref.append(first)
	var admitted := _adv_snapshot(main, leader, site, record)
	assert_gt(admitted["weight"], 0)
	assert_eq(admitted["entry"]["revision"], admitted["revision"])
	# Inject missing navigation on this order only. The real recovery steps exhaust its retry budget.
	first._nav = null
	if not assert_true(await _until(func() -> bool: return first.is_finished(), 1000)):
		return
	assert_eq(first.status, UnitOrder.Status.FAILED)
	assert_eq(first.failure_reason, UnitOrder.REASON_NAVIGATION_NOT_READY)
	assert_true(record.has_unsettled_custody())
	assert_null(leader.get_current_order())
	var failed := _adv_snapshot(main, leader, site, record)
	assert_eq(failed["provenance"], admitted["provenance"])
	assert_eq(attempts.size(), int(with_successor))
	assert_false(failed["entry"]["manual"])
	assert_eq(failed["entry"]["revision"], admitted["revision"])
	assert_eq(failed["entry"]["technical_retry"], not with_successor)
	assert_true(main.get_settlement_inventory().deposit(&"wood", 1), "Real inventory signal wakes pending recovery")
	await wait_process_frames(3)
	var after := _adv_snapshot(main, leader, site, record)
	print("B52_ADV ", JSON.stringify({"case": "ADV-12", "with_successor": with_successor,
		"admitted": admitted, "failed": failed, "attempts": attempts, "after": after}))
	if with_successor:
		assert_true(attempts[0]["accepted"])
		assert_true(attempts[0]["succeeded"])
		assert_gt(attempts[0]["revision"], int(admitted["revision"]))
		assert_null(leader.get_current_order(), "ADV-12: terminal recovery must never borrow the successor's revision")
		assert_eq(after["revision"], attempts[0]["revision"], "ADV-12: safe stock events preserve the newer personal transition")
		assert_eq(after["provenance"], failed["provenance"])
		assert_eq(after["custody"], failed["custody"])
	else:
		var resumed := leader.get_current_order() as RecoveryOrder
		if not assert_not_null(resumed, "ADV-12: same registered technical failure can resume even while OFF"):
			return
		assert_ne(resumed, first)
		assert_eq(resumed.cancel_id, first.cancel_id)
		assert_eq(after["revision"], int(admitted["revision"]) + 1)
		assert_false(after["return"])
		assert_eq(after["provenance"], admitted["provenance"])
		assert_true(await _until(func() -> bool: return not record.has_unsettled_custody(), 1600))


func test_adv12_technical_retry_uses_original_revision_and_record() -> void:
	await _adv_run_retry(false)


func test_adv12_old_recovery_callback_cannot_capture_new_personal_revision() -> void:
	await _adv_run_retry(true)


func test_adv09_t1b_proof_survives_construction_finishing_before_flush() -> void:
	await _adv_t1b_handoff(false)


func test_adv09_adv15_t1b_active_handoff_after_protected_callback() -> void:
	await _adv_t1b_handoff(true)


func _adv_t1b_handoff(flush_first: bool) -> void:
	var main := await _boot()
	var leader := _leader(main)
	var site := await _site_with_transit(main, leader)
	if not assert_not_null(site):
		return
	var construction := leader.get_current_order() as ConstructOrder
	var before := _adv_snapshot(main, leader, site)
	var callback: Array[Dictionary] = []
	site.state_changed.connect(func(changed: ConstructionSite) -> void:
		if changed.get_site_state() != ConstructionSite.SiteState.CANCELLED or not callback.is_empty():
			return
		var snapshot := _adv_snapshot(main, leader, site)
		var toggle_on := leader.set_automatic_work_return(true)
		var admitted := leader.issue_personal_order(MoveOrder.new(leader.global_position))
		var reason := leader.get_last_order_rejection_reason()
		var toggle_off := leader.set_automatic_work_return(false)
		callback.append({"before": snapshot, "rejected": not admitted, "reason": reason,
			"toggle_on": toggle_on, "toggle_off": toggle_off, "after": _adv_snapshot(main, leader, site)})
	)
	var record := _adv_recovery_record(main, site, &"adv_handoff")
	if not assert_not_null(record):
		return
	var dispatcher := main.get_construction_manager()._recovery_dispatcher
	assert_eq(leader.get_current_order(), construction)
	assert_eq(dispatcher._pending.size(), 1)
	assert_eq(dispatcher._pending[0]["construction"], construction)
	assert_eq(dispatcher._pending[0]["revision"], before["revision"])
	if not flush_first:
		# Execute the real Unit/ConstructOrder tick before the deferred call.
		leader._physics_process(1.0 / 60.0)
		assert_true(construction.is_finished(), "The cancelled construction reaches its terminal physics path")
		assert_eq(construction.failure_reason, ConstructOrder.REASON_INVALID_SITE)
		assert_null(leader.get_current_order())
		assert_eq(leader.get_order_revision(), before["revision"])
	else:
		assert_true(construction.is_active())
	var captured := _adv_snapshot(main, leader, site, record)
	dispatcher._flush()
	var recovery := leader.get_current_order() as RecoveryOrder
	var recovered := _adv_snapshot(main, leader, site, record)
	if not assert_not_null(recovery, "Exact T1b handoff succeeds even while OFF"):
		return
	assert_eq(recovery.cancel_id, record.cancel_id)
	assert_eq(recovery.get_order_origin(), UnitOrder.OrderOrigin.SYSTEM_RECOVERY)
	assert_eq(recovered["revision"], int(before["revision"]) + 1)
	assert_eq(recovered["provenance"], captured["provenance"])
	assert_false(recovered["return"])
	assert_eq(captured["amounts"], before["amounts"])
	assert_gt(captured["weight"], 0)
	assert_eq(callback.size(), 1)
	if not callback.is_empty():
		assert_true(callback[0]["toggle_on"])
		assert_true(callback[0]["toggle_off"])
		assert_true(callback[0]["rejected"])
		assert_eq(callback[0]["reason"], CommandController.REASON_UNIT_TRANSACTION_LOCKED)
		assert_eq(callback[0]["before"], callback[0]["after"])
	assert_true(await _until(func() -> bool: return not record.has_unsettled_custody(), 1600))
	print("B52_ADV ", JSON.stringify({"case": "ADV-09/15", "flush_first": flush_first, "before": before,
		"callback": callback, "captured": captured, "recovery": recovered, "settled": _adv_snapshot(main, leader, site, record)}))


func test_adv10_new_personal_order_invalidates_t1b_before_flush() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var site := await _site_with_transit(main, leader)
	if not assert_not_null(site):
		return
	var record := _adv_recovery_record(main, site, &"adv_stale_handoff")
	if not assert_not_null(record):
		return
	var dispatcher := main.get_construction_manager()._recovery_dispatcher
	var captured := _adv_snapshot(main, leader, site, record)
	var move := MoveOrder.new(leader.global_position)
	assert_true(leader.issue_personal_order(move))
	assert_true(move.is_succeeded())
	assert_true(leader.set_automatic_work_return(true))
	var successor := _adv_snapshot(main, leader, site, record)
	assert_gt(successor["revision"], captured["revision"])
	dispatcher._flush()
	var after := _adv_snapshot(main, leader, site, record)
	assert_eq(after, successor)
	assert_null(leader.get_current_order())
	assert_true(record.has_unsettled_custody())
	assert_false(dispatcher._entries.has(leader.get_character_id()))
	assert_true(dispatcher._pending.is_empty())
	print("B52_ADV ", JSON.stringify({"case": "ADV-10", "captured": captured, "successor": successor, "after": after}))


func test_adv11_adv19_nominally_equal_foreign_site_cannot_handoff_local_custody() -> void:
	var foreign := await _boot()
	var foreign_leader := _leader(foreign)
	var foreign_site := await _site_with_transit(foreign, foreign_leader)
	if not assert_not_null(foreign_site):
		return
	assert_true(foreign_leader.issue_personal_order(MoveOrder.new(foreign_leader.global_position)))
	var foreign_record := _adv_recovery_record(foreign, foreign_site, &"adv_foreign")
	if not assert_not_null(foreign_record):
		return
	var main := await _boot()
	var leader := _leader(main)
	var local_site := await _site_with_transit(main, leader)
	if not assert_not_null(local_site):
		return
	var construction := leader.get_current_order() as ConstructOrder
	var record := _adv_recovery_record(main, local_site, &"adv_local")
	if not assert_not_null(record):
		return
	assert_eq(record.site_id, foreign_record.site_id)
	assert_eq(record.generation, foreign_record.generation)
	assert_eq(record.region_id, foreign_record.region_id)
	assert_eq(record.cancel_id, foreign_record.cancel_id)
	assert_ne(main.get_world_3d(), foreign.get_world_3d())
	var dispatcher := main.get_construction_manager()._recovery_dispatcher
	var before := _adv_snapshot(main, leader, local_site, record)
	var foreign_before := _adv_snapshot(foreign, foreign_leader, foreign_site, foreign_record)
	assert_false(bool(dispatcher.assign(record.cancel_id, [foreign_leader]).get("ok", false)))
	assert_eq(_adv_snapshot(foreign, foreign_leader, foreign_site, foreign_record), foreign_before)
	# Inject an obsolete visual reference into the admitted construction only. Both records and economies stay real.
	construction.site = foreign_site
	dispatcher._flush()
	construction.site = local_site
	var after := _adv_snapshot(main, leader, local_site, record)
	print("B52_ADV ", JSON.stringify({"case": "ADV-11/19", "before": before, "foreign": foreign_before, "after": after}))
	assert_eq(leader.get_current_order(), construction, "ADV-11: equal site ID cannot stand in for the exact cancelled visual site")
	assert_eq(after, before, "ADV-11: refusal preserves order, revision and custody")
	assert_true(record.has_unsettled_custody())
	assert_true(dispatcher._pending.is_empty())
	if leader.get_current_order() != construction:
		return
	var generation := local_site.get_generation()
	leader.order_finished.connect(func(finished: UnitOrder) -> void:
		if finished == construction:
			local_site._generation += 1
	)
	var late := dispatcher.assign(record.cancel_id, [leader])
	local_site._generation = generation
	assert_false(late["ok"], "ADV-11: a generation mismatch at the late checkpoint prevents handoff")
	assert_true(construction.is_finished())
	assert_eq(construction.get_interruption_cause(), UnitOrder.InterruptionCause.ADMIN_CANCEL)
	assert_null(leader.get_current_order())
	assert_eq(leader.get_carry_load().provenance_snapshot(), before["provenance"])
	assert_eq(record.to_snapshot_dict(), before["custody"])


func test_adv07_adv08_capacity_callback_keeps_newer_aptitude_and_individual_load() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var task := await _r1_loaded_community_wood(main, leader, true)
	if not assert_not_null(task):
		return
	var order := task.assigned_order
	var before := _adv_snapshot(main, leader, null, null, task.source)
	var first := leader.definition.duplicate() as CharacterDefinition
	first.base_carry_capacity += 6
	var newest := leader.definition.duplicate() as CharacterDefinition
	newest.age_stage = CharacterDefinition.AgeStage.CHILD
	newest.founding_house_origin = CharacterDefinition.FoundingHouseOrigin.DIRECT_DESCENDANT
	newest.base_carry_capacity += 1
	var load := leader.get_carry_load()
	var capacity_events: Array[int] = []
	var on_capacity := func() -> void:
		capacity_events.append(load.get_base_capacity())
		if capacity_events.size() == 1:
			leader.apply_definition(newest)
	load.capacity_changed.connect(on_capacity)
	var policy_events: Array[Dictionary] = []
	leader.work_policy_changed.connect(func() -> void:
		policy_events.append({"category": leader.get_work_continuity_resource(), "age": leader.definition.age_stage})
	)
	leader.apply_definition(first)
	load.capacity_changed.disconnect(on_capacity)
	assert_eq(leader.get_definition(), newest)
	assert_eq(capacity_events, [first.base_carry_capacity, newest.base_carry_capacity])
	assert_eq(load.get_base_capacity(), newest.base_carry_capacity)
	assert_eq(leader.get_character_id(), before["unit"])
	assert_eq(load.provenance_snapshot(), before["provenance"])
	assert_eq(load.get_current_weight(), before["weight"])
	assert_false(task.source.is_worker_reserved(leader))
	assert_eq(order.get_interruption_cause(), UnitOrder.InterruptionCause.ADMIN_CANCEL)
	assert_false(task.excluded_unit_ids.has(leader.get_instance_id()))
	assert_true(leader.is_automatic_work_return_enabled())
	assert_eq(leader.get_work_continuity_resource(), &"")
	assert_false(UnitControlPermissions.can_participate_in_community_work(leader, task.kind))
	var foreign_identity := newest.duplicate() as CharacterDefinition
	foreign_identity.character_id = &"adv_unrelated_owner"
	leader.apply_definition(foreign_identity)
	assert_eq(leader.get_definition(), newest)
	await wait_process_frames(2)
	assert_eq(policy_events, [{"category": &"", "age": newest.age_stage}])
	assert_null(leader.get_current_order())
	assert_true(load.validate_provenance())
	print("B52_ADV ", JSON.stringify({"case": "ADV-07/08", "before": before,
		"after": _adv_snapshot(main, leader, null, null, task.source), "capacity_events": capacity_events, "policy_events": policy_events}))


func test_adv03_assignment_callbacks_toggle_and_preserve_personal_successor() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var board := main.get_community_work_board()
	var dispatcher := main.get_community_task_dispatcher()
	var stone := _source(main, &"stone_rock_01")
	var nav := main.get_test_map().get_navigation()
	leader.global_position = nav.snap_to_navmesh(stone.global_position + Vector3(-1.9, 0.0, 0.0))
	assert_true(leader.set_automatic_work_return(true))
	var successor := MoveOrder.new(nav.snap_to_navmesh(Vector3(-4.0, 0.0, -4.0)))
	var events: Array[Dictionary] = []
	board.task_updated.connect(func(task: WorkTask) -> void:
		if task.source == stone and task.state == WorkTask.State.IN_PROGRESS:
			var changed := leader.set_automatic_work_return(false)
			events.append({"event": "updated", "toggle": changed, "revision": task.assigned_order_revision,
				"slot": stone.is_worker_reserved(leader), "lease": board.has_pending_dispatch_lease(task.task_id)})
	)
	dispatcher.task_assigned.connect(func(task: WorkTask, unit: Unit, assigned: UnitOrder) -> void:
		if task.source == stone and unit == leader:
			var admitted := leader.issue_personal_order(successor)
			events.append({"event": "assigned", "revision": leader.get_order_revision(),
				"cause": assigned.get_interruption_cause(), "admitted": admitted})
	)
	var feedback: Array[String] = []
	dispatcher.task_feedback.connect(func(message: String) -> void: feedback.append(message))
	_authorize(main, &"stone", [stone])
	var task := board.get_active_task_for_source(stone)
	if not assert_true(await _until(func() -> bool: return events.size() == 2)):
		return
	assert_eq(events[0]["event"], "updated")
	assert_true(events[0]["toggle"])
	assert_true(events[0]["slot"])
	assert_false(events[0]["lease"])
	assert_eq(events[1]["event"], "assigned")
	assert_eq(events[1]["cause"], UnitOrder.InterruptionCause.PERSONAL_MOVE)
	assert_true(events[1]["admitted"])
	assert_eq(events[1]["revision"], int(events[0]["revision"]) + 1)
	assert_eq(leader.get_current_order(), successor)
	assert_false(leader.is_automatic_work_return_enabled())
	assert_eq(leader.get_work_continuity_resource(), &"")
	assert_null(task.assigned_unit)
	assert_false(stone.is_worker_reserved(leader))
	assert_false(task.excluded_unit_ids.has(leader.get_instance_id()))
	assert_false(board.has_pending_dispatch_lease(task.task_id))
	assert_eq(dispatcher.get_pending_interruption_classification_count(), 0)
	for message: String in feedback:
		assert_false(message.contains("indo colher"))
	print("B52_ADV ", JSON.stringify({"case": "ADV-03", "events": events}))


func test_adv05_adv06_delivery_reentrant_with_toggle_keeps_committed_successor() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var task := await _r1_loaded_community_wood(main, leader)
	if not assert_not_null(task):
		return
	var old := task.assigned_order
	var before := _adv_snapshot(main, leader, null, null, task.source)
	var events := _r1_watch_interruption(leader, old)
	var delivery := _r1_delivery_order(main)
	var toggles: Array[bool] = []
	leader.order_finished.connect(func(finished: UnitOrder) -> void:
		if finished == old:
			toggles.append(leader.set_automatic_work_return(true))
			toggles.append(leader.issue_personal_order(delivery))
	)
	leader.order_interruption_cause_committed.connect(func(finished: UnitOrder, _cause: UnitOrder.InterruptionCause) -> void:
		if finished == old:
			toggles.append(leader.set_automatic_work_return(false))
	)
	var attempted := MoveOrder.new(leader.global_position)
	assert_false(leader.issue_personal_order(attempted))
	assert_eq(toggles, [true, true, true])
	_r1_assert_interruption(events, old, UnitOrder.InterruptionCause.PERSONAL_DELIVERY)
	assert_eq(leader.get_current_order(), delivery)
	assert_eq(leader.get_order_revision(), int(before["revision"]) + 2)
	assert_false(leader.is_automatic_work_return_enabled())
	assert_false(task.excluded_unit_ids.has(leader.get_instance_id()))
	assert_false(attempted.was_finished_notified())
	assert_false(task.source.is_worker_reserved(leader))
	assert_eq(leader.get_carry_load().provenance_snapshot(), before["provenance"])
	assert_true(await _until(func() -> bool: return delivery.is_finished(), 1600))
	assert_true(delivery.is_succeeded())
	_r1_check_receipt(delivery, before)
	assert_true(await _until(func() -> bool: return task.assigned_unit == leader))
	assert_eq(main.get_community_task_dispatcher().get_pending_interruption_classification_count(), 0)
	print("B52_ADV ", JSON.stringify({"case": "ADV-05/06", "events": events, "before": before, "receipt": delivery.last_receipt}))


func test_adv04_adv20_arrival_uses_effective_preference_and_revokes_wait_synchronously() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var nav := main.get_test_map().get_navigation()
	assert_true(leader.set_automatic_work_return(true))
	var target := nav.snap_to_navmesh(leader.global_position + Vector3(-4.0, 0.0, 3.0))
	var move := MoveOrder.new(target)
	assert_true(leader.issue_personal_order(move))
	assert_false(move.is_finished())
	await wait_physics_frames(2)
	assert_true(leader.set_automatic_work_return(false))
	assert_true(await _until(func() -> bool: return move.is_succeeded()))
	assert_false(leader.has_personal_wait_timer(), "ON → OFF during physical travel never allocates a timer")
	assert_false(leader.is_community_dispatch_eligible())
	var wait_revoked: Array[bool] = []
	var old_timeout: Array[Callable] = []
	leader.control_mode_changed.connect(func(mode: UnitControlState.ControlMode, _before: UnitControlState.ControlMode) -> void:
		if mode == UnitControlState.ControlMode.PERSONAL_POST_MOVE_WAIT:
			old_timeout.append(leader._wait_timer_callback)
			wait_revoked.append(leader.set_automatic_work_return(false))
	)
	assert_true(leader.set_automatic_work_return(true))
	var sync := MoveOrder.new(leader.global_position)
	var before := leader.get_order_revision()
	assert_true(leader.issue_personal_order(sync))
	assert_true(sync.is_succeeded())
	assert_eq(wait_revoked, [true])
	assert_eq(leader.get_order_revision(), before + 1)
	assert_eq(leader.get_control_mode(), UnitControlState.ControlMode.COMMUNITY_FREE)
	assert_false(leader.is_personal_wait_timer_active(), "Synchronous completion honors the callback's OFF")
	assert_false(leader.is_community_dispatch_eligible())
	if assert_eq(old_timeout.size(), 1):
		old_timeout[0].call()
		assert_eq(leader.get_order_revision(), before + 1)
		assert_false(leader.is_community_dispatch_eligible())


func test_adv22_opposite_policy_changes_are_visible_in_same_dispatch_flush() -> void:
	var main := await _boot()
	var a := _leader(main)
	var b := _leader(main, "Units/LeaderB")
	var board := main.get_community_work_board()
	var dispatcher := main.get_community_task_dispatcher()
	var stone := _source(main, &"stone_rock_01")
	var wood := _source(main, &"wood_tree_01")
	var nav := main.get_test_map().get_navigation()
	b.global_position = nav.snap_to_navmesh(wood.global_position + Vector3(-1.9, 0.0, 0.0))
	# Reserve the only slot with an in-tree fixture occupant to force a real task_waiting before the second group.
	stone.max_simultaneous_workers = 1
	assert_true(stone.reserve_worker(b))
	assert_true(a.set_automatic_work_return(true))
	_authorize(main, &"stone", [stone])
	_authorize(main, &"wood", [wood])
	var first := board.get_active_task_for_source(stone)
	var second := board.get_active_task_for_source(wood)
	var in_wait: Array[Dictionary] = []
	var publications: Array[StringName] = []
	a.work_policy_changed.connect(func() -> void: publications.append(a.get_character_id()))
	b.work_policy_changed.connect(func() -> void: publications.append(b.get_character_id()))
	dispatcher.task_waiting.connect(func(task: WorkTask, reason: String) -> void:
		if task == first and in_wait.is_empty():
			var a_off := a.set_automatic_work_return(false)
			var b_on := b.set_automatic_work_return(true)
			in_wait.append({"reason": reason, "off": a_off, "on": b_on,
				"first": dispatcher._check_pre_nav_eligibility(a, second), "second": dispatcher._check_pre_nav_eligibility(b, second)})
	)
	var before := dispatcher.get_flush_execution_count()
	dispatcher._flush_dispatch()
	assert_eq(dispatcher.get_flush_execution_count(), before + 1)
	assert_eq(in_wait.size(), 1)
	if not in_wait.is_empty():
		assert_true(in_wait[0]["off"])
		assert_true(in_wait[0]["on"])
		assert_eq(in_wait[0]["first"], Unit.REASON_INDIVIDUAL_WORK_HELD)
		assert_eq(in_wait[0]["second"], "")
	assert_null(a.get_current_order())
	assert_eq(second.assigned_unit, b, "B becomes eligible inside the same flush")
	assert_eq(second.assigned_order_revision, b.get_order_revision())
	assert_false(board.has_pending_dispatch_lease(second.task_id))
	assert_false(first.is_blocked_reauthorization())
	stone.release_worker(b)
	await wait_process_frames(4)
	assert_false(publications.has(a.get_character_id()), "ON followed by OFF before publication is a single unchanged value")
	assert_eq(publications, [b.get_character_id()])
	var steady := dispatcher.get_flush_execution_count()
	await wait_process_frames(3)
	assert_eq(dispatcher.get_flush_execution_count(), steady, "No polling or idle cascade after convergence")
	print("B52_ADV ", JSON.stringify({"case": "ADV-22", "waiting_events": in_wait,
		"publications": publications, "productive_flush": before + 1, "steady_flushes": steady}))


func test_adv24_teardown_preserves_obligation_and_removes_timer_lease_and_deferred_callbacks() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var peer := _leader(main, "Units/LeaderB")
	var site := await _site_with_transit(main, leader)
	if not assert_not_null(site):
		return
	var record := _adv_recovery_record(main, site, &"adv_teardown")
	if not assert_not_null(record):
		return
	var world := main.get_world_3d()
	var recovery_dispatcher := main.get_construction_manager()._recovery_dispatcher
	recovery_dispatcher._flush()
	var recovery := leader.get_current_order() as RecoveryOrder
	if not assert_not_null(recovery):
		return
	assert_true(peer.set_automatic_work_return(true))
	assert_true(peer.issue_personal_order(MoveOrder.new(peer.global_position)))
	assert_true(peer.is_personal_wait_timer_active())
	var timer_token := peer.get_personal_wait_token_id()
	var timeout := peer._wait_timer_callback
	var before := _adv_snapshot(main, leader, site, record)
	var refused := main.request_controlled_teardown()
	assert_false(refused["ok"])
	assert_eq(refused["reason"], "pending_cancellation_custody")
	assert_eq(_adv_snapshot(main, leader, site, record), before)
	assert_eq(peer.get_personal_wait_token_id(), timer_token)
	assert_true(peer.is_personal_wait_timer_active())
	assert_true(await _until(func() -> bool: return not record.has_unsettled_custody() and leader.get_current_order() == null, 1600))
	assert_true(recovery.is_succeeded())
	var settled := _adv_snapshot(main, leader, site, record)
	assert_false(settled["return"])
	assert_eq(settled["category"], &"")
	assert_eq(settled["weight"], 0)
	var board := main.get_community_work_board()
	var disp := main.get_community_task_dispatcher()
	var tree := _source(main, &"wood_tree_01")
	assert_true(leader.set_automatic_work_return(true))
	_authorize(main, &"wood", [tree])
	var task := board.get_active_task_for_source(tree)
	var lease := board.begin_task_dispatch(task, leader)
	if not assert_not_null(lease):
		return
	disp.request_dispatch()
	assert_true(board.has_pending_dispatch_lease(task.task_id))
	var teardown := main.request_controlled_teardown()
	assert_true(teardown["ok"], str(teardown))
	assert_false(main.is_inside_tree())
	assert_eq(lease.get_state(), CommunityWorkBoard.DispatchLease.State.REVOKED)
	assert_false(board.has_pending_dispatch_lease(task.task_id))
	assert_eq(disp.get_pending_interruption_classification_count(), 0)
	assert_false(peer.is_personal_wait_timer_active())
	assert_false(leader.set_automatic_work_return(false))
	var revision_after := peer.get_order_revision()
	timeout.call()
	assert_eq(peer.get_order_revision(), revision_after)
	assert_true(recovery_dispatcher._pending.is_empty())
	assert_true(recovery_dispatcher._entries.is_empty())
	assert_null(CancellationRecoveryTransaction._authority(world, record.region_id))
	await wait_process_frames(2)
	assert_false(is_instance_valid(main))
	print("B52_ADV ", JSON.stringify({"case": "ADV-24", "refusal": refused, "before": before, "settled": settled,
		"lease_state": lease.get_state(), "closed": teardown["ok"]}))


func test_adv16_partial_cancel_during_transport_preserves_callback_authorization() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var task := await _r1_loaded_community_wood(main, leader, false, 20)
	if not assert_not_null(task):
		return
	var board := main.get_community_work_board()
	var another := _source(main, &"wood_tree_02")
	var reopened := _source(main, &"wood_tree_03")
	_authorize(main, &"wood", [another])
	var remaining := board.get_active_task_for_source(another)
	var cut := remaining.tree_cut_authorization
	var gather := task.assigned_order
	if not assert_true(await _until(func() -> bool: return leader.get_state() == Unit.State.TRANSPORTING, 1100)):
		return
	var before := _adv_snapshot(main, leader, null, null, task.source)
	var authorized_in_callback: Array[WorkTask] = []
	board.task_closed.connect(func(closed: WorkTask) -> void:
		if closed == task:
			_authorize(main, &"wood", [reopened])
			authorized_in_callback.append(board.get_active_task_for_source(reopened))
	)
	assert_eq(_cancel(main, &"wood", [task.source]), 1)
	assert_eq(authorized_in_callback.size(), 1)
	assert_eq(task.state, WorkTask.State.CANCELLED)
	assert_null(board.get_active_task_for_source(task.source))
	assert_eq(remaining.tree_cut_authorization, cut)
	assert_eq(leader.get_current_order(), gather)
	assert_eq(leader.get_work_continuity_resource(), &"wood")
	assert_eq(leader.get_carry_load().provenance_snapshot(), before["provenance"])
	assert_gt(before["weight"], 0)
	assert_true(await _until(func() -> bool: return gather.is_finished(), 1600))
	assert_true(await _until(func() -> bool: return remaining.assigned_unit == leader))
	if not authorized_in_callback.is_empty():
		assert_true(authorized_in_callback[0].is_active())
	assert_false(task.excluded_unit_ids.has(leader.get_instance_id()))
	print("B52_ADV ", JSON.stringify({"case": "ADV-16", "before": before, "closed": task.task_id,
		"remaining": remaining.task_id, "new": authorized_in_callback[0].task_id if not authorized_in_callback.is_empty() else -1,
		"after": _adv_snapshot(main, leader, null, null, remaining.source)}))


func test_adv23_retention_prevents_false_failure_with_real_exclusion_and_unreachable_worker() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var held := _leader(main, "Units/LeaderB")
	var task := await _r1_loaded_community_wood(main, leader, true)
	if not assert_not_null(task):
		return
	var dispatcher := main.get_community_task_dispatcher()
	var board := main.get_community_work_board()
	leader.cancel_current_order()
	assert_true(task.excluded_unit_ids.has(leader.get_instance_id()))
	var spawned := main._test_workers_controller.spawn_temporary_workers()
	if not assert_true(bool(spawned["ok"])):
		return
	var workers: Array = spawned["workers"]
	var remote := workers[0] as Unit
	var inapt := workers[1] as Unit
	var source_position := task.source.global_position
	task.source.global_position += Vector3(230.0, 0.0, 230.0)
	var baby := inapt.definition.duplicate() as CharacterDefinition
	baby.age_stage = CharacterDefinition.AgeStage.BABY
	inapt.apply_definition(baby)
	assert_eq(dispatcher._check_pre_nav_eligibility(held, task), Unit.REASON_INDIVIDUAL_WORK_HELD)
	assert_eq(dispatcher._check_pre_nav_eligibility(leader, task), "manually_overridden")
	assert_eq(dispatcher._check_pre_nav_eligibility(remote, task), "")
	assert_eq(dispatcher._check_pre_nav_eligibility(inapt, task), "community_work_denied")
	var nav := main.get_test_map().get_navigation()
	var approach := GatherSlotPlanner.compute_source_approach_slot(remote.global_position, task.source, nav, [])
	assert_false(approach["valid"], "Remote worker passes structural authority but fails the real path")
	dispatcher._flush_dispatch()
	assert_eq(task.state, WorkTask.State.PENDING_WORKERS)
	assert_eq(task.excluded_unit_ids, {leader.get_instance_id(): true})
	assert_null(task.assigned_unit)
	assert_false(board.has_pending_dispatch_lease(task.task_id))
	task.source.global_position = source_position
	assert_true(held.set_automatic_work_return(true))
	assert_true(await _until(func() -> bool: return task.assigned_unit == held))
	assert_false(task.is_blocked_reauthorization())


func test_adv19_community_continuity_and_lease_cannot_cross_equal_world_names() -> void:
	var main := await _boot()
	var foreign := await _boot()
	var leader := _leader(main)
	var local_tree := _source(main, &"wood_tree_01")
	var foreign_tree := _source(foreign, &"wood_tree_01")
	_short_tree(local_tree, 1)
	var nav := main.get_test_map().get_navigation()
	leader.global_position = nav.snap_to_navmesh(local_tree.global_position + Vector3(-2.0, 0.0, 0.0))
	if not assert_true(_start_personal_gather(main, leader, local_tree)):
		return
	var gather := leader.get_current_order()
	assert_true(await _until(func() -> bool: return gather.is_finished(), 1600))
	assert_true(gather.is_succeeded())
	assert_false(leader.is_automatic_work_return_enabled())
	assert_eq(leader.get_work_continuity_resource(), &"wood")
	assert_true(leader.is_community_dispatch_eligible())
	_authorize(foreign, &"wood", [foreign_tree])
	var foreign_board := foreign.get_community_work_board()
	var foreign_task := foreign_board.get_active_task_for_source(foreign_tree)
	assert_eq(leader.get_meta(&"region_id"), foreign_task.region_id)
	assert_eq(local_tree.get_source_id(), foreign_task.source_id)
	assert_ne(leader.get_world_3d(), foreign_tree.get_world_3d())
	assert_eq(foreign.get_community_task_dispatcher()._check_pre_nav_eligibility(leader, foreign_task), "world_mismatch")
	assert_null(foreign_board.begin_task_dispatch(foreign_task, leader))
	assert_eq(foreign_board.register_gather_task(_source(main, &"wood_tree_02"))["reason"], "region_mismatch")
	assert_false(foreign_board.has_pending_dispatch_lease(foreign_task.task_id))
	assert_null(foreign_task.assigned_unit)
	assert_null(leader.get_current_order())
	assert_eq(leader.get_work_continuity_resource(), &"wood")


func test_adv15_reserved_withdrawal_publishes_same_lot_before_rejected_reentry() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var manager := main.get_construction_manager()
	var inventory := main.get_settlement_inventory()
	assert_true(inventory.deposit(&"wood", 12))
	assert_true(inventory.deposit(&"stone", 6))
	var building := preload("res://data/buildings/shelter_basic.tres") as BuildingDefinition
	var created := manager.try_create_site_from_placement(building, Vector3(-6.0, 0.0, 1.5))
	if not assert_true(created["ok"]):
		return
	var site := created["site"] as ConstructionSite
	var before := _adv_snapshot(main, leader, site)
	var events: Array[Dictionary] = []
	var observe := func(label: String) -> void:
		if leader.get_carry_load().get_amount(&"wood") <= 0 or not leader._is_reserved_withdrawal_locked():
			return
		var observed := _adv_snapshot(main, leader, site)
		var changed := leader.set_automatic_work_return(not leader.is_automatic_work_return_enabled())
		var refused := not leader.issue_personal_order(MoveOrder.new(leader.global_position))
		var reason := leader.get_last_order_rejection_reason()
		events.append({"signal": label, "before": observed, "after": _adv_snapshot(main, leader, site),
			"toggle": changed, "refused": refused, "reason": reason})
	var stock_callback := observe.bind("stock")
	var load_callback := observe.bind("load")
	inventory.inventory_changed.connect(stock_callback)
	leader.get_carry_load().load_changed.connect(load_callback)
	leader.global_position = main.get_camp_storage_zone().global_position
	assert_true(main.get_command_controller().command_units_to_site(site, [leader]))
	var collected := await _until(func() -> bool: return site.has_deliverable_transit_claim_for_unit(leader), 1000)
	inventory.inventory_changed.disconnect(stock_callback)
	leader.get_carry_load().load_changed.disconnect(load_callback)
	if not assert_true(collected):
		return
	assert_eq(events.size(), 2)
	for event: Dictionary in events:
		assert_true(event["toggle"])
		assert_true(event["refused"])
		assert_eq(event["reason"], CommandController.REASON_UNIT_TRANSACTION_LOCKED)
		for key: String in ["revision", "order", "stock", "site_reserved", "provenance", "weight", "mode", "category"]:
			assert_eq(event["after"][key], event["before"][key])
	if events.size() == 2:
		assert_eq(events[0]["signal"], "stock")
		assert_eq(events[1]["signal"], "load")
		assert_eq(events[0]["after"]["provenance"], events[1]["before"]["provenance"])
	var committed := _adv_snapshot(main, leader, site)
	var operations: Dictionary = committed["provenance"]["ledger"]["operations"]
	var receipts: Array[Dictionary] = []
	var coordinator := ReservedWithdrawalCoordinator.new()
	for operation_id: StringName in operations:
		var receipt := coordinator.get_receipt_in_domain(main.get_world_3d(), site.region_id, operation_id)
		if not receipt.is_empty():
			receipts.append(receipt)
			assert_eq(receipt["site_instance_id"], site.get_instance_id())
			assert_eq(receipt["unit_instance_id"], leader.get_instance_id())
			assert_eq(receipt["committed_amount"], committed["amounts"][receipt["resource_id"]])
			var lot: Dictionary = committed["provenance"]["ledger"]["lots"][receipt["lot_id"]]
			assert_eq(lot["origin"], CarryProvenanceLedger.SITE_RESERVED)
			assert_eq(lot["generation"], receipt["generation"])
	assert_eq(receipts.size(), 1)
	var rejected := SiteCancellationTransaction.execute(site, &"adv_reserved_rollback", {}, SiteCancellationTransaction.FailureStage.RECORD)
	assert_false(rejected["ok"])
	assert_eq(rejected["reason"], "injected_precommit_failure")
	assert_eq(_adv_snapshot(main, leader, site), committed)
	assert_true(site.has_deliverable_transit_claim_for_unit(leader))
	print("B52_ADV ", JSON.stringify({"case": "ADV-15", "before": before, "committed": committed,
		"events": events, "receipts": receipts, "rollback": rejected}))


func test_adv21_obsolete_timer_cannot_release_new_order_after_definition_change() -> void:
	var main := await _boot()
	var leader := _leader(main)
	assert_true(leader.set_automatic_work_return(true))
	assert_true(leader.issue_personal_order(MoveOrder.new(leader.global_position)))
	var timeout := leader._wait_timer_callback
	var wait_revision := leader.get_order_revision()
	var nav := main.get_test_map().get_navigation()
	var move := MoveOrder.new(nav.snap_to_navmesh(leader.global_position + Vector3(-4.0, 0.0, 3.0)))
	assert_true(leader.issue_personal_order(move))
	assert_true(leader.get_current_order() == move and move.is_active())
	var newest := leader.definition.duplicate() as CharacterDefinition
	newest.age_stage = CharacterDefinition.AgeStage.YOUTH
	newest.founding_house_origin = CharacterDefinition.FoundingHouseOrigin.DIRECT_DESCENDANT
	leader.apply_definition(newest)
	assert_eq(leader.get_definition(), newest)
	assert_gt(leader.get_order_revision(), wait_revision)
	var revision := leader.get_order_revision()
	timeout.call()
	assert_eq(leader.get_current_order(), move)
	assert_eq(leader.get_order_revision(), revision)
	assert_false(leader.is_community_dispatch_eligible())
	assert_false(leader.is_personal_wait_timer_active())
	assert_true(await _until(func() -> bool: return move.is_succeeded()))
	assert_true(leader.is_personal_wait_timer_active())
	timeout.call()
	assert_eq(leader.get_order_revision(), revision)
	assert_true(leader.is_personal_wait_timer_active())


func test_adv13_adv14_stock_events_preserve_manual_override_until_explicit_recovery() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var peer := _leader(main, "Units/LeaderB")
	var site := await _site_with_transit(main, leader)
	if not assert_not_null(site):
		return
	var record := _adv_recovery_record(main, site, &"adv_manual_and_explicit")
	if not assert_not_null(record):
		return
	var manager := main.get_construction_manager()
	var dispatcher := manager._recovery_dispatcher
	dispatcher._flush()
	var recovery := leader.get_current_order() as RecoveryOrder
	if not assert_not_null(recovery):
		return
	var before := _adv_snapshot(main, leader, site, record)
	assert_true(leader.issue_personal_order(MoveOrder.new(leader.global_position)))
	assert_true(recovery.manual_interruption)
	assert_eq(recovery.get_interruption_cause(), UnitOrder.InterruptionCause.PERSONAL_MOVE)
	assert_true(leader.set_automatic_work_return(true))
	assert_true(leader.set_automatic_work_return(false))
	var manual := _adv_snapshot(main, leader, site, record)
	assert_eq(manual["provenance"], before["provenance"])
	assert_true(manual["entry"]["manual"])
	assert_true(main.get_settlement_inventory().deposit(&"stone", 1))
	await wait_process_frames(3)
	assert_null(leader.get_current_order())
	assert_true(dispatcher._entries[leader.get_character_id()]["manual"])
	assert_true(record.has_unsettled_custody())
	var tree := _source(main, &"wood_tree_01")
	_short_tree(tree, 1)
	peer.global_position = main.get_test_map().get_navigation().snap_to_navmesh(tree.global_position + Vector3(-2.0, 0.0, 0.0))
	assert_true(_start_personal_gather(main, peer, tree))
	var peer_gather := peer.get_current_order()
	assert_true(await _until(func() -> bool: return peer_gather.is_finished(), 1600))
	assert_true(peer_gather.is_succeeded())
	assert_eq(peer.get_work_continuity_resource(), &"wood")
	assert_false(peer.is_automatic_work_return_enabled())
	var peer_before := _adv_snapshot(main, peer, site, record)
	var forged := RecoveryOrder.new(record.cancel_id, record.region_id, main.get_camp_storage_zone(),
		main.get_settlement_inventory(), dispatcher)
	assert_false(peer.issue_recovery_order(forged, peer.get_order_revision(), true))
	assert_eq(peer.get_last_order_rejection_reason(), "unadmitted_recovery_order")
	assert_eq(_adv_snapshot(main, peer, site, record), peer_before)
	assert_true(bool(manager.assign_cancellation_recovery(record.cancel_id, [leader]).get("ok", false)))
	var explicit := _adv_snapshot(main, leader, site, record)
	assert_eq(explicit["provenance"], manual["provenance"])
	assert_false(explicit["return"])
	assert_eq(explicit["category"], &"")
	assert_true(await _until(func() -> bool: return not record.has_unsettled_custody() and leader.get_current_order() == null, 1600))
	assert_false(leader.is_automatic_work_return_enabled())
	assert_eq(leader.get_work_continuity_resource(), &"")
	assert_false(leader.is_community_dispatch_eligible())
	assert_false(leader.has_personal_wait_timer())
	assert_eq(peer.get_work_continuity_resource(), &"wood")
	print("B52_ADV ", JSON.stringify({"case": "ADV-13/14", "before": before, "manual": manual, "explicit": explicit,
		"settled": _adv_snapshot(main, leader, site, record)}))


func test_b54_c03_partial_personal_delivery_preserves_residual_custody_and_context() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var task := await _r1_loaded_community_wood(main, leader, true)
	if not assert_not_null(task):
		return
	var inventory := main.get_settlement_inventory()
	var stock := inventory.get_physical_amount(&"wood")
	var reserved := inventory.get_all_reserved_amounts()
	var authorization := task.tree_cut_authorization
	if not assert_true(await _until(func() -> bool: return leader.get_carry_load().get_amount(&"wood") >= 2)):
		return
	var before := _snapshot(leader, task.source)
	var lots: Dictionary = before["provenance"]["ledger"]["lots"]
	var lot_id: StringName = lots.keys()[0]
	var order := DeliverToCampOrder.new(main.get_camp_storage_zone(), inventory, true,
		main.get_construction_manager().get_region_id(), [{"lot_id": lot_id, "amount": 1}])
	var point := leader.global_position
	if not assert_true(leader.issue_personal_order(order)):
		return
	var revision := leader.get_order_revision()
	if not assert_true(await _until(func() -> bool:
		return leader.global_position.distance_to(point) > 0.35 and leader.get_current_order() == order
	)):
		return
	assert_true(leader.set_automatic_work_return(false))
	var during := _snapshot(leader)
	assert_eq(during["order"], order.get_instance_id())
	assert_eq(during["revision"], revision)
	assert_eq(during["category"], &"wood")
	assert_eq(during["provenance"], before["provenance"])
	assert_eq(inventory.get_physical_amount(&"wood"), stock)
	var discharge: Array[Dictionary] = []
	leader.order_finished.connect(func(finished: UnitOrder) -> void:
		if finished == order:
			discharge.append(_snapshot(leader))
	)
	if not assert_true(await _until(func() -> bool: return order.is_finished(), 1600)):
		return
	assert_true(order.is_succeeded(), order.failure_reason)
	assert_eq(order.last_delivered, {&"wood": 1})
	assert_eq(order.get_delivered_trips(), 1)
	assert_false(order.last_replayed)
	var selected: Array = order.last_receipt.get("selected_lots", [])
	if not assert_eq(selected.size(), 1) or not assert_eq(discharge.size(), 1):
		return
	var record: Dictionary = selected[0]
	assert_eq(record["lot_id"], lot_id)
	assert_eq(record["selected_quantity"], 1)
	assert_eq(lots[lot_id]["unit_id"], before["unit"])
	assert_eq(record["origin"], lots[lot_id]["origin"])
	assert_eq(record["generation"], lots[lot_id]["generation"])
	assert_eq(order.last_receipt["identity"]["region_id"], before["region"])
	assert_eq(inventory.get_physical_amount(&"wood"), stock + 1)
	assert_eq(inventory.get_all_reserved_amounts(), reserved)
	var expected_lots := lots.duplicate(true)
	expected_lots[lot_id]["quantity"] -= 1
	if expected_lots[lot_id]["quantity"] == 0:
		expected_lots.erase(lot_id)
	assert_eq(discharge[0]["provenance"]["ledger"]["lots"], expected_lots,
		"All residual lots retain identity, origin and unit custody")
	assert_eq(discharge[0]["amounts"][&"wood"], int(before["amounts"][&"wood"]) - 1)
	assert_eq(discharge[0]["category"], &"wood")
	assert_true(await _until(func() -> bool: return task.assigned_unit == leader))
	assert_eq(task.tree_cut_authorization, authorization)
	assert_false(leader.is_automatic_work_return_enabled())
	print("B54_C03 ", JSON.stringify({"before": before, "after": discharge[0], "receipt": order.last_receipt}))


func test_b54_o06_child_personal_food_continues_only_food() -> void:
	var main := await _boot()
	var leader := _leader(main)
	var child := leader.get_definition().duplicate() as CharacterDefinition
	child.founding_house_origin = CharacterDefinition.FoundingHouseOrigin.DIRECT_DESCENDANT
	child.age_stage = CharacterDefinition.AgeStage.CHILD
	leader.apply_definition(child)
	var first := _source(main, &"food_bush_01")
	var next := _source(main, &"food_bush_02")
	var tree := _source(main, &"wood_tree_01")
	var rock := _source(main, &"stone_rock_01")
	var board := main.get_community_work_board()
	first.initial_amount = 1
	first.max_extract_per_operation = 1
	first.set_gather_cycle_timings(0.16, 0.0)
	var nav := main.get_test_map().get_navigation()
	leader.global_position = nav.snap_to_navmesh(first.global_position + Vector3(-1.8, 0.0, 0.0))
	assert_false(leader.is_automatic_work_return_enabled())
	_authorize(main, &"wood", [tree])
	_authorize(main, &"stone", [rock])
	_authorize(main, &"food", [next])
	if not assert_true(_start_personal_gather(main, leader, first)):
		return
	assert_eq(leader.get_active_order_origin(), UnitOrder.OrderOrigin.PERSONAL)
	assert_eq(leader.get_work_continuity_resource(), &"food")
	var original := leader.get_current_order()
	var revision := leader.get_order_revision()
	for forbidden: ResourceSource in [tree, rock]:
		assert_false(_start_personal_gather(main, leader, forbidden))
		assert_eq(leader.get_current_order(), original)
		assert_eq(leader.get_order_revision(), revision)
	var food_task := board.get_active_task_for_source(next)
	if not assert_not_null(food_task):
		return
	if not assert_true(await _until(func() -> bool: return food_task.assigned_unit == leader, 1700)):
		return
	assert_true(first.is_depleted())
	assert_true(original.is_succeeded())
	assert_eq(leader.get_work_continuity_resource(), &"food")
	assert_false(leader.is_automatic_work_return_enabled())
	assert_false(UnitControlPermissions.can_participate_in_community_work(leader, WorkTask.Kind.GATHER_WOOD))
	assert_false(UnitControlPermissions.can_participate_in_community_work(leader, WorkTask.Kind.GATHER_STONE))
	assert_null(board.get_active_task_for_source(tree).assigned_unit)
	assert_null(board.get_active_task_for_source(rock).assigned_unit)
