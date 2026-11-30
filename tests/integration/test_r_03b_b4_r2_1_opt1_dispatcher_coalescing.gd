extends TestCase
## Permanent integration suite for R-03B B4-R2.1 / OPT-1:
## Event-driven coalescing of CommunityTaskDispatcher without losing legitimate dispatches,
## preserving B2-R2 two-event interruption correlation, Stage 2A refusal safety,
## nested batch cancellation, direct flush coexistence, D-05 simultaneous expirations,
## and regional conservation D0-A04.

const MAIN_SCENE: PackedScene = preload("res://src/main/main.tscn")
const Audit := preload("res://tests/framework/regional_conservation_audit.gd")


class Stage2AAdversarialGatherOrder extends GatherResourceOrder:
	var refuse_in_cancel_stage_2a: bool = false
	var on_cancel_attempt: Callable = Callable()
	var cancel_attempt_count: int = 0

	func cancel(movement: UnitMovement, reason: String = REASON_CANCELLED) -> void:
		cancel_attempt_count += 1
		if on_cancel_attempt.is_valid():
			on_cancel_attempt.call()
		if refuse_in_cancel_stage_2a:
			return
		super.cancel(movement, reason)


func test_opt1_obs01_nested_update_before_dispatcher_listener() -> void:
	await _verify_nested_assignment_update(true)


func test_opt1_obs01_nested_update_after_dispatcher_listener() -> void:
	await _verify_nested_assignment_update(false)


func _verify_nested_assignment_update(external_first: bool) -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"]
	var board: CommunityWorkBoard = ctx["board"]
	var dispatcher: CommunityTaskDispatcher = ctx["dispatcher"]
	var source := _find_sources_by_resource(main, &"wood")[0]
	var record := _attach_flush_recorder(dispatcher)
	var updates: Array[WorkTask] = []
	var requests_from_nested: Array[int] = []
	var observer := func(task: WorkTask) -> void:
		if task.source != source or task.state != WorkTask.State.IN_PROGRESS:
			return
		updates.append(task)
		if updates.size() != 1:
			return
		var requests := dispatcher.get_dispatch_request_count()
		# Independent observer requests reevaluation using the Board's real notification.
		board.notify_task_updated(task)
		requests_from_nested.append(dispatcher.get_dispatch_request_count() - requests)

	board.task_updated.connect(observer)
	if external_first:
		# Reconfigure with the normal API so the Board calls the external observer first.
		dispatcher.configure(board, ctx["cmd"], ctx["nav"], main.get_node("Units"),
			ctx["camp"], ctx["inv"], ctx["region_id"])
	await wait_process_frames(2)
	var requests_before := dispatcher.get_dispatch_request_count()
	var selection: SourceSelectionModel = ctx["source_model"]
	var input: AutonomousGatherInput = ctx["gi"]
	selection.add_sources([source])
	assert_true(bool(input.authorize_selected_category(&"wood").get("ok")))
	await wait_process_frames(5)

	var task := board.get_active_task_for_source(source)
	assert_not_null(task, "The community order was installed by the real dispatcher")
	assert_eq(updates, [task, task], "Subscribers observe both the assignment and the nested update")
	assert_eq(requests_from_nested, [1], "The external notification requests reevaluation before returning to its caller")
	assert_eq(dispatcher.get_dispatch_request_count() - requests_before, 2, "Registration and the external update are the only requests")
	assert_eq(record["assigned_per_flush"], [1, 0], "The external update gets one reevaluation without an idle cascade")
	board.task_updated.disconnect(observer)
	await _teardown_main(ctx)


func before_each() -> void:
	Engine.physics_ticks_per_second = 120
	Engine.time_scale = 1.0


func after_each() -> void:
	Engine.physics_ticks_per_second = 60
	Engine.time_scale = 1.0
	if get_tree() != null:
		get_tree().paused = false


func _boot_main(wait_sec: float = 0.12) -> Dictionary:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_test_child(vp)

	var main: MainScene = MAIN_SCENE.instantiate() as MainScene
	main.use_provenance_economy = true
	main.automatic_cancellation_recovery = true
	main.use_d2_2_hud = false
	main.experimental_personal_post_move_wait_sec = wait_sec
	vp.add_child(main)
	for founder: Unit in main.get_units():
		founder.set_automatic_work_return(true)
	await wait_process_frames(2)
	await wait_physics_frames(2)

	var nav: WorldNavigation = main.get_test_map().get_navigation()
	for _i: int in range(360):
		if nav.is_navigation_ready():
			break
		await wait_physics_frames(1)
	assert_true(nav.is_navigation_ready(), "Navigation ready")

	var gi: AutonomousGatherInput = main.get_input_controller() as AutonomousGatherInput
	return {
		"vp": vp,
		"main": main,
		"nav": nav,
		"board": main.get_community_work_board(),
		"dispatcher": main.get_community_task_dispatcher(),
		"cmd": main.get_command_controller(),
		"gi": gi,
		"source_model": gi.get_source_selection_model() if gi != null else null,
		"hud": main.get_community_selection_actions_hud(),
		"inv": main.get_settlement_inventory(),
		"camp": main.get_camp_storage_zone(),
		"leader_a": main.get_node("Units/LeaderA") as Unit,
		"leader_b": main.get_node("Units/LeaderB") as Unit,
		"region_id": main.get_construction_manager().get_region_id(),
	}


