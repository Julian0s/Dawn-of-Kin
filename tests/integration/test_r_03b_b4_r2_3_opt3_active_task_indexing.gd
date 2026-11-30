extends TestCase
## Permanent integration suite for R-03B B4-R2.3 / OPT-3 (OPT3-T01..OPT3-T18).
## Validates active-task indexing in CommunityWorkBoard, full history preservation,
## exact equivalence against full-scan semantics, O(1) identity-verified ownership,
## DispatchLease lifecycle, reentrant signal coherence, teardown, FIFO/group ordering,
## D0-A04 economic conservation, D2-P01 under accumulated history, H-scaling
## independence, and full preservation of OPT-1 and OPT-2 contracts.

const MAIN_SCENE: PackedScene = preload("res://src/main/main.tscn")
const UNIT_SCENE: PackedScene = preload("res://src/units/unit.tscn")


func _boot_main() -> Dictionary:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_test_child(vp)

	var main: MainScene = MAIN_SCENE.instantiate() as MainScene
	vp.add_child(main)
	for founder: Unit in main.get_units():
		founder.set_automatic_work_return(true)
	var nav: WorldNavigation = main.get_test_map().get_navigation()
	for _i: int in range(180):
		if nav.is_navigation_ready():
			break
		await wait_physics_frames(1)
	assert_true(nav.is_navigation_ready(), "MainScene navigation must become ready")
	var rig: RtsCameraRig = main.get_node_or_null("RtsCameraRig") as RtsCameraRig
	if rig != null:
		rig.edge_pan_enabled = false
	await wait_process_frames(3)
	return {
		"vp": vp,
		"main": main,
		"nav": nav,
		"board": main.get_community_work_board(),
		"dispatcher": main.get_community_task_dispatcher(),
		"agi": main.get_input_controller() as AutonomousGatherInput,
		"sel": main.get_source_selection_model(),
		"hud": main.get_community_selection_actions_hud(),
		"cmd": main.get_command_controller(),
		"inv": main.get_settlement_inventory(),
		"camp": main.get_camp_storage_zone(),
		"cm": main.get_construction_manager(),
		"units_root": main.get_node("Units") as Node3D,
		"region_id": main.get_construction_manager().get_region_id(),
		"leader_a": main.get_node("Units/LeaderA") as Unit,
		"leader_b": main.get_node("Units/LeaderB") as Unit,
	}


func _teardown_main(ctx: Dictionary) -> void:
	var main: MainScene = ctx.get("main") as MainScene
	if main != null and is_instance_valid(main):
		for u: Unit in main.get_units():
			if is_instance_valid(u):
				u.cancel_current_order()
		var agi: AutonomousGatherInput = main.get_input_controller() as AutonomousGatherInput
		if agi != null and is_instance_valid(agi):
			agi.teardown_community_work()
		var disp: CommunityTaskDispatcher = main.get_community_task_dispatcher()
		if disp != null and is_instance_valid(disp):
			disp.teardown()
		var board: CommunityWorkBoard = main.get_community_work_board()
		if board != null and is_instance_valid(board):
			board.teardown()
	var vp: Node = ctx.get("vp") as Node
	if vp != null and is_instance_valid(vp):
		vp.queue_free()
	await wait_process_frames(3)


func _find_sources_by_resource(main: MainScene, resource_id: StringName) -> Array[ResourceSource]:
	var result: Array[ResourceSource] = []
	for src: ResourceSource in main.get_test_map().get_all_region_resource_sources():
		if src.get_resource_id() == resource_id:
			result.append(src)
	return result


func _seed_closed_history(
	board: CommunityWorkBoard,
	seed_source: ResourceSource,
	count: int,
	final_state: WorkTask.State = WorkTask.State.CANCELLED
) -> void:
	for _i: int in range(count):
		var reg: Dictionary = board.register_gather_task(seed_source)
		var t: WorkTask = reg.get("task") as WorkTask
		assert_true(t != null and t.is_active(), "Seed task must register cleanly")
		board.close_task(t, final_state, WorkTask.REASON_PLAYER_CANCELLED)


func _reference_active_tasks(all_tasks: Array[WorkTask]) -> Array[WorkTask]:
	var res: Array[WorkTask] = []
	for t: WorkTask in all_tasks:
		if t != null and t.is_active():
			res.append(t)
	return res


func _reference_pending_tasks(all_tasks: Array[WorkTask]) -> Array[WorkTask]:
	var res: Array[WorkTask] = []
	for t: WorkTask in all_tasks:
		if t != null and t.state == WorkTask.State.PENDING_WORKERS:
			res.append(t)
	return res


func _reference_blocked_tasks(all_tasks: Array[WorkTask]) -> Array[WorkTask]:
	var res: Array[WorkTask] = []
	for t: WorkTask in all_tasks:
		if t != null and t.state == WorkTask.State.BLOCKED_REAUTHORIZATION:
			res.append(t)
	return res


func _reference_group_tasks(all_tasks: Array[WorkTask], group_id: int) -> Array[WorkTask]:
	var res: Array[WorkTask] = []
	if group_id <= 0:
		return res
	for t: WorkTask in all_tasks:
		if t != null and t.is_active() and t.group_id == group_id:
			res.append(t)
	return res


func _reference_group_resource_id(all_tasks: Array[WorkTask], group_id: int) -> StringName:
	if group_id <= 0:
		return &""
	for t: WorkTask in all_tasks:
		if t != null and t.is_active() and t.group_id == group_id:
			return t.resource_id
	return &""


func _reference_active_task_for_unit(all_tasks: Array[WorkTask], unit: Unit) -> WorkTask:
	if unit == null or not is_instance_valid(unit):
		return null
	for t: WorkTask in all_tasks:
		if (
			t != null
			and t.state == WorkTask.State.IN_PROGRESS
			and t.assigned_unit == unit
			and t.assigned_order != null
			and t.assigned_order.is_active()
		):
			return t
	return null


func _task_id_sequence(tasks: Array[WorkTask]) -> Array[int]:
	var ids: Array[int] = []
	for t: WorkTask in tasks:
		ids.append(t.task_id)
	return ids


func _assert_board_matches_full_scan_reference(
	board: CommunityWorkBoard,
	group_ids: Array[int],
	units: Array[Unit],
	label: String
) -> void:
	var all_tasks: Array[WorkTask] = board.get_all_tasks()
	var ref_active: Array[WorkTask] = _reference_active_tasks(all_tasks)
	var ref_pending: Array[WorkTask] = _reference_pending_tasks(all_tasks)
	var ref_blocked: Array[WorkTask] = _reference_blocked_tasks(all_tasks)

	var got_active: Array[WorkTask] = board.get_active_tasks()
	var got_pending: Array[WorkTask] = board.get_pending_tasks()
	var got_blocked: Array[WorkTask] = board.get_blocked_tasks()

	assert_eq(_task_id_sequence(got_active), _task_id_sequence(ref_active), "%s: get_active_tasks must match full-scan order" % label)
	assert_eq(_task_id_sequence(got_pending), _task_id_sequence(ref_pending), "%s: get_pending_tasks must match full-scan order" % label)
	assert_eq(_task_id_sequence(got_blocked), _task_id_sequence(ref_blocked), "%s: get_blocked_tasks must match full-scan order" % label)

	for i: int in range(got_active.size()):
		assert_true(got_active[i] == ref_active[i], "%s: active object identity mismatch at %d" % [label, i])

	var seen_active_iids: Dictionary = {}
	for t: WorkTask in got_active:
		var iid: int = t.get_instance_id()
		assert_false(seen_active_iids.has(iid), "%s: duplicate active task detected" % label)
		seen_active_iids[iid] = true
		assert_true(t.is_active(), "%s: closed task leaked into get_active_tasks()" % label)

	for gid: int in group_ids:
		var ref_g: Array[WorkTask] = _reference_group_tasks(all_tasks, gid)
		var got_g: Array[WorkTask] = board.get_tasks_in_group(gid)
		assert_eq(_task_id_sequence(got_g), _task_id_sequence(ref_g), "%s: get_tasks_in_group(%d) mismatch" % [label, gid])
		assert_eq(board.has_active_tasks_in_group(gid), not ref_g.is_empty(), "%s: has_active_tasks_in_group(%d) mismatch" % [label, gid])
		assert_eq(board.get_group_resource_id(gid), _reference_group_resource_id(all_tasks, gid), "%s: get_group_resource_id(%d) mismatch" % [label, gid])

	for u: Unit in units:
		var ref_u: WorkTask = _reference_active_task_for_unit(all_tasks, u)
		var got_u: WorkTask = board.get_active_task_for_unit(u)
		assert_true(got_u == ref_u, "%s: get_active_task_for_unit(%s) mismatch" % [label, u.name])


