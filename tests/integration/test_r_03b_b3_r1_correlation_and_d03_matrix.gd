extends TestCase
## Integration tests for R-03B B3-R1 (B3-A01 + B3-A02 D03 Matrix):
## - Part B (B3-A01): A01-R01..A01-R07 reentrant event correlation & successor protection
##   (including Path 1 worker_slot_released flush & Path 2 Stage 4 control_mode_changed flush + defensive guard)
## - Part C (B3-A02): Missing D03 matrix scenarios D03-02, D03-03, D03-04, D03-07, D03-08
##   complementing D03-01, D03-05, D03-06, D03-09, D03-10 in test_r_03b_b3_q05_return_and_event_correlation.gd.

const MAIN_SCENE: PackedScene = preload("res://src/main/main.tscn")
const UNIT_SCENE: PackedScene = preload("res://src/units/unit.tscn")
const Audit := preload("res://tests/framework/regional_conservation_audit.gd")


class RefusingCancelGatherOrderB3R1 extends GatherResourceOrder:
	var block_cancel: bool = false

	func can_cancel_now() -> bool:
		return not block_cancel

	func cancel(movement: UnitMovement, reason: String = REASON_CANCELLED) -> void:
		if block_cancel:
			_release_source_reservation()
			return
		super.cancel(movement, reason)


func before_each() -> void:
	Engine.physics_ticks_per_second = 120
	Engine.time_scale = 1.0


func after_each() -> void:
	Engine.physics_ticks_per_second = 60
	Engine.time_scale = 1.0