func _teardown_main(ctx: Dictionary) -> void:
	var main: MainScene = ctx.get("main") as MainScene
	var vp: SubViewport = ctx.get("vp") as SubViewport
	if main != null and is_instance_valid(main):
		main.request_controlled_teardown()
	if vp != null and is_instance_valid(vp):
		vp.queue_free()
	await wait_process_frames(2)


func _find_sources_by_resource(main: MainScene, res_id: StringName) -> Array[ResourceSource]:
	var result: Array[ResourceSource] = []
	for s: ResourceSource in main.get_test_map().get_all_region_resource_sources():
		if s.get_resource_id() == res_id:
			result.append(s)
	return result


func _attach_flush_recorder(disp: CommunityTaskDispatcher) -> Dictionary:
	var rec: Dictionary = {
		"started": 0,
		"finished": 0,
		"assigned_total": 0,
		"assigned_per_flush": [],
		"current_assigned": 0,
	}
	var on_start := func() -> void:
		rec["started"] = int(rec["started"]) + 1
		rec["current_assigned"] = 0
	var on_assign := func(_t: WorkTask, _u: Unit, _o: GatherResourceOrder) -> void:
		rec["assigned_total"] = int(rec["assigned_total"]) + 1
		rec["current_assigned"] = int(rec["current_assigned"]) + 1
	var on_finish := func() -> void:
		rec["finished"] = int(rec["finished"]) + 1
		var arr: Array = rec["assigned_per_flush"] as Array
		arr.append(int(rec["current_assigned"]))
	disp.dispatch_batch_started.connect(on_start)
	disp.task_assigned.connect(on_assign)
	disp.dispatch_batch_finished.connect(on_finish)
	return rec


func _reset_recorder(rec: Dictionary) -> void:
	rec["started"] = 0
	rec["finished"] = 0
	rec["assigned_total"] = 0
	rec["current_assigned"] = 0
	(rec["assigned_per_flush"] as Array).clear()


func _install_adversarial_order(
	board: CommunityWorkBoard,
	task: WorkTask,
	unit: Unit,
	adv_ord: Stage2AAdversarialGatherOrder
) -> bool:
	var lease: CommunityWorkBoard.DispatchLease = board.begin_task_dispatch(task, unit)
	if lease == null:
		return false
	if not unit.issue_community_order(adv_ord, lease):
		return false
	if not board.commit_task_dispatch(lease):
		return false
	task.assigned_unit = unit
	task.assigned_order = adv_ord
	task.assigned_order_revision = unit.get_order_revision()
	task.state = WorkTask.State.IN_PROGRESS
	board.notify_task_updated(task)
	return true


# ==============================================================================
# OPT1-T01: Multiple equivalent dispatch requests before deferred flush coalesce to 1 flush
# ==============================================================================
func test_opt1_t01_multiple_equivalent_requests_before_flush() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var rocks := _find_sources_by_resource(main, &"stone")
	assert_true(rocks.size() >= 2)

	var rec := _attach_flush_recorder(disp)
	var sched_before: int = disp.get_deferred_flush_schedule_count()
	board.register_gather_task(rocks[0])
	board.register_gather_task(rocks[1])
	for _i: int in range(8):
		disp.request_dispatch()

	await wait_process_frames(3)
	assert_eq(disp.get_deferred_flush_schedule_count() - sched_before, 1, "OPT1-T01: Exactly 1 deferred callback scheduled for 10 requests")
	assert_eq(int(rec["started"]), 1, "OPT1-T01: Equivalent requests + 2 assignments coalesce to exactly 1 flush")
	assert_eq(int(rec["finished"]), 1, "OPT1-T01: Balanced dispatch_batch_finished count")
	assert_eq(int(rec["assigned_total"]), 2, "OPT1-T01: Both workers assigned in the single flush")
	assert_eq(rec["assigned_per_flush"], [2], "OPT1-T01: Zero idle follow-up flushes")
	await _teardown_main(ctx)


# ==============================================================================
# OPT1-T02: Redundant requests during flush coalesce without duplicate follow-up flushes
# ==============================================================================
func test_opt1_t02_redundant_requests_during_flush() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var trees := _find_sources_by_resource(main, &"wood")
	var rocks := _find_sources_by_resource(main, &"stone")
	assert_true(trees.size() >= 2 and rocks.size() >= 2)

	# Part A: Nominal assignment (internal notify_task_updated) must NOT trigger idle follow-up flushes.
	var rec := _attach_flush_recorder(disp)
	board.register_gather_group([trees[0], trees[1]])
	board.register_gather_group([rocks[0], rocks[1]])
	await wait_process_frames(3)
	assert_eq(int(rec["started"]), 1, "OPT1-T02A: Nominal assignment with waiting tasks runs 1 flush (zero self-triggered idle flushes)")
	assert_eq(rec["assigned_per_flush"], [2], "OPT1-T02A: Single flush assigns both workers with zero empty reruns")

	# Part B: Multiple explicit redundant request_dispatch() calls during a flush must coalesce into at most 1 follow-up (never 2+).
	var injected := [0]
	var on_assign_spam := func(_t: WorkTask, _u: Unit, _o: GatherResourceOrder) -> void:
		if int(injected[0]) == 0:
			injected[0] = 1
			for _k: int in range(5):
				disp.request_dispatch()
	disp.task_assigned.connect(on_assign_spam)

	# Cancel active trees so both workers re-dispatch to rocks and trigger on_assign_spam during flush 1.
	_reset_recorder(rec)
	disp.cancel_tasks_for_sources([trees[0], trees[1]], &"wood")
	await wait_process_frames(3)
	if disp.task_assigned.is_connected(on_assign_spam):
		disp.task_assigned.disconnect(on_assign_spam)

	assert_eq(int(injected[0]), 1, "OPT1-T02B: Redundant requests were injected during flush 1")
	assert_eq(int(rec["started"]), 2, "OPT1-T02B: 5 redundant requests during flush coalesce into exactly 1 follow-up (total 2, never 3)")
	assert_eq(int(rec["finished"]), 2, "OPT1-T02B: Balanced batch finished count")
	assert_eq(int(rec["assigned_total"]), 2, "OPT1-T02B: Zero duplicate assignments")
	await _teardown_main(ctx)


