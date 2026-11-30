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
		leader.get_movement().stop_movement()
		assert_true(await _until(func() -> bool: return moving.is_finished()))
		assert_eq(moving.status, UnitOrder.Status.FAILED)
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
	assert_true(leader.set_automatic_work_return(false))
	assert_eq(leader.get_current_order(), construction)
	assert_eq(leader.get_order_revision(), rev)
	Engine.time_scale = 3.0
	var completed := await _until(func() -> bool: return not cm.get_completed_buildings().is_empty() and leader.get_current_order() == null, 2800)
	Engine.time_scale = 1.0
	if assert_true(completed, "Current site completes physically with return disabled"):
		assert_true(construction.is_succeeded())
		assert_eq(cm.get_completed_buildings()[0].building_id, site_id)
	assert_eq(leader.get_work_continuity_resource(), &"")
	assert_eq(next_site.get_worker_role(leader), ConstructionSite.WorkerRole.UNASSIGNED)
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