func _boot_main(wait_sec: float = 0.14) -> Dictionary:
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
	var hud_actions: CommunitySelectionActionsHud = main.get_node_or_null("UiLayer/CommunitySelectionActionsHud") as CommunitySelectionActionsHud
	return {
		"vp": vp,
		"main": main,
		"nav": nav,
		"board": main.get_community_work_board(),
		"dispatcher": main.get_community_task_dispatcher(),
		"cmd": main.get_command_controller(),
		"sel": main.get_selection_manager(),
		"gi": gi,
		"source_model": gi.get_source_selection_model() if gi != null else null,
		"actions_hud": hud_actions,
		"inv": main.get_settlement_inventory(),
		"camp": main.get_camp_storage_zone(),
		"cm": main.get_construction_manager(),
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
		if vp.get_parent() != null:
			vp.get_parent().remove_child(vp)
		vp.queue_free()
	await wait_process_frames(2)


func _find_source(main: MainScene, sid: StringName) -> ResourceSource:
	for s: ResourceSource in main.get_test_map().get_resource_sources():
		if s.get_source_id() == sid:
			return s
	return null


func _until(predicate: Callable, max_frames: int = 1200) -> bool:
	for _i: int in range(max_frames):
		if predicate.call():
			return true
		await wait_physics_frames(1)
	return predicate.call()


func _count_tasks_for_source(board: CommunityWorkBoard, src: ResourceSource, active_only: bool = true) -> int:
	var count: int = 0
	var list: Array[WorkTask] = board.get_active_tasks() if active_only else board.get_all_tasks()
	for t: WorkTask in list:
		if t != null and t.source == src:
			count += 1
	return count


# ==============================================================================
# PART B — B3-A01: A01-R01..A01-R07 Reentrant Correlation & Successor Protection
# ==============================================================================
func test_b3_a01_r01_to_r05_reentrant_flush_and_successor_protection() -> void:
	var ctx := await _boot_main(0.15)
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var inv: SettlementInventory = ctx["inv"] as SettlementInventory
	var camp: CampStorageZone = ctx["camp"] as CampStorageZone
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var region_id: StringName = ctx["region_id"] as StringName
	var rock: ResourceSource = _find_source(main, &"stone_rock_01")
	var bush: ResourceSource = _find_source(main, &"food_bush_01")
	var tree: ResourceSource = _find_source(main, &"wood_tree_01")
	var uid_a: int = leader_a.get_instance_id()

	leader_b.personal_post_move_wait_sec = 5.0
	assert_true(leader_b.issue_personal_order(MoveOrder.new(leader_b.global_position)))

	# --- A01-R01a (PERSONAL_OTHER + worker_slot_released flush) ---
	leader_a.global_position = rock.global_position + Vector3(-1.8, 0.0, 0.0)
	var reg1 := board.register_gather_task(rock)
	var task1: WorkTask = reg1["task"] as WorkTask
	disp._flush_dispatch()
	var comm1: UnitOrder = leader_a.get_current_order()
	var rev1: int = leader_a.get_order_revision()
	assert_not_null(comm1)

	var slot_flushed_a := [false]
	var cb_slot_a := func(_s: ResourceSource) -> void:
		if not slot_flushed_a[0]:
			slot_flushed_a[0] = true
			disp._flush_dispatch()
	rock.worker_slot_released.connect(cb_slot_a)
	var p_bush := GatherResourceOrder.new(bush, camp, inv, -1.0, -1.0, true, region_id)
	assert_true(leader_a.issue_personal_order(p_bush))
	rock.worker_slot_released.disconnect(cb_slot_a)

	assert_true(slot_flushed_a[0], "A01-R01a: worker_slot_released callback executed flush")
	assert_eq(comm1.get_interruption_cause(), UnitOrder.InterruptionCause.PERSONAL_OTHER)
	assert_gt(leader_a.get_order_revision(), rev1)
	assert_true(task1.excluded_unit_ids.has(uid_a), "A01-R01a: PERSONAL_OTHER exclusion MUST NOT be lost by slot-release flush")
	assert_eq(leader_a.get_current_order(), p_bush, "A01-R01a: personal successor preserved")
	assert_eq(disp.get_pending_interruption_classification_count(), 0)
	leader_a.cancel_current_order()
	disp.cancel_tasks_for_sources([rock], &"stone")

	# --- A01-R01b (PERSONAL_MOVE + worker_slot_released flush + another worker leader_b takes over cleanly) ---
	leader_b.cancel_current_order()
	leader_b.global_position = tree.global_position + Vector3(1.8, 0.0, 0.0)
	leader_a.global_position = tree.global_position + Vector3(-1.8, 0.0, 0.0)
	var reg1b := board.register_gather_task(tree)
	var task1b: WorkTask = reg1b["task"] as WorkTask
	# Make leader_a strictly closer so leader_a takes task1b first
	leader_b.global_position = tree.global_position + Vector3(4.0, 0.0, 0.0)
	disp._flush_dispatch()
	assert_eq(task1b.assigned_unit, leader_a)
	var orig_auth_1b := task1b.tree_cut_authorization
	var comm1b: UnitOrder = leader_a.get_current_order()

	var slot_flushed_b := [false]
	var cb_slot_b := func(_s: ResourceSource) -> void:
		if not slot_flushed_b[0]:
			slot_flushed_b[0] = true
			disp._flush_dispatch()
	tree.worker_slot_released.connect(cb_slot_b)
	assert_true(leader_a.issue_personal_order(MoveOrder.new(leader_a.global_position)))
	tree.worker_slot_released.disconnect(cb_slot_b)
	disp._flush_dispatch()

	assert_true(slot_flushed_b[0])
	assert_eq(comm1b.get_interruption_cause(), UnitOrder.InterruptionCause.PERSONAL_MOVE)
	assert_false(task1b.excluded_unit_ids.has(uid_a), "A01-R01b: PERSONAL_MOVE keeps excluded_unit_ids clean")
	assert_eq(task1b.tree_cut_authorization, orig_auth_1b, "A01-R01b: CutAuthorization preserved")
	assert_eq(task1b.assigned_unit, leader_b, "A01-R01b: leader_b takes over cleanly after cancel completes")
	assert_eq(disp.get_pending_interruption_classification_count(), 0)
	disp.cancel_tasks_for_sources([tree], &"wood")
	leader_a.cancel_current_order()

	# --- A01-R02 + A01-R05 (task_updated flush during pending cause + leader_b takeover, then Stage 3 cause arrival) ---
	# Plus Path 2 Stage 4 sync-failure control_mode_changed flush protection!
	leader_b.global_position = rock.global_position + Vector3(3.5, 0.0, 0.0)
	leader_a.global_position = rock.global_position + Vector3(-1.5, 0.0, 0.0)
	var reg2 := board.register_gather_task(rock)
	var task2: WorkTask = reg2["task"] as WorkTask
	disp._flush_dispatch()
	assert_eq(task2.assigned_unit, leader_a)
	var comm2: UnitOrder = leader_a.get_current_order()

	var b_order_during_cb := [null]
	var b_rev_during_cb := [-1]
	var task_upd_flushed := [false]
	var cb_upd2 := func(t: WorkTask) -> void:
		if t == task2 and not task_upd_flushed[0] and t.state == WorkTask.State.PENDING_WORKERS and t.assigned_unit == null:
			task_upd_flushed[0] = true
			assert_eq(disp.get_pending_interruption_classification_count(), 1, "A01-R02: cause pending during task_updated")
			disp._flush_dispatch()
			# Unrelated idle leader_b MAY legitimately take task2 during pending classification (A01-R05)!
			b_order_during_cb[0] = task2.assigned_order
			b_rev_during_cb[0] = task2.assigned_order_revision
	board.task_updated.connect(cb_upd2)
	var p_bush2 := GatherResourceOrder.new(bush, camp, inv, -1.0, -1.0, true, region_id)
	assert_true(leader_a.issue_personal_order(p_bush2))
	board.task_updated.disconnect(cb_upd2)

	assert_true(task_upd_flushed[0])
	assert_eq(comm2.get_interruption_cause(), UnitOrder.InterruptionCause.PERSONAL_OTHER)
	assert_true(task2.excluded_unit_ids.has(uid_a), "A01-R02/R05: old worker excluded after Stage 3 commit")
	assert_eq(task2.assigned_unit, leader_b, "A01-R05: leader_b assignment preserved intact after old cause commits")
	assert_eq(task2.assigned_order, b_order_during_cb[0], "A01-R05: leader_b order untouched by old classification")
	assert_eq(task2.assigned_order_revision, int(b_rev_during_cb[0]), "A01-R05: leader_b revision untouched")
	assert_true(leader_b.get_current_order().is_active())
	assert_eq(disp.get_pending_interruption_classification_count(), 0)
	leader_a.cancel_current_order()
	disp.cancel_tasks_for_sources([rock], &"stone")

	# Path 2 verification: sync GatherResourceOrder failure emits control_mode_changed(COMMUNITY_FREE) BEFORE
	# order_interruption_cause_committed -> listener flushes dispatcher -> MUST NOT re-dispatch leader_a!
	leader_b.personal_post_move_wait_sec = 5.0
	leader_b.issue_personal_order(MoveOrder.new(leader_b.global_position))
	leader_a.personal_post_move_wait_sec = 0.0
	var reg2b := board.register_gather_task(rock)
	var task2b: WorkTask = reg2b["task"] as WorkTask
	disp._flush_dispatch()
	var flushed_in_mode2b := [false]
	var mode_cb2b := func(nm: UnitControlState.ControlMode, _pm: UnitControlState.ControlMode) -> void:
		if nm == UnitControlState.ControlMode.COMMUNITY_FREE and not flushed_in_mode2b[0]:
			flushed_in_mode2b[0] = true
			disp._flush_dispatch()
	leader_a.control_mode_changed.connect(mode_cb2b)
	var bad_source := ResourceSource.new()
	assert_false(leader_a.issue_personal_order(GatherResourceOrder.new(bad_source, camp, inv, -1.0, -1.0, true, region_id)))
	leader_a.control_mode_changed.disconnect(mode_cb2b)
	bad_source.free()
	assert_true(flushed_in_mode2b[0])
	assert_true(task2b.excluded_unit_ids.has(uid_a), "A01-D2: PERSONAL_OTHER exclusion resolved even during Stage 4 control_mode_changed flush")
	assert_null(task2b.assigned_unit, "A01-D2: excluded leader_a MUST NOT be re-dispatched before/during cause arrival")
	assert_null(leader_a.get_current_order())
	assert_eq(disp.get_pending_interruption_classification_count(), 0)
	disp.cancel_tasks_for_sources([rock], &"stone")

	# --- A01-R03 + A01-R04: MoveOrder preempted by PERSONAL_OTHER (R03) and late Check Point 2 rejection (R04) ---
	var reg3 := board.register_gather_task(rock)
	var task3: WorkTask = reg3["task"] as WorkTask
	disp._flush_dispatch()
	var succ_bush3 := GatherResourceOrder.new(bush, camp, inv, -1.0, -1.0, true, region_id)
	var r03_fired := [false]
	var cb_r03 := func(_s: ResourceSource) -> void:
		if not r03_fired[0]:
			r03_fired[0] = true
			disp._flush_dispatch()
			leader_a.issue_personal_order(succ_bush3)
	rock.worker_slot_released.connect(cb_r03)
	assert_false(leader_a.issue_personal_order(MoveOrder.new(Vector3(4.0, 0.0, 4.0))))
	rock.worker_slot_released.disconnect(cb_r03)
	assert_true(task3.excluded_unit_ids.has(uid_a), "A01-R03: committed PERSONAL_OTHER excludes despite preempted MoveOrder + reentrant flush")
	leader_a.cancel_current_order()
	disp.cancel_tasks_for_sources([rock], &"stone")

	# A01-R04: Check Point 2 rejection of MoveOrder -> ADMIN_CANCEL -> excluded, zero D-05 wait
	leader_a.personal_post_move_wait_sec = 0.5
	var reg4 := board.register_gather_task(rock)
	var task4: WorkTask = reg4["task"] as WorkTask
	disp._flush_dispatch()
	var comm4: UnitOrder = leader_a.get_current_order()
	var cp2_locked := [false]
	var cb_r04 := func(o: UnitOrder) -> void:
		if o == comm4 and not cp2_locked[0]:
			cp2_locked[0] = true
			leader_a.get_carry_load()._coordinator_transaction_locked = true
	leader_a.order_finished.connect(cb_r04)
	assert_false(leader_a.issue_personal_order(MoveOrder.new(leader_a.global_position)))
	leader_a.order_finished.disconnect(cb_r04)
	leader_a.get_carry_load()._coordinator_transaction_locked = false
	assert_eq(comm4.get_interruption_cause(), UnitOrder.InterruptionCause.ADMIN_CANCEL)
	assert_true(task4.excluded_unit_ids.has(uid_a), "A01-R04: late Check Point 2 rejection excludes via ADMIN_CANCEL")
	assert_false(leader_a.is_personal_wait_timer_active(), "A01-R04: unadmitted MoveOrder never triggers D-05")
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.COMMUNITY_FREE)
	disp.cancel_tasks_for_sources([rock], &"stone")

	# Defensive test (explicitly identified): Stage 2A cancel refusal while worker_slot_released flushes ->
	# assignment MUST remain intact without double assignment! (Direct synthetic order subclass test.)
	var reg_def := board.register_gather_task(rock)
	var task_def: WorkTask = reg_def["task"] as WorkTask
	var refuse_ord := RefusingCancelGatherOrderB3R1.new(rock, camp, inv, -1.0, -1.0, true, region_id)
	refuse_ord.block_cancel = true
	task_def.assigned_unit = leader_a
	task_def.assigned_order = refuse_ord
	task_def.assigned_order_revision = leader_a.get_order_revision()
	task_def.state = WorkTask.State.IN_PROGRESS
	leader_a._current_order = refuse_ord
	leader_a._cancelling_order = refuse_ord
	disp._flush_dispatch()
	assert_eq(task_def.assigned_unit, leader_a, "Defensive Stage 2A: cancelling assignment NOT prematurely cleared")
	leader_a._cancelling_order = null
	leader_a._current_order = null
	refuse_ord.block_cancel = false
	task_def.clear_assignment()
	task_def.state = WorkTask.State.PENDING_WORKERS
	disp.cancel_tasks_for_sources([rock], &"stone")

	# Defensive test: _evaluate_unassigned_task with unresolved pending classification prevents false BLOCKED_REAUTHORIZATION.
	var reg_def2 := board.register_gather_task(rock)
	var task_def2: WorkTask = reg_def2["task"] as WorkTask
	task_def2.excluded_unit_ids[leader_b.get_instance_id()] = true
	var dummy_ord := MoveOrder.new(Vector3.ZERO)
	disp._pending_interruption_classifications[dummy_ord.get_instance_id()] = {
		"order_ref": weakref(dummy_ord),
		"uid": uid_a,
		"task": task_def2,
		"board": board,
		"config_epoch": disp._config_epoch,
		"authorization": null,
		"task_auth_epoch": task_def2.authorization_epoch,
		"failure_reason": UnitOrder.REASON_REPLACED,
	}
	disp._evaluate_unassigned_task(task_def2)
	assert_eq(task_def2.state, WorkTask.State.PENDING_WORKERS, "Defensive: pending classification prevents false BLOCKED_REAUTHORIZATION")
	disp._pending_interruption_classifications.clear()
	disp.cancel_tasks_for_sources([rock], &"stone")

	await _teardown_main(ctx)