func _measure_active_query_bundle_us(
	board: CommunityWorkBoard,
	group_id: int,
	unit: Unit,
	iterations: int
) -> float:
	# Warmup
	for _w: int in range(10):
		var _wa := board.get_active_tasks()
		var _wp := board.get_pending_tasks()
		var _wb := board.get_blocked_tasks()
		var _wg := board.get_tasks_in_group(group_id)
		var _wh := board.has_active_tasks_in_group(group_id)
		var _wr := board.get_group_resource_id(group_id)
		var _wu := board.get_active_task_for_unit(unit)
	var t0: int = Time.get_ticks_usec()
	for _i: int in range(iterations):
		var _a := board.get_active_tasks()
		var _p := board.get_pending_tasks()
		var _b := board.get_blocked_tasks()
		var _g := board.get_tasks_in_group(group_id)
		var _h := board.has_active_tasks_in_group(group_id)
		var _r := board.get_group_resource_id(group_id)
		var _u := board.get_active_task_for_unit(unit)
	return float(Time.get_ticks_usec() - t0) / float(iterations)


func _audit_resource(ctx: Dictionary, resource_id: StringName) -> Dictionary:
	var main: MainScene = ctx["main"] as MainScene
	return RegionalConservationAudit.capture(
		main.get_tree(),
		main.get_world_3d(),
		ctx["region_id"] as StringName,
		resource_id,
		ctx["inv"] as SettlementInventory
	)


# ---------------------------------------------------------------------------
# OPT3-T01: Growing closed history does not increase active-task scan cost
# (Authentic RED before OPT-3 -> GREEN after OPT-3)
# ---------------------------------------------------------------------------
func test_opt3_t01_growing_history_does_not_scale_active_queries() -> void:
	var ctx: Dictionary = await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	disp.teardown() # Isolate board queries from dispatcher signals

	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var leader_a: Unit = ctx["leader_a"] as Unit
	var sources: Array[ResourceSource] = main.get_test_map().get_all_region_resource_sources()
	var wood_sources: Array[ResourceSource] = _find_sources_by_resource(main, &"wood")
	var stone_sources: Array[ResourceSource] = _find_sources_by_resource(main, &"stone")

	# Measure H = 0 with A = 4 active tasks
	var g_res0: Dictionary = board.register_gather_group([wood_sources[0], wood_sources[1]], 0)
	var gid0: int = int(g_res0["group_id"])
	var s_reg0: Dictionary = board.register_gather_task(stone_sources[0])
	var s_reg1: Dictionary = board.register_gather_task(stone_sources[1])
	var blocked0: WorkTask = s_reg1["task"] as WorkTask
	board.block_for_reauthorization(blocked0)
	_assert_board_matches_full_scan_reference(board, [gid0, (s_reg0["task"] as WorkTask).group_id], [leader_a], "T01_H0")
	assert_true(board.has_method("get_active_query_scan_steps"), "T01: CommunityWorkBoard must expose deterministic active-query scan counter")
	var scan0_before: int = board.get_active_query_scan_steps() if board.has_method("get_active_query_scan_steps") else -1
	var us_h0: float = _measure_active_query_bundle_us(board, gid0, leader_a, 200)
	var scan0_steps: int = (board.get_active_query_scan_steps() - scan0_before) if board.has_method("get_active_query_scan_steps") else -1

	# Reset board cleanly, seed H = 1024 closed tasks, then register exact same A = 4 active tasks
	board.teardown()
	board.configure(ctx["region_id"] as StringName, main.get_world_3d())
	_seed_closed_history(board, sources[0], 1024, WorkTask.State.CANCELLED)

	var g_res1: Dictionary = board.register_gather_group([wood_sources[0], wood_sources[1]], 0)
	var gid1: int = int(g_res1["group_id"])
	var s_reg2: Dictionary = board.register_gather_task(stone_sources[0])
	var s_reg3: Dictionary = board.register_gather_task(stone_sources[1])
	var blocked1: WorkTask = s_reg3["task"] as WorkTask
	board.block_for_reauthorization(blocked1)

	assert_eq(board.get_all_tasks().size(), 1028, "T01: Full history must preserve H=1024 + A=4")
	assert_eq(board.get_active_tasks().size(), 4, "T01: Active count must stay A=4")
	_assert_board_matches_full_scan_reference(board, [gid1, (s_reg2["task"] as WorkTask).group_id], [leader_a], "T01_H1024")

	var scan1024_before: int = board.get_active_query_scan_steps() if board.has_method("get_active_query_scan_steps") else -1
	var us_h1024: float = _measure_active_query_bundle_us(board, gid1, leader_a, 200)
	var scan1024_steps: int = (board.get_active_query_scan_steps() - scan1024_before) if board.has_method("get_active_query_scan_steps") else -1

	# Deterministic work verification (independent of CPU load):
	# Warmup (10) + measured (200) = 210 bundle calls, each scanning A=4 active tasks across 7 queries (4+4+4+4+1+1+4 = 22 real loop steps).
	assert_eq(scan0_steps, 210 * 22, "OPT3-T01: H=0 bundle must execute exact O(A) loop steps (expected=%d, got=%d)" % [210 * 22, scan0_steps])
	assert_eq(scan1024_steps, scan0_steps, "OPT3-T01: H=1024 active query loop steps must remain identical to H=0 (H0=%d, H1024=%d)" % [scan0_steps, scan1024_steps])
	assert_true(scan1024_steps > 0 and scan1024_steps < 1028 * 210, "OPT3-T01: Closed tasks must not be scanned")
	print("[OPT3-T01 BENCHMARK] H0_us=%.1f H1024_us=%.1f scan_H0=%d scan_H1024=%d" % [us_h0, us_h1024, scan0_steps, scan1024_steps])
	await _teardown_main(ctx)