# ==============================================================================
# OPT1-T03: Legitimate event during flush triggers required follow-up pass
# ==============================================================================
func test_opt1_t03_legitimate_event_during_flush_runs_followup() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var rocks := _find_sources_by_resource(main, &"stone")
	var bushes := _find_sources_by_resource(main, &"food")

	var rec := _attach_flush_recorder(disp)
	var added_during_flush := [false]
	var on_assign_add_task := func(_t: WorkTask, _u: Unit, _o: GatherResourceOrder) -> void:
		if not bool(added_during_flush[0]):
			added_during_flush[0] = true
			board.register_gather_task(bushes[0])
	disp.task_assigned.connect(on_assign_add_task)

	# Only 1 rock initially -> 1st worker assigned during flush 1 -> listener registers bush -> 2nd flush MUST assign 2nd worker!
	board.register_gather_task(rocks[0])
	await wait_process_frames(3)
	if disp.task_assigned.is_connected(on_assign_add_task):
		disp.task_assigned.disconnect(on_assign_add_task)

	assert_true(bool(added_during_flush[0]), "OPT1-T03: New task registered during flush 1")
	assert_eq(int(rec["started"]), 2, "OPT1-T03: Exactly 2 passes executed (pass 1 rock + pass 2 bush, zero extra empty pass)")
	assert_eq(int(rec["assigned_total"]), 2, "OPT1-T03: Both tasks legitimately assigned across the 2 passes")
	assert_eq(rec["assigned_per_flush"], [1, 1], "OPT1-T03: Each pass performed 1 legitimate assignment")
	var bush_task := board.get_active_task_for_source(bushes[0])
	assert_not_null(bush_task)
	assert_not_null(bush_task.assigned_unit, "OPT1-T03: Newly registered bush task received the second worker")
	await _teardown_main(ctx)


# ==============================================================================
# OPT1-T04: Request received during dispatch_batch_finished is never lost
# ==============================================================================
func test_opt1_t04_request_during_dispatch_batch_finished() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var rocks := _find_sources_by_resource(main, &"stone")
	var bushes := _find_sources_by_resource(main, &"food")

	var rec := _attach_flush_recorder(disp)
	var triggered := [false]
	var on_batch_done := func() -> void:
		if not bool(triggered[0]):
			triggered[0] = true
			board.register_gather_task(bushes[0])
	disp.dispatch_batch_finished.connect(on_batch_done)

	board.register_gather_task(rocks[0])
	await wait_process_frames(3)
	if disp.dispatch_batch_finished.is_connected(on_batch_done):
		disp.dispatch_batch_finished.disconnect(on_batch_done)

	assert_true(bool(triggered[0]), "OPT1-T04: Listener registered new task inside dispatch_batch_finished")
	assert_eq(int(rec["started"]), 2, "OPT1-T04: Follow-up pass scheduled cleanly from dispatch_batch_finished (no extra empty pass)")
	assert_eq(rec["assigned_per_flush"], [1, 1], "OPT1-T04: Both workers assigned (1 per legitimate pass)")
	assert_not_null(board.get_active_task_for_source(bushes[0]).assigned_unit, "OPT1-T04: Task created in dispatch_batch_finished assigned")
	await _teardown_main(ctx)


# ==============================================================================
# OPT1-T05: Batch cancellation with multiple callbacks does not flush mid-batch or duplicate post-batch
# ==============================================================================
func test_opt1_t05_batch_cancel_multiple_callbacks() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var trees := _find_sources_by_resource(main, &"wood")
	var rocks := _find_sources_by_resource(main, &"stone")

	board.register_gather_group(trees)
	board.register_gather_group(rocks)
	await wait_process_frames(3)

	var rec := _attach_flush_recorder(disp)
	var closed_seen := [0]
	var flushes_during_closed := [0]
	var on_closed := func(_t: WorkTask) -> void:
		closed_seen[0] = int(closed_seen[0]) + 1
		disp.request_dispatch()
		flushes_during_closed[0] = int(rec["started"])
	board.task_closed.connect(on_closed)

	var res := disp.cancel_tasks_for_sources(trees, &"wood")
	assert_true(bool(res["ok"]), "OPT1-T05: Batch cancel succeeded")
	assert_eq(int(res["cancelled_count"]), trees.size())
	assert_eq(int(rec["started"]), 0, "OPT1-T05: Zero synchronous flush ran during batch cancellation")
	assert_eq(int(flushes_during_closed[0]), 0, "OPT1-T05: Zero flush ran during task_closed callbacks")

	await wait_process_frames(3)
	if board.task_closed.is_connected(on_closed):
		board.task_closed.disconnect(on_closed)

	assert_eq(int(closed_seen[0]), trees.size())
	assert_eq(int(rec["started"]), 1, "OPT1-T05: Exactly 1 coalesced flush ran after batch cancellation")
	assert_eq(rec["assigned_per_flush"], [2], "OPT1-T05: Both workers reassigned in the single flush")
	await _teardown_main(ctx)