func test_b3_a01_r06_r07_generation_epoch_across_wood_stone_food_teardown_and_reconfig() -> void:
	var ctx := await _boot_main(0.20)
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var inv: SettlementInventory = ctx["inv"] as SettlementInventory
	var camp: CampStorageZone = ctx["camp"] as CampStorageZone
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var region_id: StringName = ctx["region_id"] as StringName
	var tree: ResourceSource = _find_source(main, &"wood_tree_01")
	var rock: ResourceSource = _find_source(main, &"stone_rock_01")
	var bush: ResourceSource = _find_source(main, &"food_bush_01")
	var uid_a: int = leader_a.get_instance_id()

	leader_b.personal_post_move_wait_sec = 5.0
	leader_b.issue_personal_order(MoveOrder.new(leader_b.global_position))

	# --- A01-R06 across WOOD (has CutAuthorization), STONE (null CutAuthorization), and FOOD (null CutAuthorization) ---
	for src: ResourceSource in [tree, rock, bush]:
		leader_a.global_position = src.global_position + Vector3(-1.8, 0.0, 0.0)
		var reg := board.register_gather_task(src)
		var task: WorkTask = reg["task"] as WorkTask
		disp._flush_dispatch()
		var comm_ord: UnitOrder = leader_a.get_current_order()
		var epoch_before: int = task.authorization_epoch
		var auth_before := task.tree_cut_authorization

		# Simulate pending correlation, then block + reauthorize BEFORE late signal arrives:
		var blocked_and_reauth := [false]
		var late_order_ref := [comm_ord]
		var cb_mid := func(o: UnitOrder) -> void:
			if o == comm_ord and not blocked_and_reauth[0]:
				blocked_and_reauth[0] = true
				# Force task into PENDING -> BLOCKED -> reauthorized right after dispatcher recorded pending correlation!
				board.block_for_reauthorization(task)
				assert_true(task.is_blocked_reauthorization())
				var r_res := board.reauthorize_gather_task(task)
				assert_true(bool(r_res.get("ok", false)))
		leader_a.order_finished.connect(cb_mid)
		assert_true(leader_a.issue_personal_order(GatherResourceOrder.new(bush if src != bush else rock, camp, inv, -1.0, -1.0, true, region_id)))
		leader_a.order_finished.disconnect(cb_mid)

		assert_true(blocked_and_reauth[0])
		assert_gt(task.authorization_epoch, epoch_before, "A01-R06: authorization_epoch incremented for %s" % String(src.source_id))
		if src == tree:
			assert_ne(task.tree_cut_authorization, auth_before)
		assert_false(task.excluded_unit_ids.has(uid_a), "A01-R06: old interruption MUST NOT re-exclude after reauthorization on %s" % String(src.source_id))
		assert_eq(disp.get_pending_interruption_classification_count(), 0)
		# Even replaying committed cause on old order after reauthorization is a strict no-op:
		disp._on_unit_order_interruption_cause_committed(late_order_ref[0], UnitOrder.InterruptionCause.PERSONAL_OTHER, uid_a)
		assert_false(task.excluded_unit_ids.has(uid_a))
		leader_a.cancel_current_order()
		disp.cancel_tasks_for_sources([src], src.get_resource_id())

	# --- A01-R07: Board swap + reconfigure (_config_epoch increment) during pending correlation ---
	var reg7 := board.register_gather_task(rock)
	var task7: WorkTask = reg7["task"] as WorkTask
	disp._flush_dispatch()
	var comm7: UnitOrder = leader_a.get_current_order()
	var board_new := CommunityWorkBoard.new()
	main.add_child(board_new)
	board_new.configure(region_id, main.get_world_3d())
	var reg7_new := board_new.register_gather_task(rock)
	var task7_new: WorkTask = reg7_new["task"] as WorkTask

	var epoch_before_reconfig: int = disp._config_epoch
	var reconfigured_in_cb := [false]
	var cb_reconf := func(o: UnitOrder) -> void:
		if o == comm7 and not reconfigured_in_cb[0]:
			reconfigured_in_cb[0] = true
			disp.configure(
				board_new, ctx["cmd"] as CommandController, ctx["nav"] as WorldNavigation,
				main.get_node("Units"), camp, inv, region_id, true, ""
			)
	leader_a.order_finished.connect(cb_reconf)
	assert_true(leader_a.issue_personal_order(GatherResourceOrder.new(bush, camp, inv, -1.0, -1.0, true, region_id)))
	leader_a.order_finished.disconnect(cb_reconf)

	assert_true(reconfigured_in_cb[0])
	assert_gt(disp._config_epoch, epoch_before_reconfig, "A01-R07: _config_epoch incremented")
	assert_false(task7.excluded_unit_ids.has(uid_a), "A01-R07: old board task untouched after reconfigure")
	assert_false(task7_new.excluded_unit_ids.has(uid_a), "A01-R07: new board task never polluted by old context")
	assert_eq(disp.get_pending_interruption_classification_count(), 0)
	disp._on_unit_order_interruption_cause_committed(comm7, UnitOrder.InterruptionCause.PERSONAL_OTHER, uid_a)
	assert_false(task7_new.excluded_unit_ids.has(uid_a), "A01-R07: late event from previous epoch ignored")

	leader_a.cancel_current_order()
	disp.cancel_tasks_for_sources([rock], &"stone")
	await _teardown_main(ctx)