# ---------------------------------------------------------------------------
# OPT3-T02: Individual and group registration + independent returned arrays
# ---------------------------------------------------------------------------
func test_opt3_t02_individual_and_group_registration_and_collection_independence() -> void:
	var ctx: Dictionary = await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	disp.teardown()
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var wood: Array[ResourceSource] = _find_sources_by_resource(main, &"wood")
	var stone: Array[ResourceSource] = _find_sources_by_resource(main, &"stone")
	var food: Array[ResourceSource] = _find_sources_by_resource(main, &"food")

	var single_w: Dictionary = board.register_wood_gather_task(wood[0])
	assert_true(bool(single_w["ok"]) and bool(single_w["created"]), "T02: Single wood task must register")
	var single_bad_w: Dictionary = board.register_wood_gather_task(stone[0])
	assert_false(bool(single_bad_w["ok"]), "T02: register_wood_gather_task must reject stone")

	var grp: Dictionary = board.register_gather_group([stone[0], stone[1], food[0]], 0)
	assert_true(bool(grp["ok"]), "T02: Group registration must succeed for stone sources")
	var gid: int = int(grp["group_id"])
	assert_eq(grp["resource_id"], &"stone", "T02: Group resource_id must be stone")
	assert_eq((grp["created_tasks"] as Array).size(), 2, "T02: Two stone tasks must be created")
	assert_eq(int(grp["rejected_count"]), 1, "T02: Mixed food source must be rejected from stone group")
	assert_eq(board.get_group_resource_id(gid), &"stone", "T02: get_group_resource_id must match")
	assert_true(board.has_active_tasks_in_group(gid), "T02: Group must have active tasks")

	# Invariant 12: returned collections must be independent copies
	var active_copy: Array[WorkTask] = board.get_active_tasks()
	active_copy.clear()
	assert_eq(board.get_active_tasks().size(), 3, "T02: Mutating get_active_tasks() copy must not affect board")
	var pending_copy: Array[WorkTask] = board.get_pending_tasks()
	pending_copy.clear()
	assert_eq(board.get_pending_tasks().size(), 3, "T02: Mutating get_pending_tasks() copy must not affect board")
	var grp_copy: Array[WorkTask] = board.get_tasks_in_group(gid)
	grp_copy.clear()
	assert_eq(board.get_tasks_in_group(gid).size(), 2, "T02: Mutating get_tasks_in_group() copy must not affect board")
	var all_copy: Array[WorkTask] = board.get_all_tasks()
	all_copy.clear()
	assert_eq(board.get_all_tasks().size(), 3, "T02: Mutating get_all_tasks() copy must not affect board")

	_assert_board_matches_full_scan_reference(board, [gid, (single_w["task"] as WorkTask).group_id], [ctx["leader_a"] as Unit], "T02")
	await _teardown_main(ctx)


# ---------------------------------------------------------------------------
# OPT3-T03: Repeated registration of same source without duplication
# ---------------------------------------------------------------------------
func test_opt3_t03_repeated_registration_idempotent_without_duplication() -> void:
	var ctx: Dictionary = await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	disp.teardown()
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var wood: Array[ResourceSource] = _find_sources_by_resource(main, &"wood")

	var first: Dictionary = board.register_gather_task(wood[0])
	var t1: WorkTask = first["task"] as WorkTask
	var second: Dictionary = board.register_gather_task(wood[0])
	assert_true(bool(second["ok"]) and not bool(second["created"]), "T03: Second registration must be idempotent")
	assert_eq(str(second["reason"]), "already_registered", "T03: Reason must be already_registered")
	assert_true(second["task"] == t1, "T03: Must return exact same WorkTask object")

	var grp: Dictionary = board.register_gather_group([wood[0], wood[0], wood[1]], 0)
	assert_eq((grp["existing_tasks"] as Array).size(), 1, "T03: Group must classify wood[0] as existing")
	assert_eq((grp["created_tasks"] as Array).size(), 1, "T03: Group must create only wood[1]")
	assert_eq(board.get_active_tasks().size(), 2, "T03: Active index must have exactly 2 tasks")
	assert_eq(board.get_all_tasks().size(), 2, "T03: History must have exactly 2 tasks")
	_assert_board_matches_full_scan_reference(board, [t1.group_id, int(grp["group_id"])], [ctx["leader_a"] as Unit], "T03")
	await _teardown_main(ctx)


# ---------------------------------------------------------------------------
# OPT3-T04: Canonical active states PENDING_WORKERS, IN_PROGRESS, BLOCKED_REAUTHORIZATION
# ---------------------------------------------------------------------------
func test_opt3_t04_canonical_active_states_accessibility() -> void:
	var ctx: Dictionary = await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var wood: Array[ResourceSource] = _find_sources_by_resource(main, &"wood")

	var r0: Dictionary = board.register_gather_task(wood[0])
	var r1: Dictionary = board.register_gather_task(wood[1])
	var r2: Dictionary = board.register_gather_task(wood[2])
	var r3: Dictionary = board.register_gather_task(wood[3])
	await wait_process_frames(4)

	var t0: WorkTask = r0["task"] as WorkTask
	var t1: WorkTask = r1["task"] as WorkTask
	var t2: WorkTask = r2["task"] as WorkTask
	var t3: WorkTask = r3["task"] as WorkTask

	# At least two tasks should be IN_PROGRESS (for leader_a and leader_b) and two PENDING_WORKERS
	var in_prog_count: int = 0
	var pending_target: WorkTask = null
	for t: WorkTask in [t0, t1, t2, t3]:
		if t.state == WorkTask.State.IN_PROGRESS:
			in_prog_count += 1
		elif t.state == WorkTask.State.PENDING_WORKERS and pending_target == null:
			pending_target = t
	assert_eq(in_prog_count, 2, "T04: Two workers should have IN_PROGRESS tasks")
	assert_true(pending_target != null, "T04: Must have a PENDING_WORKERS task to block")

	board.block_for_reauthorization(pending_target)
	assert_eq(board.get_active_tasks().size(), 4, "T04: All 3 canonical active states must be in get_active_tasks()")
	assert_eq(board.get_pending_tasks().size(), 1, "T04: Exactly 1 PENDING_WORKERS task")
	assert_eq(board.get_blocked_tasks().size(), 1, "T04: Exactly 1 BLOCKED_REAUTHORIZATION task")
	assert_true(board.get_active_task_for_unit(leader_a) != null, "T04: LeaderA active task must resolve")
	assert_true(board.get_active_task_for_unit(leader_b) != null, "T04: LeaderB active task must resolve")
	_assert_board_matches_full_scan_reference(board, [t0.group_id, t1.group_id, t2.group_id, t3.group_id], [leader_a, leader_b], "T04")
	await _teardown_main(ctx)


# ---------------------------------------------------------------------------
# OPT3-T05: Closing COMPLETED, FAILED, CANCELLED removes from active & preserves history
# ---------------------------------------------------------------------------
func test_opt3_t05_closing_terminal_states_and_non_resurrection() -> void:
	var ctx: Dictionary = await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	disp.teardown()
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var wood: Array[ResourceSource] = _find_sources_by_resource(main, &"wood")

	var t_comp: WorkTask = (board.register_gather_task(wood[0])["task"]) as WorkTask
	var t_fail: WorkTask = (board.register_gather_task(wood[1])["task"]) as WorkTask
	var t_canc: WorkTask = (board.register_gather_task(wood[2])["task"]) as WorkTask

	var closed_checks: Array[bool] = []
	board.task_closed.connect(func(closed_t: WorkTask) -> void:
		closed_checks.append(not board.get_active_tasks().has(closed_t))
		closed_checks.append(board.get_all_tasks().has(closed_t))
	)

	board.close_task(t_comp, WorkTask.State.COMPLETED, "")
	board.close_task(t_fail, WorkTask.State.FAILED, "invalid_source")
	board.close_task(t_canc, WorkTask.State.CANCELLED, WorkTask.REASON_PLAYER_CANCELLED)

	assert_eq(closed_checks.size(), 6, "T05: task_closed must fire 3 times")
	for ok: bool in closed_checks:
		assert_true(ok, "T05: Closed task must already be removed from active index before task_closed, yet kept in history")

	assert_eq(board.get_active_tasks().size(), 0, "T05: No closed tasks may remain active")
	assert_eq(board.get_all_tasks().size(), 3, "T05: All 3 closed tasks must remain in history")

	# Invariant 8: Cancelled task must never return automatically to active index
	board.notify_task_updated(t_canc)
	assert_eq(board.get_active_tasks().size(), 0, "T05: notify_task_updated must not resurrect cancelled task")
	var reauth_canc: Dictionary = board.reauthorize_gather_task(t_canc)
	assert_false(bool(reauth_canc["ok"]), "T05: Cancelled task cannot be reauthorized")

	# Re-registering wood[2] creates a brand-new task; old cancelled task stays closed in history
	var t_new: WorkTask = (board.register_gather_task(wood[2])["task"]) as WorkTask
	assert_true(t_new != t_canc and t_new.task_id > t_canc.task_id, "T05: Re-registration must create a new WorkTask")
	assert_eq(board.get_active_tasks().size(), 1, "T05: Only new task active")
	assert_eq(board.get_all_tasks().size(), 4, "T05: History preserves old + new")
	_assert_board_matches_full_scan_reference(board, [t_comp.group_id, t_fail.group_id, t_canc.group_id, t_new.group_id], [ctx["leader_a"] as Unit], "T05")
	await _teardown_main(ctx)