# ==============================================================================
# OPT1-T06: Nested batch cancellation holds dispatch until outermost batch closes
# ==============================================================================
func test_opt1_t06_nested_batch_cancel_and_resume() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var trees := _find_sources_by_resource(main, &"wood")
	var rocks := _find_sources_by_resource(main, &"stone")
	var bushes := _find_sources_by_resource(main, &"food")

	board.register_gather_group(trees)
	board.register_gather_group(rocks)
	board.register_gather_group(bushes)
	await wait_process_frames(3)

	var rec := _attach_flush_recorder(disp)
	var nested_ran := [false]
	var nested_flushes_at_inner_exit := [-1]
	var on_closed_nest := func(t: WorkTask) -> void:
		if not bool(nested_ran[0]) and t.resource_id == &"wood":
			nested_ran[0] = true
			var inner_res := disp.cancel_tasks_for_sources(rocks, &"stone")
			assert_true(bool(inner_res["ok"]), "OPT1-T06: Nested stone cancel succeeded")
			nested_flushes_at_inner_exit[0] = int(rec["started"])
	board.task_closed.connect(on_closed_nest)

	var outer_res := disp.cancel_tasks_for_sources(trees, &"wood")
	assert_true(bool(outer_res["ok"]), "OPT1-T06: Outer wood cancel succeeded")
	assert_true(bool(nested_ran[0]), "OPT1-T06: Nested cancellation executed inside outer batch")
	assert_eq(int(nested_flushes_at_inner_exit[0]), 0, "OPT1-T06: Zero flush ran when inner batch exited while outer depth > 0")
	assert_eq(int(rec["started"]), 0, "OPT1-T06: Zero synchronous flush ran before deferred frame")

	await wait_process_frames(3)
	if board.task_closed.is_connected(on_closed_nest):
		board.task_closed.disconnect(on_closed_nest)

	assert_eq(int(rec["started"]), 1, "OPT1-T06: Outermost batch exit triggered exactly 1 coalesced flush")
	assert_eq(rec["assigned_per_flush"], [2], "OPT1-T06: Both workers reassigned directly to remaining food tasks")
	for b: ResourceSource in bushes:
		assert_not_null(board.get_active_task_for_source(b), "OPT1-T06: Food tasks preserved")
	assert_eq(board.get_active_tasks().size(), bushes.size(), "OPT1-T06: Wood and stone tasks remain closed without resurrection")
	await _teardown_main(ctx)


# ==============================================================================
# OPT1-T07: Reentrant callback and Stage 2A cancellation refusal
# ==============================================================================
func test_opt1_t07_reentrant_callback_and_stage2a_refusal() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var inv: SettlementInventory = ctx["inv"] as SettlementInventory
	var camp: CampStorageZone = ctx["camp"] as CampStorageZone
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var world: World3D = main.get_world_3d()
	var region_id: StringName = ctx["region_id"] as StringName
	var trees := _find_sources_by_resource(main, &"wood")
	var tree := trees[0]

	var snap_wood_0 := Audit.capture(get_tree(), world, region_id, &"wood", inv)
	leader_a.global_position = tree.global_position + Vector3(-1.4, 0.0, 0.0)
	leader_b.global_position = tree.global_position + Vector3(1.5, 0.0, 0.0)

	var reg := board.register_gather_task(tree)
	var task: WorkTask = reg["task"] as WorkTask
	var adv_ord := Stage2AAdversarialGatherOrder.new(tree, camp, inv, -1.0, -1.0, true, region_id, task.tree_cut_authorization)
	assert_true(_install_adversarial_order(board, task, leader_a, adv_ord))
	await wait_process_frames(2)

	var rec := _attach_flush_recorder(disp)
	var rev0: int = leader_a.get_order_revision()
	adv_ord.refuse_in_cancel_stage_2a = true
	adv_ord.on_cancel_attempt = func() -> void:
		disp.request_dispatch()
		disp._flush_dispatch()

	var mv := MoveOrder.new(leader_a.global_position + Vector3(-3.0, 0.0, 0.0))
	assert_false(leader_a.issue_personal_order(mv), "OPT1-T07: Stage 2A refusal rejects MoveOrder")
	await wait_process_frames(3)

	assert_eq(leader_a.get_current_order(), adv_ord, "OPT1-T07: Previous order preserved")
	assert_eq(leader_a.get_order_revision(), rev0, "OPT1-T07: Order revision unchanged")
	assert_eq(task.assigned_unit, leader_a, "OPT1-T07: Task assignment intact")
	assert_null(leader_b.get_current_order(), "OPT1-T07: Zero double-dispatch to idle LeaderB")
	assert_true(tree.is_worker_reserved(leader_a), "OPT1-T07: Effective slot reservation preserved")
	assert_false(board.has_pending_dispatch_lease(task.task_id), "OPT1-T07: Zero orphan DispatchLease")
	assert_eq(disp.get_pending_interruption_classification_count(), 0, "OPT1-T07: Zero orphan pending classification")
	assert_eq(int(rec["assigned_total"]), 0, "OPT1-T07: Zero spurious assignments")
	var snap_wood_1 := Audit.capture(get_tree(), world, region_id, &"wood", inv)
	assert_true(bool(snap_wood_1["ok"]), "OPT1-T07: D0-A04 snapshot ok")
	assert_eq(int(snap_wood_1["total_physical"]), int(snap_wood_0["total_physical"]), "OPT1-T07: D0-A04 wood conservation preserved")
	adv_ord.refuse_in_cancel_stage_2a = false
	adv_ord.on_cancel_attempt = Callable()
	await _teardown_main(ctx)