# ==============================================================================
# PART C — B3-A02: Remaining D03 Matrix Scenarios (D03-02, 03, 04, 07, 08)
# ==============================================================================
func test_b3_a02_d03_02_other_task_preferred_by_normal_fifo_and_distance() -> void:
	var ctx := await _boot_main(0.10)
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var tree1: ResourceSource = _find_source(main, &"wood_tree_01")
	var rock1: ResourceSource = _find_source(main, &"stone_rock_01")

	leader_b.personal_post_move_wait_sec = 5.0
	leader_b.issue_personal_order(MoveOrder.new(leader_b.global_position))

	# 1. Register Group 1 (tree1) and dispatch leader_a to it.
	leader_a.global_position = tree1.global_position + Vector3(-1.8, 0.0, 0.0)
	var reg_old := board.register_gather_task(tree1)
	var task_old: WorkTask = reg_old["task"] as WorkTask
	disp._flush_dispatch()
	assert_eq(task_old.assigned_unit, leader_a)

	# 2. Interrupt with MoveOrder -> moves near rock1 (making rock1 blocked/busy? No: put tree1 worker_slot occupied by Worker3 OR
	# register Group 1 task_new CLOSER in same group or make task_old temporarily full during wait, so normal dispatch picks task_new!).
	# Let's use same group_id (FIFO equal!) and place rock1/tree2 much closer to leader_a's arrival spot!
	var tree2: ResourceSource = _find_source(main, &"wood_tree_02")
	var gid: int = task_old.group_id
	var reg_new := board.register_gather_task(tree2, gid)
	var task_new: WorkTask = reg_new["task"] as WorkTask

	var dest_near_tree2 := tree2.global_position + Vector3(-1.8, 0.0, 0.0)
	# Ensure nav arrival at dest_near_tree2 cleanly enters PERSONAL_POST_MOVE_WAIT
	leader_a.global_position = dest_near_tree2
	assert_true(leader_a.issue_personal_order(MoveOrder.new(dest_near_tree2)))
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.PERSONAL_POST_MOVE_WAIT)

	# Wait for D-05 to expire naturally -> leader_a must choose tree2 (strictly closer in same FIFO group), zero artificial stickiness to tree1!
	await get_tree().create_timer(0.18).timeout
	await wait_process_frames(3)
	await wait_physics_frames(1)
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.COMMUNITY_WORKING)
	assert_eq(task_new.assigned_unit, leader_a, "D03-02: normal distance/FIFO chooses closer tree2 without artificial priority for old tree1")
	assert_null(task_old.assigned_unit, "D03-02: old task stays pending without forcing reattachment")
	assert_eq(_count_tasks_for_source(board, tree1), 1, "D03-02/08: no task duplication on tree1")
	assert_eq(_count_tasks_for_source(board, tree2), 1, "D03-02/08: no task duplication on tree2")

	disp.cancel_tasks_for_sources([tree1, tree2], &"wood")
	assert_not_null(rock1)
	await _teardown_main(ctx)