# ---------------------------------------------------------------------------
# OPT3-T06: Reauthorization preserves identity, authorization, group, and FIFO position
# ---------------------------------------------------------------------------
func test_opt3_t06_reauthorization_preserves_identity_group_and_position() -> void:
	var ctx: Dictionary = await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	disp.teardown()
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var wood: Array[ResourceSource] = _find_sources_by_resource(main, &"wood")

	var grp: Dictionary = board.register_gather_group([wood[0], wood[1], wood[2]], 0)
	var gid: int = int(grp["group_id"])
	var created: Array = grp["created_tasks"] as Array
	var t0: WorkTask = created[0] as WorkTask
	var t1: WorkTask = created[1] as WorkTask
	var t2: WorkTask = created[2] as WorkTask

	t1.excluded_unit_ids[(ctx["leader_a"] as Unit).get_instance_id()] = true
	var orig_id: int = t1.task_id
	var orig_seq: int = t1.created_seq
	var orig_epoch: int = t1.authorization_epoch

	board.block_for_reauthorization(t1)
	assert_eq(t1.state, WorkTask.State.BLOCKED_REAUTHORIZATION, "T06: t1 must be BLOCKED_REAUTHORIZATION")
	assert_true(t1.tree_cut_authorization == null, "T06: CutAuthorization must be revoked while blocked")
	assert_eq(_task_id_sequence(board.get_active_tasks()), [t0.task_id, t1.task_id, t2.task_id], "T06: FIFO position preserved while blocked")

	var reauth: Dictionary = board.reauthorize_gather_task(t1)
	assert_true(bool(reauth["ok"]) and bool(reauth["reauthorized"]), "T06: Reauthorization must succeed")
	assert_true(reauth["task"] == t1, "T06: Exact object identity preserved")
	assert_eq(t1.task_id, orig_id, "T06: task_id preserved")
	assert_eq(t1.group_id, gid, "T06: group_id preserved")
	assert_eq(t1.created_seq, orig_seq, "T06: created_seq preserved")
	assert_true(t1.authorization_epoch > orig_epoch, "T06: authorization_epoch incremented")
	assert_true(t1.excluded_unit_ids.is_empty(), "T06: Manual exclusions cleared")
	assert_true(t1.tree_cut_authorization != null and t1.tree_cut_authorization.is_valid_for(wood[1]), "T06: Fresh CutAuthorization granted")
	assert_eq(_task_id_sequence(board.get_active_tasks()), [t0.task_id, t1.task_id, t2.task_id], "T06: Logical FIFO position preserved after reauth")
	_assert_board_matches_full_scan_reference(board, [gid], [ctx["leader_a"] as Unit], "T06")
	await _teardown_main(ctx)


# ---------------------------------------------------------------------------
# OPT3-T07: Selective cancellation preserves other categories
# ---------------------------------------------------------------------------
func test_opt3_t07_selective_cancellation_preserves_other_categories() -> void:
	var ctx: Dictionary = await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var agi: AutonomousGatherInput = ctx["agi"] as AutonomousGatherInput
	var sel: SourceSelectionModel = ctx["sel"] as SourceSelectionModel
	var all_sources: Array[ResourceSource] = main.get_test_map().get_all_region_resource_sources()

	_seed_closed_history(board, all_sources[0], 32, WorkTask.State.COMPLETED)
	sel.add_sources(all_sources)
	for rid: StringName in [&"wood", &"stone", &"food"]:
		agi.authorize_selected_category(rid)
	await wait_process_frames(4)
	assert_eq(board.get_active_tasks().size(), 14, "T07: 14 active tasks before cancel")

	var cancellable_wood: Array[WorkTask] = board.get_cancellable_tasks_for_sources(all_sources, &"wood")
	assert_eq(cancellable_wood.size(), 6, "T07: Exactly 6 wood tasks cancellable")

	agi.cancel_selected_category(&"wood")
	await wait_process_frames(4)

	var remaining: Array[WorkTask] = board.get_active_tasks()
	assert_eq(remaining.size(), 8, "T07: 8 stone/food tasks must remain active")
	for t: WorkTask in remaining:
		assert_true(t.resource_id == &"stone" or t.resource_id == &"food", "T07: No wood task may remain active")
	assert_eq(board.get_all_tasks().size(), 32 + 14, "T07: Full history preserved")
	_assert_board_matches_full_scan_reference(board, [], main.get_units(), "T07")
	await _teardown_main(ctx)


# ---------------------------------------------------------------------------
# OPT3-T08: Depleted or removed source closes unassigned task & updates assigned task
# ---------------------------------------------------------------------------
func test_opt3_t08_source_depleted_or_removed_from_tree() -> void:
	var ctx: Dictionary = await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	disp.teardown()
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var stone: Array[ResourceSource] = _find_sources_by_resource(main, &"stone")

	# 1. Source depleted without assigned worker -> closed FAILED("source_depleted")
	var t_dep: WorkTask = (board.register_gather_task(stone[0])["task"]) as WorkTask
	var guard_iters: int = 0
	while not stone[0].is_depleted() and guard_iters < 1000:
		var got: int = stone[0].extract(stone[0].get_remaining_amount())
		if got <= 0:
			break
		guard_iters += 1
	assert_true(stone[0].is_depleted(), "T08: Source must be depleted after extraction loop")
	assert_eq(t_dep.state, WorkTask.State.FAILED, "T08: Unassigned task on depleted source must close FAILED")
	assert_eq(t_dep.last_reason, "source_depleted", "T08: Failure reason must be source_depleted")
	assert_false(board.get_active_tasks().has(t_dep), "T08: Depleted closed task removed from active index")
	assert_true(board.get_all_tasks().has(t_dep), "T08: Depleted closed task preserved in history")

	# 2. Source removed from SceneTree without assigned worker -> closed FAILED("invalid_source")
	var t_rm: WorkTask = (board.register_gather_task(stone[1])["task"]) as WorkTask
	var parent_node: Node = stone[1].get_parent()
	parent_node.remove_child(stone[1])
	assert_eq(t_rm.state, WorkTask.State.FAILED, "T08: Unassigned task on tree-exited source must close FAILED")
	assert_eq(t_rm.last_reason, "invalid_source", "T08: Failure reason must be invalid_source")
	assert_eq(board.get_active_tasks().size(), 0, "T08: No active tasks remaining")
	assert_eq(board.get_all_tasks().size(), 2, "T08: Both closed tasks preserved in history")
	parent_node.add_child(stone[1]) # Restore so teardown frees cleanly
	_assert_board_matches_full_scan_reference(board, [t_dep.group_id, t_rm.group_id], [ctx["leader_a"] as Unit], "T08")
	await _teardown_main(ctx)