# ==============================================================================
# OPT1-T08: Slot release preceding order_finished coalesces cleanly with takeover
# ==============================================================================
func test_opt1_t08_slot_release_before_order_finished() -> void:
	var ctx := await _boot_main(0.30)
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var trees := _find_sources_by_resource(main, &"wood")
	var tree := trees[0]

	leader_a.global_position = tree.global_position + Vector3(-1.3, 0.0, 0.0)
	leader_b.global_position = tree.global_position + Vector3(3.5, 0.0, 0.0)
	var reg := board.register_gather_task(tree)
	var task: WorkTask = reg["task"] as WorkTask
	await wait_process_frames(3)
	assert_eq(task.assigned_unit, leader_a, "OPT1-T08: LeaderA initially assigned")

	var rec := _attach_flush_recorder(disp)
	var slot_fired_before_finish := [false]
	var order_finished_yet := [false]
	var on_fin := func(_o: UnitOrder) -> void:
		order_finished_yet[0] = true
	var on_slot := func(_s: ResourceSource) -> void:
		if not bool(order_finished_yet[0]):
			slot_fired_before_finish[0] = true
			disp.request_dispatch()
	leader_a.order_finished.connect(on_fin)
	tree.worker_slot_released.connect(on_slot)

	var mv := MoveOrder.new(leader_a.global_position + Vector3(-2.5, 0.0, 0.0))
	assert_true(leader_a.issue_personal_order(mv), "OPT1-T08: Personal MoveOrder accepted")
	await wait_process_frames(3)

	if leader_a.order_finished.is_connected(on_fin):
		leader_a.order_finished.disconnect(on_fin)
	if tree.worker_slot_released.is_connected(on_slot):
		tree.worker_slot_released.disconnect(on_slot)

	assert_true(bool(slot_fired_before_finish[0]), "OPT1-T08: worker_slot_released fired prior to order_finished")
	assert_eq(task.assigned_unit, leader_b, "OPT1-T08: LeaderB legitimately took over the wood task")
	assert_true(tree.is_worker_reserved(leader_b), "OPT1-T08: LeaderB holds effective reservation")
	assert_eq(int(rec["started"]), 1, "OPT1-T08: Slot release + order_finished + cause_committed coalesced into 1 flush")
	assert_eq(int(rec["assigned_total"]), 1, "OPT1-T08: Zero duplicate assignments")
	assert_eq(disp.get_pending_interruption_classification_count(), 0, "OPT1-T08: Zero pending classifications left")
	await _teardown_main(ctx)


# ==============================================================================
# OPT1-T09: Interruption cause committed after terminal notification (B2-R2 contract)
# ==============================================================================
func test_opt1_t09_interruption_cause_committed_after_terminal_notification() -> void:
	var ctx := await _boot_main(0.30)
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var rocks := _find_sources_by_resource(main, &"stone")
	var bushes := _find_sources_by_resource(main, &"food")

	# Keep LeaderB busy on personal move so only LeaderA is evaluated on rock task.
	leader_b.issue_personal_order(MoveOrder.new(leader_b.global_position + Vector3(4.0, 0.0, 0.0)))
	var reg := board.register_gather_task(rocks[0])
	var task: WorkTask = reg["task"] as WorkTask
	await wait_process_frames(3)
	assert_eq(task.assigned_unit, leader_a)

	var event_seq: Array[String] = []
	var on_fin := func(_o: UnitOrder) -> void:
		event_seq.append("order_finished")
	var on_cause := func(_o: UnitOrder, cause: int) -> void:
		event_seq.append("cause_%d" % cause)
	leader_a.order_finished.connect(on_fin)
	leader_a.order_interruption_cause_committed.connect(on_cause)

	var rec := _attach_flush_recorder(disp)
	# Redirect LeaderA with a productive personal gather order -> PERSONAL_OTHER -> exclusion on rock task.
	var personal_bush := GatherResourceOrder.new(bushes[0], ctx["camp"] as CampStorageZone, ctx["inv"] as SettlementInventory, -1.0, -1.0, true, ctx["region_id"] as StringName)
	assert_true(leader_a.issue_personal_order(personal_bush), "OPT1-T09: Productive personal redirect accepted")
	await wait_process_frames(3)

	if leader_a.order_finished.is_connected(on_fin):
		leader_a.order_finished.disconnect(on_fin)
	if leader_a.order_interruption_cause_committed.is_connected(on_cause):
		leader_a.order_interruption_cause_committed.disconnect(on_cause)

	assert_eq(event_seq, ["order_finished", "cause_%d" % int(UnitOrder.InterruptionCause.PERSONAL_OTHER)], "OPT1-T09: B2-R2 strict two-event ordering preserved")
	assert_true(task.excluded_unit_ids.has(leader_a.get_instance_id()), "OPT1-T09: PERSONAL_OTHER exclusion applied after cause commit")
	assert_eq(disp.get_pending_interruption_classification_count(), 0, "OPT1-T09: Zero pending interruption classifications remaining")
	assert_eq(int(rec["started"]), 1, "OPT1-T09: Two-event interruption coalesced into 1 flush")
	await _teardown_main(ctx)