func test_b3_a02_d03_03_another_worker_takes_over_during_wait_preserved() -> void:
	var ctx := await _boot_main(0.12)
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var tree1: ResourceSource = _find_source(main, &"wood_tree_01")
	var rock1: ResourceSource = _find_source(main, &"stone_rock_01")

	# 1. LeaderA takes tree1 while LeaderB is temporarily in MoveOrder wait.
	leader_b.personal_post_move_wait_sec = 5.0
	leader_b.issue_personal_order(MoveOrder.new(leader_b.global_position))
	leader_a.global_position = tree1.global_position + Vector3(-1.8, 0.0, 0.0)
	var reg_tree := board.register_gather_task(tree1)
	var task_tree: WorkTask = reg_tree["task"] as WorkTask
	disp._flush_dispatch()
	assert_eq(task_tree.assigned_unit, leader_a)
	var auth_tree := task_tree.tree_cut_authorization

	# 2. LeaderA receives personal MoveOrder -> enters D-05 wait.
	assert_true(leader_a.issue_personal_order(MoveOrder.new(leader_a.global_position)))
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.PERSONAL_POST_MOVE_WAIT)

	# 3. LeaderB becomes free during LeaderA's D-05 wait and legitimately assumes tree1!
	leader_b.global_position = tree1.global_position + Vector3(1.8, 0.0, 0.0)
	leader_b.cancel_current_order()
	await wait_process_frames(3)
	await wait_physics_frames(1)
	assert_eq(task_tree.assigned_unit, leader_b, "D03-03: LeaderB legitimately assumed tree1 during LeaderA wait")
	var b_order: UnitOrder = task_tree.assigned_order
	var b_rev: int = task_tree.assigned_order_revision
	assert_not_null(b_order)
	assert_true(b_order.is_active())

	# Register another available task (rock1) so LeaderA can take rock1 when D-05 expires.
	var reg_rock := board.register_gather_task(rock1)
	var task_rock: WorkTask = reg_rock["task"] as WorkTask
	# LeaderA still waiting, so rock1 stays pending for now? No, both tree1 and rock1 exist; LeaderB is already busy on tree1!
	assert_null(task_rock.assigned_unit)

	# 4. LeaderA's D-05 expires -> MUST NOT hijack tree1 from LeaderB; LeaderA takes rock1!
	await get_tree().create_timer(0.20).timeout
	await wait_process_frames(3)
	await wait_physics_frames(1)
	assert_eq(task_tree.assigned_unit, leader_b, "D03-03: LeaderB assignment preserved")
	assert_eq(task_tree.assigned_order, b_order, "D03-03: LeaderB order not cancelled or hijacked")
	assert_eq(task_tree.assigned_order_revision, b_rev, "D03-03: LeaderB revision coherent")
	assert_eq(task_tree.tree_cut_authorization, auth_tree, "D03-03/10: CutAuthorization preserved")
	assert_eq(task_rock.assigned_unit, leader_a, "D03-03: LeaderA takes another eligible task after wait expires")
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.COMMUNITY_WORKING)

	disp.cancel_tasks_for_sources([tree1, rock1], &"wood")
	disp.cancel_tasks_for_sources([rock1], &"stone")
	await _teardown_main(ctx)