# ---------------------------------------------------------------------------
# OPT3-T09: Real object ownership vs forged matching task_id + historical vs active distinction
# ---------------------------------------------------------------------------
func test_opt3_t09_real_ownership_rejects_coincident_task_id() -> void:
	var ctx: Dictionary = await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	disp.teardown()
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var leader_a: Unit = ctx["leader_a"] as Unit
	var wood: Array[ResourceSource] = _find_sources_by_resource(main, &"wood")

	var real_task: WorkTask = (board.register_gather_task(wood[0])["task"]) as WorkTask
	var forged := WorkTask.new()
	forged.task_id = real_task.task_id
	forged.group_id = real_task.group_id
	forged.created_seq = real_task.created_seq
	forged.kind = real_task.kind
	forged.resource_id = real_task.resource_id
	forged.resource_definition = real_task.resource_definition
	forged.region_id = real_task.region_id
	forged.source = real_task.source
	forged.source_id = real_task.source_id
	forged.state = WorkTask.State.PENDING_WORKERS
	forged.tree_cut_authorization = real_task.tree_cut_authorization

	var updates: Array[WorkTask] = []
	board.task_updated.connect(func(t: WorkTask) -> void: updates.append(t))

	# Forged object with coincident task_id MUST be rejected everywhere
	board.notify_task_updated(forged)
	assert_eq(updates.size(), 0, "T09: Forged task with matching task_id must be rejected by notify_task_updated")
	assert_true(board.begin_task_dispatch(forged, leader_a) == null, "T09: Forged task must be rejected by begin_task_dispatch")
	board.block_for_reauthorization(forged)
	assert_eq(forged.state, WorkTask.State.PENDING_WORKERS, "T09: Forged task must be rejected by block_for_reauthorization")
	forged.state = WorkTask.State.BLOCKED_REAUTHORIZATION
	assert_false(bool(board.reauthorize_gather_task(forged)["ok"]), "T09: Forged task must be rejected by reauthorize_gather_task")

	# Legitimate active task works, then after closing: historical ownership still allows notify_task_updated,
	# while active-only operations (begin_task_dispatch, reauthorize_gather_task) reject it.
	board.notify_task_updated(real_task)
	assert_eq(updates.size(), 1, "T09: Owned active task emits task_updated")
	board.close_task(real_task, WorkTask.State.COMPLETED, "")
	assert_true(board.begin_task_dispatch(real_task, leader_a) == null, "T09: Closed owned task rejected for dispatch")
	assert_false(bool(board.reauthorize_gather_task(real_task)["ok"]), "T09: Closed owned task rejected for reauth")
	board.notify_task_updated(real_task)
	assert_eq(updates.size(), 2, "T09: Historical ownership semantics preserved for notify_task_updated")
	assert_eq(board.get_active_tasks().size(), 0, "T09: Closed task stays out of active index")
	await _teardown_main(ctx)


# ---------------------------------------------------------------------------
# OPT3-T10: DispatchLease create, validate, install, commit, abort, revoke under history
# ---------------------------------------------------------------------------
func test_opt3_t10_dispatch_lease_full_lifecycle_under_history() -> void:
	var ctx: Dictionary = await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	disp.teardown()
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var leader_a: Unit = ctx["leader_a"] as Unit
	var wood: Array[ResourceSource] = _find_sources_by_resource(main, &"wood")

	_seed_closed_history(board, wood[0], 128, WorkTask.State.CANCELLED)

	# 1. Create -> abort
	var t1: WorkTask = (board.register_gather_task(wood[0])["task"]) as WorkTask
	var l1: CommunityWorkBoard.DispatchLease = board.begin_task_dispatch(t1, leader_a)
	assert_true(l1 != null and l1.is_active(), "T10: Lease l1 must be created ACTIVE")
	assert_true(board.has_pending_dispatch_lease(t1.task_id), "T10: Pending lease registered")
	board.abort_task_dispatch(l1)
	assert_eq(l1.get_state(), CommunityWorkBoard.DispatchLease.State.ABORTED, "T10: Lease l1 ABORTED")
	assert_false(board.has_pending_dispatch_lease(t1.task_id), "T10: Pending lease cleared on abort")

	# 2. Create -> validate -> installing -> commit_valid -> commit
	var l2: CommunityWorkBoard.DispatchLease = board.begin_task_dispatch(t1, leader_a)
	assert_true(l2 != null, "T10: Lease l2 must be created after abort")
	var ord := GatherResourceOrder.new(
		wood[0],
		ctx["camp"] as CampStorageZone,
		ctx["inv"] as SettlementInventory,
		-1.0,
		-1.0,
		true,
		ctx["region_id"] as StringName,
		t1.tree_cut_authorization
	)
	assert_true(board.validate_dispatch_lease_for_installation(l2, leader_a, ord), "T10: l2 must validate for installation")
	assert_true(leader_a.issue_community_order(ord, l2), "T10: installation runs through Unit authority")
	assert_true(l2.is_installing(), "T10: l2 must transition to INSTALLING")
	assert_true(board.is_dispatch_lease_valid_for_commit(l2), "T10: l2 must be valid for commit")
	assert_true(board.commit_task_dispatch(l2), "T10: legitimately installed l2 must commit")
	assert_eq(l2.get_state(), CommunityWorkBoard.DispatchLease.State.COMMITTED, "T10: l2 COMMITTED")
	leader_a.cancel_current_order()

	# 3. Create -> revoke on close_task
	var t2: WorkTask = (board.register_gather_task(wood[1])["task"]) as WorkTask
	var l3: CommunityWorkBoard.DispatchLease = board.begin_task_dispatch(t2, leader_a)
	assert_true(l3 != null and l3.is_active(), "T10: l3 must be ACTIVE")
	board.close_task(t2, WorkTask.State.CANCELLED, WorkTask.REASON_PLAYER_CANCELLED)
	assert_eq(l3.get_state(), CommunityWorkBoard.DispatchLease.State.REVOKED, "T10: l3 must be REVOKED on close_task")
	assert_false(board.is_dispatch_lease_valid_for_commit(l3), "T10: Revoked lease cannot commit")
	_assert_board_matches_full_scan_reference(board, [t1.group_id, t2.group_id], [leader_a], "T10")
	await _teardown_main(ctx)