# ==============================================================================
# OPT1-T10: Teardown with pending deferred callback executes zero flushes cleanly
# ==============================================================================
func test_opt1_t10_teardown_with_pending_deferred_callback() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var rocks := _find_sources_by_resource(main, &"stone")

	var rec := _attach_flush_recorder(disp)
	board.register_gather_task(rocks[0])
	disp.request_dispatch()
	disp.teardown()

	await wait_process_frames(3)
	assert_eq(int(rec["started"]), 0, "OPT1-T10: Pending deferred callback after teardown executes 0 flushes")
	assert_eq(int(rec["assigned_total"]), 0, "OPT1-T10: Zero assignments after teardown")
	assert_false(disp._flush_queued, "OPT1-T10: _flush_queued cleared on teardown")
	await _teardown_main(ctx)


# ==============================================================================
# OPT1-T11: Reconfiguration with stale deferred callback ignores old epoch and dispatches new board
# ==============================================================================
func test_opt1_t11_reconfigure_with_stale_callback_pending() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var old_board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var rocks := _find_sources_by_resource(main, &"stone")
	var bushes := _find_sources_by_resource(main, &"food")

	var rec := _attach_flush_recorder(disp)
	# Epoch E: register task on old_board -> queues deferred callback for epoch E.
	var old_reg := old_board.register_gather_task(rocks[0])
	var old_task: WorkTask = old_reg["task"] as WorkTask

	# Immediately create and configure a brand-new board -> epoch E+1 (stale epoch E callback still in Godot deferred queue!).
	var new_board := CommunityWorkBoard.new()
	new_board.name = "ReplacementBoard"
	main.add_child(new_board)
	new_board.configure(ctx["region_id"] as StringName, main.get_world_3d())
	var new_reg := new_board.register_gather_task(bushes[0])
	var new_task: WorkTask = new_reg["task"] as WorkTask

	disp.configure(
		new_board,
		ctx["cmd"] as CommandController,
		ctx["nav"] as WorldNavigation,
		main.get_node("Units"),
		ctx["camp"] as CampStorageZone,
		ctx["inv"] as SettlementInventory,
		ctx["region_id"] as StringName,
		true,
		""
	)

	await wait_process_frames(3)
	assert_null(old_task.assigned_unit, "OPT1-T11: Stale old_board task was never dispatched")
	assert_not_null(new_task.assigned_unit, "OPT1-T11: Replacement board task legitimately dispatched")
	assert_eq(int(rec["started"]), 1, "OPT1-T11: Stale epoch callback discarded without cancelling or duplicating epoch E+1 flush")
	assert_eq(int(rec["assigned_total"]), 1, "OPT1-T11: Exactly 1 assignment on replacement board")

	disp.teardown()
	new_board.teardown()
	new_board.queue_free()
	await _teardown_main(ctx)


# ==============================================================================
# OPT1-T12: Direct _flush_dispatch() coexisting with already-scheduled deferred callback
# ==============================================================================
func test_opt1_t12_direct_flush_coexisting_with_deferred_callback() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var rocks := _find_sources_by_resource(main, &"stone")
	var bushes := _find_sources_by_resource(main, &"food")

	var rec := _attach_flush_recorder(disp)
	# Part A: Register task (schedules deferred), then synchronously call _flush_dispatch().
	# Deferred callback arriving at frame end must be a no-op (not run a redundant 2nd flush).
	board.register_gather_task(rocks[0])
	disp._flush_dispatch()
	assert_eq(int(rec["started"]), 1, "OPT1-T12A: Direct flush ran synchronously")
	assert_false(disp._flush_queued, "OPT1-T12A: Direct flush consumed _flush_queued")

	await wait_process_frames(3)
	assert_eq(int(rec["started"]), 1, "OPT1-T12A: Stale deferred callback after direct flush did NOT run redundant 2nd flush")
	assert_eq(rec["assigned_per_flush"], [1], "OPT1-T12A: Only the single direct flush executed")

	# Part B: Direct flush followed immediately by a NEW legitimate request BEFORE the already-scheduled deferred runs
	# must still be served by that deferred callback without losing the request!
	_reset_recorder(rec)
	board.register_gather_task(rocks[1])
	disp._flush_dispatch()
	assert_eq(int(rec["started"]), 1)
	assert_eq(int(rec["assigned_total"]), 1)
	# Now free LeaderA and register a new task before waiting process_frame:
	var leader_a: Unit = ctx["leader_a"] as Unit
	leader_a.cancel_current_order(GatherResourceOrder.REASON_COMMUNITY_WORK_CANCELLED)
	board.register_gather_task(bushes[0])
	await wait_process_frames(3)
	assert_eq(int(rec["started"]), 2, "OPT1-T12B: New request after direct flush was served by deferred pass without loss or duplication")
	await _teardown_main(ctx)