func test_b3_a02_d03_04_source_depletes_during_wait_no_return_and_conservation() -> void:
	var ctx := await _boot_main(4.0)
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var inv: SettlementInventory = ctx["inv"] as SettlementInventory
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var world: World3D = main.get_world_3d()
	var region_id: StringName = ctx["region_id"] as StringName
	var bush: ResourceSource = _find_source(main, &"food_bush_01")

	# Configure bush with 2 food units and ultra-fast cycle so LeaderB depletes it cleanly during LeaderA's 4.0 s wait!
	bush.configure(bush.source_id, bush.get_definition(), 2, 2, 1)
	bush.set_gather_cycle_timings(0.02, 0.0)
	var snap_food_0 := Audit.capture(get_tree(), world, region_id, &"food", inv)

	# Keep LeaderB busy briefly so LeaderA takes bush first.
	leader_b.personal_post_move_wait_sec = 5.0
	leader_b.issue_personal_order(MoveOrder.new(leader_b.global_position))
	leader_a.global_position = bush.global_position + Vector3(-1.5, 0.0, 0.0)
	var reg := board.register_gather_task(bush)
	var task: WorkTask = reg["task"] as WorkTask
	disp._flush_dispatch()
	assert_eq(task.assigned_unit, leader_a)

	# Interrupt LeaderA -> enters 4.0 s D-05 wait (accelerated via Engine.time_scale = 3.0 below)!
	assert_true(leader_a.issue_personal_order(MoveOrder.new(leader_a.global_position)))
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.PERSONAL_POST_MOVE_WAIT)

	# Free LeaderB near bush -> LeaderB gathers & physically depletes bush to COMPLETED during LeaderA's D-05 wait!
	leader_b.global_position = bush.global_position + Vector3(1.5, 0.0, 0.0)
	leader_b.cancel_current_order()
	Engine.time_scale = 3.0
	assert_true(await _until(func() -> bool: return bush.is_depleted() and task.state == WorkTask.State.COMPLETED, 1800), "D03-04: LeaderB depletes bush to COMPLETED during LeaderA wait")
	Engine.time_scale = 1.0
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.PERSONAL_POST_MOVE_WAIT, "D03-04: LeaderA still in D-05 when depletion completes")

	# Wait for LeaderA's D-05 (accelerated cleanly) to expire naturally -> MUST stay COMMUNITY_FREE idle with ZERO return/recreation!
	Engine.time_scale = 3.0
	assert_true(await _until(func() -> bool: return leader_a.get_control_mode() == UnitControlState.ControlMode.COMMUNITY_FREE, 1200), "D03-04: D-05 expires -> COMMUNITY_FREE")
	Engine.time_scale = 1.0
	await wait_process_frames(3)
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.COMMUNITY_FREE, "D03-04: D-05 expires -> COMMUNITY_FREE")
	assert_null(leader_a.get_current_order(), "D03-04: no return to depleted source")
	assert_null(board.get_active_task_for_source(bush), "D03-04: no task recreated on depleted source")
	assert_eq(task.state, WorkTask.State.COMPLETED, "D03-04: task remains COMPLETED (distinct from CANCELLED)")

	# Wait until LeaderB delivers food so conservation boundary is stable
	Engine.time_scale = 3.0
	assert_true(await _until(func() -> bool: return leader_b.get_current_order() == null, 1800))
	Engine.time_scale = 1.0
	var snap_food_1 := Audit.capture(get_tree(), world, region_id, &"food", inv)
	assert_true(bool(Audit.verify_conservation(snap_food_0, snap_food_1).get("ok", false)), "D03-04/E02: regional food conservation exact")

	await _teardown_main(ctx)