# ---------------------------------------------------------------------------
# OPT3-T11: Reentrant callbacks during task_registered and task_closed
# ---------------------------------------------------------------------------
func test_opt3_t11_reentrant_callbacks_during_register_and_close() -> void:
	var ctx: Dictionary = await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	disp.teardown()
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var wood: Array[ResourceSource] = _find_sources_by_resource(main, &"wood")
	var stone: Array[ResourceSource] = _find_sources_by_resource(main, &"stone")

	var events: Array[String] = []
	var reentrant_done := [false]

	board.task_registered.connect(func(t: WorkTask) -> void:
		events.append("reg:%d" % t.task_id)
		assert_true(board.get_active_tasks().has(t), "T11: Newly registered task must be visible inside task_registered")
		assert_true(board.get_active_task_for_source(t.source) == t, "T11: Source index must be populated before task_registered")
		if not reentrant_done[0] and t.source == wood[0]:
			reentrant_done[0] = true
			board.register_gather_task(stone[0])
			board.close_task(t, WorkTask.State.CANCELLED, "reentrant_close")
	)

	var rereg_done := [false]
	board.task_closed.connect(func(t: WorkTask) -> void:
		events.append("close:%d" % t.task_id)
		assert_false(board.get_active_tasks().has(t), "T11: Closed task must NOT be in get_active_tasks() inside task_closed")
		assert_true(board.get_all_tasks().has(t), "T11: Closed task MUST remain in get_all_tasks() inside task_closed")
		assert_true(board.get_active_task_for_source(t.source) == null, "T11: Source index cleared before task_closed")
		if not rereg_done[0] and t.source == wood[0]:
			rereg_done[0] = true
			var replacement: Dictionary = board.register_gather_task(wood[0])
			assert_true(bool(replacement["created"]), "T11: Reentrant re-registration on freed source must succeed")
	)

	board.register_gather_task(wood[0])
	assert_eq(board.get_active_tasks().size(), 2, "T11: stone[0] + replacement wood[0] must be active")
	assert_eq(board.get_all_tasks().size(), 3, "T11: Original closed wood[0] + stone[0] + replacement wood[0] in history")
	assert_true(events.size() >= 4, "T11: Reentrant signal sequence must have executed")
	_assert_board_matches_full_scan_reference(board, [], [ctx["leader_a"] as Unit], "T11")
	await _teardown_main(ctx)


# ---------------------------------------------------------------------------
# OPT3-T12: Queries during task_updated signals stay coherent
# ---------------------------------------------------------------------------
func test_opt3_t12_queries_coherent_during_task_updated() -> void:
	var ctx: Dictionary = await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	disp.teardown()
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var leader_a: Unit = ctx["leader_a"] as Unit
	var wood: Array[ResourceSource] = _find_sources_by_resource(main, &"wood")

	var t0: WorkTask = (board.register_gather_task(wood[0])["task"]) as WorkTask
	var t1: WorkTask = (board.register_gather_task(wood[1])["task"]) as WorkTask
	var callback_count := [0]
	board.task_updated.connect(func(_t: WorkTask) -> void:
		callback_count[0] += 1
		_assert_board_matches_full_scan_reference(board, [t0.group_id, t1.group_id], [leader_a], "T12_cb_%d" % callback_count[0])
	)

	board.block_for_reauthorization(t0)
	board.reauthorize_gather_task(t0)
	t1.state = WorkTask.State.IN_PROGRESS
	board.notify_task_updated(t1)
	t1.state = WorkTask.State.PENDING_WORKERS
	board.notify_task_updated(t1)

	assert_eq(callback_count[0], 4, "T12: Expected 4 task_updated callbacks verified")
	await _teardown_main(ctx)


# ---------------------------------------------------------------------------
# OPT3-T13: Teardown and reconfiguration clear all indexes and allow clean reuse
# ---------------------------------------------------------------------------
func test_opt3_t13_teardown_and_reconfigure_clean_reuse() -> void:
	var ctx: Dictionary = await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	disp.teardown()
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var leader_a: Unit = ctx["leader_a"] as Unit
	var wood: Array[ResourceSource] = _find_sources_by_resource(main, &"wood")

	_seed_closed_history(board, wood[0], 32, WorkTask.State.COMPLETED)
	var t_active: WorkTask = (board.register_gather_task(wood[1])["task"]) as WorkTask
	var lease: CommunityWorkBoard.DispatchLease = board.begin_task_dispatch(t_active, leader_a)
	var cut_auth: GatherResourceOrder.CutAuthorization = t_active.tree_cut_authorization
	assert_true(lease != null and cut_auth != null and cut_auth.is_valid_for(wood[1]), "T13: Pre-teardown lease and cut auth valid")

	board.teardown()
	assert_eq(board.get_all_tasks().size(), 0, "T13: History cleared on teardown")
	assert_eq(board.get_active_tasks().size(), 0, "T13: Active index cleared on teardown")
	assert_eq(lease.get_state(), CommunityWorkBoard.DispatchLease.State.REVOKED, "T13: Lease revoked on teardown")
	assert_false(cut_auth.is_valid_for(wood[1]), "T13: CutAuthorization revoked on teardown")
	assert_true(board.begin_task_dispatch(t_active, leader_a) == null, "T13: Old task rejected after teardown")

	# Reconfigure and verify clean reuse
	board.configure(ctx["region_id"] as StringName, main.get_world_3d())
	var t_fresh: WorkTask = (board.register_gather_task(wood[1])["task"]) as WorkTask
	assert_true(t_fresh != null and t_fresh != t_active, "T13: Fresh task registered after reconfigure")
	assert_eq(board.get_active_tasks().size(), 1, "T13: Exactly 1 active task")
	assert_eq(board.get_all_tasks().size(), 1, "T13: Exactly 1 historical task")
	_assert_board_matches_full_scan_reference(board, [t_fresh.group_id], [leader_a], "T13")
	await _teardown_main(ctx)


# ---------------------------------------------------------------------------
# OPT3-T14: FIFO, distance, group, and historical ordering equivalence under mixed transitions
# ---------------------------------------------------------------------------
func test_opt3_t14_mixed_lifecycle_fifo_group_and_history_order_equivalence() -> void:
	var ctx: Dictionary = await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	disp.teardown()
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var leader_a: Unit = ctx["leader_a"] as Unit
	var wood: Array[ResourceSource] = _find_sources_by_resource(main, &"wood")
	var stone: Array[ResourceSource] = _find_sources_by_resource(main, &"stone")
	var food: Array[ResourceSource] = _find_sources_by_resource(main, &"food")

	var gw: Dictionary = board.register_gather_group([wood[0], wood[1], wood[2]], 0)
	var gs: Dictionary = board.register_gather_group([stone[0], stone[1]], 0)
	var gf: Dictionary = board.register_gather_group([food[0], food[1]], 0)
	var gids: Array[int] = [int(gw["group_id"]), int(gs["group_id"]), int(gf["group_id"])]
	var w_tasks: Array = gw["created_tasks"] as Array
	var s_tasks: Array = gs["created_tasks"] as Array
	var f_tasks: Array = gf["created_tasks"] as Array

	_assert_board_matches_full_scan_reference(board, gids, [leader_a], "T14_step0")

	board.block_for_reauthorization(w_tasks[1] as WorkTask)
	_assert_board_matches_full_scan_reference(board, gids, [leader_a], "T14_step1_block")

	board.close_task(s_tasks[0] as WorkTask, WorkTask.State.COMPLETED, "")
	_assert_board_matches_full_scan_reference(board, gids, [leader_a], "T14_step2_complete")

	board.reauthorize_gather_task(w_tasks[1] as WorkTask)
	_assert_board_matches_full_scan_reference(board, gids, [leader_a], "T14_step3_reauth")

	board.close_task(w_tasks[0] as WorkTask, WorkTask.State.CANCELLED, WorkTask.REASON_PLAYER_CANCELLED)
	board.close_task(f_tasks[1] as WorkTask, WorkTask.State.FAILED, "source_unreachable")
	_assert_board_matches_full_scan_reference(board, gids, [leader_a], "T14_step4_mixed_close")

	# Re-register cancelled wood[0] into a fresh group -> must append at end of FIFO order
	var r_new: Dictionary = board.register_gather_task(wood[0])
	var t_new: WorkTask = r_new["task"] as WorkTask
	gids.append(t_new.group_id)
	_assert_board_matches_full_scan_reference(board, gids, [leader_a], "T14_step5_reregister")

	# Verify strictly monotonic created_seq in both active and full history
	var prev_seq: int = 0
	for t: WorkTask in board.get_active_tasks():
		assert_true(t.created_seq > prev_seq, "T14: Active tasks must stay strictly FIFO by created_seq")
		prev_seq = t.created_seq
	prev_seq = 0
	for t: WorkTask in board.get_all_tasks():
		assert_true(t.created_seq > prev_seq, "T14: Historical tasks must stay strictly monotonic by created_seq")
		prev_seq = t.created_seq
	await _teardown_main(ctx)