# ==============================================================================
# OPT1-T13: D-05 expirations dispatch only productive passes and preserve stone.
# ==============================================================================
func test_opt1_t13_simultaneous_d05_expirations() -> void:
	var ctx := await _boot_main(0.12)
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var inv: SettlementInventory = ctx["inv"] as SettlementInventory
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var world: World3D = main.get_world_3d()
	var region_id: StringName = ctx["region_id"] as StringName
	var rocks := _find_sources_by_resource(main, &"stone")

	var snap_stone_0 := Audit.capture(get_tree(), world, region_id, &"stone", inv)
	var expiration_ticks: Array[int] = []
	for leader: Unit in [leader_a, leader_b]:
		leader.control_mode_changed.connect(func(next: int, previous: int) -> void:
			if previous == UnitControlState.ControlMode.PERSONAL_POST_MOVE_WAIT and next == UnitControlState.ControlMode.COMMUNITY_FREE:
				expiration_ticks.append(Engine.get_physics_frames())
		)
	# Put both founders into PERSONAL_POST_MOVE_WAIT simultaneously via zero-distance personal MoveOrders.
	assert_true(leader_a.issue_personal_order(MoveOrder.new(leader_a.global_position)))
	assert_true(leader_b.issue_personal_order(MoveOrder.new(leader_b.global_position)))
	for _i: int in range(30):
		if (
			leader_a.get_control_mode() == UnitControlState.ControlMode.PERSONAL_POST_MOVE_WAIT
			and leader_b.get_control_mode() == UnitControlState.ControlMode.PERSONAL_POST_MOVE_WAIT
		):
			break
		await wait_physics_frames(1)
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.PERSONAL_POST_MOVE_WAIT)
	assert_eq(leader_b.get_control_mode(), UnitControlState.ControlMode.PERSONAL_POST_MOVE_WAIT)

	board.register_gather_group([rocks[0], rocks[1]])
	await wait_process_frames(2)

	var rec := _attach_flush_recorder(disp)
	# Wait for both D-05 timers (0.12s) to expire naturally.
	for _i: int in range(90):
		if (
			leader_a.get_control_mode() == UnitControlState.ControlMode.COMMUNITY_WORKING
			and leader_b.get_control_mode() == UnitControlState.ControlMode.COMMUNITY_WORKING
		):
			break
		await wait_physics_frames(1)
	await wait_process_frames(3)

	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.COMMUNITY_WORKING, "OPT1-T13: LeaderA returned to community work")
	assert_eq(leader_b.get_control_mode(), UnitControlState.ControlMode.COMMUNITY_WORKING, "OPT1-T13: LeaderB returned to community work")
	assert_eq(int(rec["assigned_total"]), 2, "OPT1-T13: Both workers assigned cleanly")
	assert_true(int(rec["started"]) <= 2, "OPT1-T13: Zero idle follow-up flushes after D-05 expirations (flushes=%d)" % int(rec["started"]))
	assert_eq(expiration_ticks.size(), 2, "OPT1-T13: Both real wait expirations were observed")
	if expiration_ticks.size() == 2 and expiration_ticks[0] == expiration_ticks[1]:
		assert_eq(int(rec["started"]), 1, "OPT1-T13: Expirations on the same physics tick use one pass")
	for cnt_var: Variant in (rec["assigned_per_flush"] as Array):
		assert_true(int(cnt_var) > 0, "OPT1-T13: Every executed flush performed real work (per_flush=%s)" % str(rec["assigned_per_flush"]))
	var snap_stone_1 := Audit.capture(get_tree(), world, region_id, &"stone", inv)
	assert_true(bool(snap_stone_1["ok"]), "OPT1-T13: D0-A04 snapshot ok")
	assert_eq(int(snap_stone_1["total_physical"]), int(snap_stone_0["total_physical"]), "OPT1-T13: D0-A04 stone conservation preserved")
	await _teardown_main(ctx)


# ==============================================================================
# OPT1-T14: Zero polling or dispatch storm in steady state with pending waiting tasks
# ==============================================================================
func test_opt1_t14_zero_polling_or_storm_in_steady_state() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var rocks := _find_sources_by_resource(main, &"stone")
	var bushes := _find_sources_by_resource(main, &"food")

	board.register_gather_group(rocks)
	board.register_gather_group(bushes)
	await wait_process_frames(3)

	assert_false(disp.is_processing(), "OPT1-T14: Dispatcher _process remains disabled")
	assert_false(disp.is_physics_processing(), "OPT1-T14: Dispatcher _physics_process remains disabled")

	var rec := _attach_flush_recorder(disp)
	await wait_process_frames(20)
	assert_eq(int(rec["started"]), 0, "OPT1-T14: Zero flushes triggered during 20 idle/steady-state frames with 6 pending tasks")
	await _teardown_main(ctx)