func test_b3_a02_d03_07_and_08_explicit_reauth_during_wait_and_non_duplication() -> void:
	var ctx := await _boot_main(0.18)
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var gi: AutonomousGatherInput = ctx["gi"] as AutonomousGatherInput
	var model: SourceSelectionModel = ctx["source_model"] as SourceSelectionModel
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var tree1: ResourceSource = _find_source(main, &"wood_tree_01")

	# 1. Authorize tree1 via real AutonomousGatherInput path and drive to BLOCKED_REAUTHORIZATION via admin cancel.
	model.select_single(tree1)
	var auth_res := gi.authorize_selected_category(&"wood")
	assert_true(bool(auth_res.get("ok", false)))
	await wait_process_frames(2)
	var task: WorkTask = board.get_active_task_for_source(tree1)
	assert_not_null(task)
	var orig_task_id: int = task.task_id
	var orig_group_id: int = task.group_id
	for _idx: int in range(2):
		if task.is_blocked_reauthorization():
			break
		if task.assigned_unit != null:
			task.assigned_unit.cancel_current_order(UnitOrder.REASON_CANCELLED)
			await wait_process_frames(3)
	assert_true(task.is_blocked_reauthorization(), "D03-07: task legitimately BLOCKED_REAUTHORIZATION")

	# Keep LeaderB busy so only LeaderA is candidate.
	leader_b.personal_post_move_wait_sec = 5.0
	leader_b.issue_personal_order(MoveOrder.new(leader_b.global_position))

	# 2. Put LeaderA into PERSONAL_POST_MOVE_WAIT and keep it there during explicit HUD/input reauthorization!
	leader_a.global_position = tree1.global_position + Vector3(-1.8, 0.0, 0.0)
	assert_true(leader_a.issue_personal_order(MoveOrder.new(leader_a.global_position)))
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.PERSONAL_POST_MOVE_WAIT)
	var wait_token_0: int = leader_a.get_personal_wait_token_id()

	# Reauthorize explicitly via player entry AutonomousGatherInput.authorize_selected_category(&"wood")
	model.select_single(tree1)
	var reauth_res := gi.authorize_selected_category(&"wood")
	assert_true(bool(reauth_res.get("ok", false)), "D03-07: player reauthorization succeeds during worker D-05 wait")
	await wait_process_frames(2)

	var renewed_auth := task.tree_cut_authorization
	assert_eq(task.task_id, orig_task_id, "D03-07/08: task_id preserved")
	assert_eq(task.group_id, orig_group_id, "D03-07/08: group_id preserved")
	assert_true(task.excluded_unit_ids.is_empty(), "D03-07: exclusions cleared")
	assert_false(task.is_blocked_reauthorization())
	assert_eq(task.state, WorkTask.State.PENDING_WORKERS)
	assert_not_null(renewed_auth)
	assert_true(renewed_auth.is_valid_for(tree1))
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.PERSONAL_POST_MOVE_WAIT, "D03-07: Dispatcher MUST NOT hijack active D-05 wait upon reauth")
	assert_eq(leader_a.get_personal_wait_token_id(), wait_token_0, "D03-07: active D-05 token untouched")
	assert_null(task.assigned_unit)

	# D03-08: Board-wide non-duplication & zero orphan leases/classifications!
	assert_eq(_count_tasks_for_source(board, tree1, true), 1, "D03-08: strictly 1 active task for tree1")
	assert_eq(_count_tasks_for_source(board, tree1, false), 1, "D03-08: strictly 1 total task in Board for tree1")
	assert_false(board.has_pending_dispatch_lease(task.task_id), "D03-08: zero orphan DispatchLease")
	assert_eq(disp.get_pending_interruption_classification_count(), 0, "D03-08: zero orphan pending classifications")

	# 3. After D-05 naturally expires -> LeaderA dispatches to reauthorized task with renewed CutAuthorization!
	await get_tree().create_timer(0.28).timeout
	await wait_process_frames(3)
	await wait_physics_frames(1)
	assert_eq(task.assigned_unit, leader_a, "D03-07: after wait expires, LeaderA assumes reauthorized task")
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.COMMUNITY_WORKING)
	assert_eq(task.tree_cut_authorization, renewed_auth, "D03-07: renewed CutAuthorization preserved")
	assert_eq(_count_tasks_for_source(board, tree1, false), 1, "D03-08: still zero duplicate tasks after dispatch")
	assert_false(board.has_pending_dispatch_lease(task.task_id))
	assert_eq(disp.get_pending_interruption_classification_count(), 0)

	disp.cancel_tasks_for_sources([tree1], &"wood")
	await _teardown_main(ctx)