# ---------------------------------------------------------------------------
# OPT3-T15: D0-A04 economic conservation + preserved flags under accumulated history
# ---------------------------------------------------------------------------
func test_opt3_t15_d0_a04_economic_conservation_with_history() -> void:
	var ctx: Dictionary = await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var agi: AutonomousGatherInput = ctx["agi"] as AutonomousGatherInput
	var sel: SourceSelectionModel = ctx["sel"] as SourceSelectionModel

	assert_true(main.use_provenance_economy, "T15: use_provenance_economy must stay true")
	assert_true(main.automatic_cancellation_recovery, "T15: automatic_cancellation_recovery must stay true")
	assert_false(main.use_d2_2_hud, "T15: use_d2_2_hud must stay false")

	var all_sources: Array[ResourceSource] = main.get_test_map().get_all_region_resource_sources()
	var mass_before: Dictionary = {}
	for rid: StringName in [&"wood", &"stone", &"food"]:
		var audit_pre: Dictionary = _audit_resource(ctx, rid)
		assert_true(bool(audit_pre.get("ok", false)), "T15 D0-A04: Pre-audit valid for %s" % str(rid))
		mass_before[rid] = int(audit_pre["total_physical"])

	_seed_closed_history(board, all_sources[0], 64, WorkTask.State.CANCELLED)
	sel.add_sources(all_sources)
	for rid: StringName in [&"wood", &"stone", &"food"]:
		agi.authorize_selected_category(rid)
	await wait_physics_frames(20)
	agi.cancel_selected_category(&"wood")
	await wait_physics_frames(20)

	for rid: StringName in [&"wood", &"stone", &"food"]:
		var audit_post: Dictionary = _audit_resource(ctx, rid)
		assert_true(bool(audit_post.get("ok", false)), "T15 D0-A04: Post-audit valid for %s" % str(rid))
		assert_eq(int(audit_post["total_physical"]), int(mass_before[rid]), "T15 D0-A04: Mass conserved for %s" % str(rid))
	_assert_board_matches_full_scan_reference(board, [], main.get_units(), "T15")
	await _teardown_main(ctx)


# ---------------------------------------------------------------------------
# OPT3-T16: D2-P01 with accumulated history (H=256)
# ---------------------------------------------------------------------------
func test_opt3_t16_d2_p01_with_accumulated_history() -> void:
	var ctx: Dictionary = await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var agi: AutonomousGatherInput = ctx["agi"] as AutonomousGatherInput
	var sel: SourceSelectionModel = ctx["sel"] as SourceSelectionModel
	var all_sources: Array[ResourceSource] = main.get_test_map().get_all_region_resource_sources()

	_seed_closed_history(board, all_sources[0], 256, WorkTask.State.CANCELLED)
	sel.add_sources(all_sources)
	for rid: StringName in [&"wood", &"stone", &"food"]:
		agi.authorize_selected_category(rid)
	await wait_process_frames(4)

	var flushes_before: int = disp.get_flush_execution_count()
	var assigned_events := [0]
	disp.task_assigned.connect(func(_t: WorkTask, _u: Unit, _o: GatherResourceOrder) -> void: assigned_events[0] += 1)

	agi.cancel_selected_category(&"wood")
	await wait_process_frames(4)

	assert_eq(disp.get_flush_execution_count() - flushes_before, 1, "T16: D2-P01 must execute exactly 1 coalesced flush")
	assert_eq(assigned_events[0], 2, "T16: Both founders must reassign to remaining stone/food")
	assert_eq(board.get_active_tasks().size(), 8, "T16: 8 stone/food tasks remain active")
	assert_eq(board.get_all_tasks().size(), 256 + 14, "T16: Full history preserved (H=256 + 14)")
	_assert_board_matches_full_scan_reference(board, [], main.get_units(), "T16")
	await _teardown_main(ctx)


func test_opt3_membership_checks_only_use_identity_indexes() -> void:
	# The counter measures calls, so an extra scan could leave T17's count unchanged.
	# Keep this check limited to the two small predicates that implement membership.
	var board_script := FileAccess.get_file_as_string("res://src/rts/community_work_board.gd")
	assert_eq(_membership_statements(board_script, "_owns_task"), [
		"if task == null:",
		"return false",
		"_ownership_lookup_steps += 1",
		"return _owned_tasks_by_instance_id.get(task.get_instance_id()) == task",
	], "Owned-task membership uses only its identity index")
	assert_eq(_membership_statements(board_script, "_owns_active_task"), [
		"if task == null or not task.is_active():",
		"return false",
		"_ownership_lookup_steps += 1",
		"var iid: int = task.get_instance_id()",
		"return _active_tasks_by_instance_id.get(iid) == task and _owned_tasks_by_instance_id.get(iid) == task",
	], "Active membership uses only the active and owned identity indexes")


func _membership_statements(script: String, method: String) -> Array[String]:
	var statements: Array[String] = []
	var marker := "\nfunc %s(" % method
	var declaration := script.find(marker)
	if declaration < 0:
		return statements
	var body_start := script.find("\n", declaration + marker.length()) + 1
	var body_end := script.find("\nfunc ", body_start)
	if body_end < 0:
		body_end = script.length()
	for raw: String in script.substr(body_start, body_end - body_start).split("\n"):
		var statement := raw.strip_edges()
		if not statement.is_empty() and not statement.begins_with("#"):
			statements.append(statement)
	return statements