# ==============================================================================
# OPT1-T15: D2-P01 exact scenario — cancel 6 trees keeping 4 stone & 4 food active
# ==============================================================================
func test_opt1_t15_d2_p01_six_trees_keeping_stone_food_active() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var gi: AutonomousGatherInput = ctx["gi"] as AutonomousGatherInput
	var source_model: SourceSelectionModel = ctx["source_model"] as SourceSelectionModel
	var inv: SettlementInventory = ctx["inv"] as SettlementInventory
	var world: World3D = main.get_world_3d()
	var region_id: StringName = ctx["region_id"] as StringName

	var all_sources := main.get_test_map().get_all_region_resource_sources()
	assert_eq(all_sources.size(), 14, "OPT1-T15: Map has 14 sources (6 wood, 4 stone, 4 food)")

	var snap_wood_0 := Audit.capture(get_tree(), world, region_id, &"wood", inv)
	var snap_stone_0 := Audit.capture(get_tree(), world, region_id, &"stone", inv)
	var snap_food_0 := Audit.capture(get_tree(), world, region_id, &"food", inv)

	source_model.add_sources(all_sources)
	for res_id: StringName in [&"wood", &"stone", &"food"]:
		var auth_res := gi.authorize_selected_category(res_id)
		assert_true(bool(auth_res["ok"]), "OPT1-T15: Authorized category %s" % String(res_id))
	await wait_process_frames(4)
	assert_eq(board.get_active_tasks().size(), 14, "OPT1-T15: 14 active tasks prior to cancel")

	var rec := _attach_flush_recorder(disp)
	var req_before: int = disp.get_dispatch_request_count()
	var sched_before: int = disp.get_deferred_flush_schedule_count()
	var cancel_res := gi.cancel_selected_category(&"wood")
	assert_true(bool(cancel_res["ok"]), "OPT1-T15: Wood cancel succeeded")
	assert_eq(int(cancel_res["cancelled_count"]), 6, "OPT1-T15: Exactly 6 wood tasks cancelled")
	assert_eq(int(rec["started"]), 0, "OPT1-T15: Zero flush executed synchronously during cancel")

	await wait_process_frames(4)
	assert_true(disp.get_dispatch_request_count() - req_before >= 7, "OPT1-T15: Multiple signals requested dispatch during batch cancel")
	assert_eq(disp.get_deferred_flush_schedule_count() - sched_before, 1, "OPT1-T15: All batch signals coalesced into exactly 1 scheduled deferred callback")
	assert_eq(int(rec["started"]), 1, "OPT1-T15: Exactly 1 coalesced flush executed (eliminating redundant flushes 2 and 3)")
	assert_eq(int(rec["finished"]), 1, "OPT1-T15: Balanced dispatch_batch_finished == 1")
	assert_eq(int(rec["assigned_total"]), 2, "OPT1-T15: Both founders reassigned to remaining stone tasks")
	assert_eq(rec["assigned_per_flush"], [2], "OPT1-T15: Zero empty follow-up flushes")
	assert_eq(board.get_active_tasks().size(), 8, "OPT1-T15: 4 stone + 4 food tasks preserved")
	assert_eq(source_model.get_selected_sources().size(), 14, "OPT1-T15: Source selection preserved")
	assert_eq(disp.get_pending_interruption_classification_count(), 0, "OPT1-T15: Zero orphan pending classifications")

	var assigned_after: int = 0
	for t: WorkTask in board.get_active_tasks():
		assert_true(t.resource_id == &"stone" or t.resource_id == &"food", "OPT1-T15: No wood task resurrected")
		assert_false(board.has_pending_dispatch_lease(t.task_id), "OPT1-T15: Zero orphan DispatchLease")
		if t.assigned_unit != null:
			assigned_after += 1
			assert_eq(t.resource_id, &"stone", "OPT1-T15: FIFO preserved (stone dispatched before food)")
	assert_eq(assigned_after, 2, "OPT1-T15: Exactly 2 stone tasks IN_PROGRESS")

	# Verify regional conservation D0-A04 across all 3 resources.
	var snap_wood_1 := Audit.capture(get_tree(), world, region_id, &"wood", inv)
	var snap_stone_1 := Audit.capture(get_tree(), world, region_id, &"stone", inv)
	var snap_food_1 := Audit.capture(get_tree(), world, region_id, &"food", inv)
	assert_true(bool(snap_wood_1["ok"]) and bool(snap_stone_1["ok"]) and bool(snap_food_1["ok"]), "OPT1-T15: D0-A04 snapshots ok")
	assert_eq(int(snap_wood_1["total_physical"]), int(snap_wood_0["total_physical"]), "OPT1-T15: D0-A04 wood")
	assert_eq(int(snap_stone_1["total_physical"]), int(snap_stone_0["total_physical"]), "OPT1-T15: D0-A04 stone")
	assert_eq(int(snap_food_1["total_physical"]), int(snap_food_0["total_physical"]), "OPT1-T15: D0-A04 food")
	await _teardown_main(ctx)