# ---------------------------------------------------------------------------
# OPT3-T17: Scalability varying H (0, 64, 256, 1024) with constant active tasks
# Validates active-query work and the number of membership invocations.
# ---------------------------------------------------------------------------
func test_opt3_t17_scalability_varying_history_active_and_membership() -> void:
	var ctx: Dictionary = await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	disp.teardown()
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var leader_a: Unit = ctx["leader_a"] as Unit
	var wood: Array[ResourceSource] = _find_sources_by_resource(main, &"wood")
	var stone: Array[ResourceSource] = _find_sources_by_resource(main, &"stone")

	assert_true(board.has_method("get_active_query_scan_steps"), "T17: CommunityWorkBoard must expose deterministic active-query scan counter")
	assert_true(board.has_method("get_ownership_lookup_steps"), "T17: CommunityWorkBoard must expose deterministic ownership lookup counter")

	var active_us_by_h: Dictionary = {}
	var membership_us_by_h: Dictionary = {}
	var active_steps_by_h: Dictionary = {}
	var membership_steps_by_h: Dictionary = {}
	var updates_emitted := [0]
	board.task_updated.connect(func(_t: WorkTask) -> void: updates_emitted[0] += 1)

	for h_val: int in [0, 64, 256, 1024]:
		board.teardown()
		board.configure(ctx["region_id"] as StringName, main.get_world_3d())
		_seed_closed_history(board, wood[0], h_val, WorkTask.State.CANCELLED)

		var g_res: Dictionary = board.register_gather_group([wood[0], wood[1]], 0)
		var gid: int = int(g_res["group_id"])
		var t_s0: WorkTask = (board.register_gather_task(stone[0])["task"]) as WorkTask
		var t_s1: WorkTask = (board.register_gather_task(stone[1])["task"]) as WorkTask
		board.block_for_reauthorization(t_s1)

		assert_eq(board.get_all_tasks().size(), h_val + 4, "T17 H=%d: full history preserved" % h_val)
		assert_eq(board.get_active_tasks().size(), 4, "T17 H=%d: active count constant" % h_val)
		_assert_board_matches_full_scan_reference(board, [gid, t_s0.group_id, t_s1.group_id], [leader_a], "T17_H%d" % h_val)

		var s0: int = board.get_active_query_scan_steps() if board.has_method("get_active_query_scan_steps") else -1
		active_us_by_h[h_val] = _measure_active_query_bundle_us(board, gid, leader_a, 150)
		active_steps_by_h[h_val] = (board.get_active_query_scan_steps() - s0) if board.has_method("get_active_query_scan_steps") else -1

		# Membership check on newest active task (placed at tail of _tasks, worst-case for linear _tasks.has)
		var m0: int = board.get_ownership_lookup_steps() if board.has_method("get_ownership_lookup_steps") else -1
		var u0: int = updates_emitted[0]
		for _w: int in range(20):
			board.notify_task_updated(t_s0)
		var t0: int = Time.get_ticks_usec()
		for _i: int in range(500):
			board.notify_task_updated(t_s0)
		membership_us_by_h[h_val] = float(Time.get_ticks_usec() - t0) / 500.0
		assert_eq(updates_emitted[0] - u0, 520, "T17 H=%d: notify_task_updated must validate real ownership 520 times" % h_val)

		# Real identity rejection check: forged WorkTask with matching task_id must be rejected in O(1)
		var forged := WorkTask.new()
		forged.task_id = t_s0.task_id
		forged.source = t_s0.source
		forged.source_id = t_s0.source_id
		forged.resource_id = t_s0.resource_id
		forged.region_id = t_s0.region_id
		forged.state = WorkTask.State.PENDING_WORKERS
		assert_true(board.begin_task_dispatch(forged, leader_a) == null, "T17 H=%d: forged task_id rejected by identity" % h_val)

		# Functional lease ownership check also verified at every H
		var lease: CommunityWorkBoard.DispatchLease = board.begin_task_dispatch(t_s0, leader_a)
		assert_true(lease != null and lease.is_active(), "T17 H=%d: begin_task_dispatch must succeed" % h_val)
		var ord := GatherResourceOrder.new(
			stone[0],
			ctx["camp"] as CampStorageZone,
			ctx["inv"] as SettlementInventory,
			-1.0,
			-1.0,
			true,
			ctx["region_id"] as StringName,
			t_s0.tree_cut_authorization
		)
		assert_true(board.validate_dispatch_lease_for_installation(lease, leader_a, ord), "T17 H=%d: validate_dispatch_lease must succeed" % h_val)
		assert_true(board.mark_dispatch_lease_installing(lease), "T17 H=%d: mark_dispatch_lease_installing must succeed" % h_val)
		assert_true(board.is_dispatch_lease_valid_for_commit(lease), "T17 H=%d: is_dispatch_lease_valid_for_commit must succeed" % h_val)
		board.abort_task_dispatch(lease)
		membership_steps_by_h[h_val] = (board.get_ownership_lookup_steps() - m0) if board.has_method("get_ownership_lookup_steps") else -1

	# Deterministic O(A) and O(1) step assertions across H = 0, 64, 256, 1024
	# Warmup (10) + measured (150) = 160 bundle calls * 22 real loop steps = 3520 steps.
	# Ownership cycle: 520 notify_task_updated + 1 forged begin_task_dispatch + 1 real begin_task_dispatch + 1 validate_dispatch_lease + 1 commit_valid = 524 steps.
	for h_val: int in [0, 64, 256, 1024]:
		assert_eq(int(active_steps_by_h[h_val]), 160 * 22, "OPT3-T17 H=%d: Active queries must execute constant O(A) scan steps" % h_val)
		assert_eq(int(active_steps_by_h[h_val]), int(active_steps_by_h[0]), "OPT3-T17 H=%d: Active scan steps must stay invariant vs H=0" % h_val)
		assert_eq(int(membership_steps_by_h[h_val]), 524, "OPT3-T17 H=%d: Ownership checks must execute constant O(1) lookup steps" % h_val)
		assert_eq(int(membership_steps_by_h[h_val]), int(membership_steps_by_h[0]), "OPT3-T17 H=%d: Ownership lookup steps must stay invariant vs H=0" % h_val)

	print("[OPT3-T17 BENCHMARK] active_us=%s membership_us=%s active_steps=%s member_steps=%s" % [
		JSON.stringify(active_us_by_h),
		JSON.stringify(membership_us_by_h),
		JSON.stringify(active_steps_by_h),
		JSON.stringify(membership_steps_by_h),
	])
	await _teardown_main(ctx)


# ---------------------------------------------------------------------------
# OPT3-T18: Preservation of OPT-1 coalescing, OPT-2 structural cache, and B2-R2 order signals
# ---------------------------------------------------------------------------
func test_opt3_t18_preserves_opt1_opt2_and_b2_r2_contracts_under_history() -> void:
	var ctx: Dictionary = await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var agi: AutonomousGatherInput = ctx["agi"] as AutonomousGatherInput
	var sel: SourceSelectionModel = ctx["sel"] as SourceSelectionModel
	var leader_a: Unit = ctx["leader_a"] as Unit
	var all_sources: Array[ResourceSource] = main.get_test_map().get_all_region_resource_sources()

	_seed_closed_history(board, all_sources[0], 128, WorkTask.State.COMPLETED)
	sel.add_sources(all_sources)
	for rid: StringName in [&"wood", &"stone", &"food"]:
		agi.authorize_selected_category(rid)
	await wait_process_frames(4)

	var signal_order: Array[String] = []
	leader_a.order_finished.connect(func(_o: UnitOrder) -> void: signal_order.append("order_finished"))
	leader_a.order_interruption_cause_committed.connect(func(_o: UnitOrder, _c: int) -> void: signal_order.append("cause_committed"))

	var flushes_before: int = disp.get_flush_execution_count()
	var evals_before: int = disp.get_structural_eligibility_eval_count()
	var hits_before: int = disp.get_structural_eligibility_cache_hit_count()
	var revals_before: int = disp.get_authority_revalidation_count()

	agi.cancel_selected_category(&"wood")
	await wait_process_frames(4)

	assert_eq(disp.get_flush_execution_count() - flushes_before, 1, "T18 OPT-1: Single coalesced flush preserved")
	assert_eq(disp.get_structural_eligibility_eval_count() - evals_before, 8, "T18 OPT-2: Structural evals preserved (=8)")
	assert_eq(disp.get_structural_eligibility_cache_hit_count() - hits_before, 14, "T18 OPT-2: Structural cache hits preserved (=14)")
	assert_eq(disp.get_authority_revalidation_count() - revals_before, 2, "T18 OPT-2: Live authority revalidations preserved (=2)")

	# Verify B2-R2 signal ordering on cancelled active worker if leader_a held wood
	var idx_fin: int = signal_order.find("order_finished")
	var idx_cause: int = signal_order.find("cause_committed")
	if idx_fin != -1:
		assert_true(idx_cause > idx_fin, "T18 B2-R2: order_finished must precede order_interruption_cause_committed")
	_assert_board_matches_full_scan_reference(board, [], main.get_units(), "T18")
	await _teardown_main(ctx)
