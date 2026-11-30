extends TestCase
## Integration tests for R-03B B4 (OBS01 Stage 2A behavioral adversarial coverage,
## OBS02 canonical D03-09 / D03-10 reconciliation, and D-05 calibration parameter coherence):
##
## - OBS01 complementary (real Unit / Board / Dispatcher APIs — NOT direct _current_order/_cancelling_order mutation):
##     A. Stage 0 initial refusal in can_cancel_now() == false
##     B. Late Stage 2A refusal inside cancel() leaving previous order active
##     C. Reentrant _flush_dispatch() triggered by callback during cancel attempt
##     D. Real cancel path where worker_slot_released precedes terminal order_finished
##     E. Concurrent dispatch attempt of another worker (LeaderB) during refusal vs after valid cancel
## - OBS02 canonical §26.3 reconciliation:
##     D03-09: Administrative exclusion persists across D-05 until explicit player reauthorization
##     D03-10: CutAuthorization & cut progress preserved across MoveOrder, D-05 wait, pause, and return
## - §12 D-05 calibration coherence across 3 / 8 / 15 s (existing + subsequently added units) and cooperative pause.

const MAIN_SCENE: PackedScene = preload("res://src/main/main.tscn")
const UNIT_SCENE: PackedScene = preload("res://src/units/unit.tscn")
const Audit := preload("res://tests/framework/regional_conservation_audit.gd")


## Controlled adversarial GatherResourceOrder fixture routed through REAL Unit.issue_community_order()
## and CommunityWorkBoard.DispatchLease (never bypassing Unit authority).
class Stage2AAdversarialGatherOrder extends GatherResourceOrder:
	var refuse_can_cancel_now: bool = false
	var refuse_in_cancel_stage_2a: bool = false
	var on_cancel_attempt: Callable = Callable()
	var cancel_attempt_count: int = 0

	func can_cancel_now() -> bool:
		if refuse_can_cancel_now:
			return false
		return super.can_cancel_now()

	func cancel(movement: UnitMovement, reason: String = REASON_CANCELLED) -> void:
		cancel_attempt_count += 1
		if on_cancel_attempt.is_valid():
			on_cancel_attempt.call()
		if refuse_in_cancel_stage_2a:
			# Controlled Stage 2A late refusal: do NOT finish/mark_cancelled, do NOT release slot.
			return
		super.cancel(movement, reason)


func test_r25_real_dispatch_preserves_individual_cargo_across_personal_move() -> void:
	var ctx := await _boot_main(0.45)
	var main: MainScene = ctx["main"]
	var nav: WorldNavigation = ctx["nav"]
	var leader: Unit = ctx["leader_a"]
	var other: Unit = ctx["leader_b"]
	var board: CommunityWorkBoard = ctx["board"]
	var dispatcher: CommunityTaskDispatcher = ctx["dispatcher"]
	var tree := _find_source(main, &"wood_tree_01")
	var rock := _find_source(main, &"stone_rock_01")
	var load_before_move := leader.get_carry_load()
	assert_true(load_before_move.is_empty(), "Start with a genuinely empty individual load")
	var world := leader.get_world_3d()
	var region: StringName = ctx["region_id"]
	var inventory: SettlementInventory = ctx["inv"]
	var total_before := Audit.capture(get_tree(), world, region, &"wood", inventory)
	var refusal: Array[Dictionary] = []
	tree.amount_changed.connect(func(_source: ResourceSource, _remaining: int, delta: int) -> void:
		if delta >= 0 or not refusal.is_empty():
			return
		var order := leader.get_current_order()
		var revision := leader.get_order_revision()
		var attempted := MoveOrder.new(leader.global_position)
		var admitted := leader.issue_personal_order(attempted)
		refusal.append({
			"admitted": admitted,
			"reason": leader.get_last_order_rejection_reason(),
			"same_order": leader.get_current_order() == order,
			"same_revision": leader.get_order_revision() == revision,
			"reserved": tree.is_worker_reserved(leader),
		})
	)
	await _authorize_wood_and_stone(ctx, tree, rock)
	var task := board.get_active_task_for_source(tree)
	var other_task := board.get_active_task_for_source(rock)
	if not assert_true(task != null and other_task != null and task.assigned_unit == leader and other_task.assigned_unit == other, "Real community orders for both founders"):
		await _teardown_main(ctx)
		return
	var first_order := task.assigned_order
	var worker_revision := leader.get_order_revision()
	var other_order := other_task.assigned_order
	var other_revision := other.get_order_revision()
	var authorization := task.tree_cut_authorization
	var group_id := task.group_id
	var task_id := task.task_id

	Engine.time_scale = 3.0
	var harvested := await _until(func() -> bool: return load_before_move.get_amount(&"wood") > 0, 1800)
	Engine.time_scale = 1.0
	if not assert_true(harvested, "Tree extraction committed legitimately before personal interruption"):
		await _teardown_main(ctx)
		return
	assert_eq(refusal, [{
		"admitted": false, "reason": CommandController.REASON_UNIT_TRANSACTION_LOCKED,
		"same_order": true, "same_revision": true, "reserved": true,
	}], "Real extraction callback proves initial refusal without changing the installed order")
	assert_true(tree.is_worker_reserved(leader))
	assert_eq(task.assigned_order_revision, worker_revision)
	var amount := load_before_move.get_amount(&"wood")
	var weight := load_before_move.get_current_weight()
	var cargo := load_before_move.provenance_snapshot()
	var lots: Dictionary = cargo["ledger"]["lots"]
	assert_gt(weight, 0)
	assert_false(lots.is_empty())
	assert_true(load_before_move.validate_provenance())
	var lot_quantity: int = 0
	for lot_id: StringName in lots:
		var lot: Dictionary = lots[lot_id]
		assert_eq(lot["lot_id"], lot_id)
		assert_eq(lot["unit_id"], leader.get_character_id())
		assert_eq(lot["origin"], CarryProvenanceLedger.FREE_GATHERED)
		assert_eq(lot["resource_id"], &"wood")
		lot_quantity += int(lot["quantity"])
	assert_eq(lot_quantity, amount)
	assert_eq(weight, amount * load_before_move.get_registered_unit_weight(&"wood"))

	var cargo_at_return: Array[Dictionary] = []
	dispatcher.task_assigned.connect(func(assigned: WorkTask, worker: Unit, _order: GatherResourceOrder) -> void:
		if assigned == task and worker == leader:
			cargo_at_return.append(load_before_move.provenance_snapshot())
	)
	var release: Array[bool] = []
	tree.worker_slot_released.connect(func(source: ResourceSource) -> void:
		release.append(not source.is_worker_reserved(leader))
	, CONNECT_ONE_SHOT)

	var destination := nav.snap_to_navmesh(leader.global_position + Vector3(-3.8, 0.0, 2.8))
	var selection: SelectionManager = ctx["sel"]
	var commands: CommandController = ctx["cmd"]
	selection.select_single(leader)
	assert_true(commands.command_at(PickResult.from_ground(destination, Vector3.UP)))
	var move := leader.get_current_order() as MoveOrder
	if not assert_not_null(move, "Real move order installed"):
		await _teardown_main(ctx)
		return
	assert_eq(leader.get_order_revision(), worker_revision + 1)
	assert_eq(first_order.get_interruption_cause(), UnitOrder.InterruptionCause.PERSONAL_MOVE)
	assert_eq(release, [true], "Tree notified exactly one actual release")
	assert_false(tree.is_worker_reserved(leader))
	assert_eq(load_before_move.get_amount(&"wood"), amount)
	assert_eq(load_before_move.get_current_weight(), weight)
	assert_eq(load_before_move.provenance_snapshot(), cargo, "Exact individual lot identities and custody after interruption")

	assert_true(await _until(func() -> bool: return leader.is_personal_wait_timer_active(), 900))
	assert_true(move.is_succeeded())
	assert_false(tree.is_worker_reserved(leader))
	assert_eq(load_before_move.provenance_snapshot(), cargo, "Exact cargo through D-05 at destination")
	assert_true(await _until(func() -> bool: return not cargo_at_return.is_empty(), 600))
	assert_eq(cargo_at_return, [cargo], "Return reacquires the task with identical cargo before further harvesting")
	assert_eq(board.get_active_task_for_source(tree), task)
	assert_eq(task.task_id, task_id)
	assert_eq(task.group_id, group_id)
	assert_eq(task.tree_cut_authorization, authorization)
	assert_true(tree.is_worker_reserved(leader))
	assert_eq(task.assigned_order_revision, worker_revision + 2)
	assert_eq(other.get_current_order(), other_order)
	assert_eq(other.get_order_revision(), other_revision)
	assert_true(rock.is_worker_reserved(other))
	assert_false(board.has_pending_dispatch_lease(task_id))
	assert_false(board.has_pending_dispatch_lease(other_task.task_id))
	assert_eq(dispatcher.get_pending_interruption_classification_count(), 0)
	assert_true(bool(Audit.verify_conservation(total_before, Audit.capture(get_tree(), world, region, &"wood", inventory)).get("ok")))
	await _teardown_main(ctx)


func test_r25_real_dispatch_late_refusal_revalidates_without_disturbing_other_worker() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"]
	var board: CommunityWorkBoard = ctx["board"]
	var dispatcher: CommunityTaskDispatcher = ctx["dispatcher"]
	var leader: Unit = ctx["leader_a"]
	var other: Unit = ctx["leader_b"]
	var tree := _find_source(main, &"wood_tree_01")
	var rock := _find_source(main, &"stone_rock_01")
	await _authorize_wood_and_stone(ctx, tree, rock)
	var task := board.get_active_task_for_source(tree)
	var other_task := board.get_active_task_for_source(rock)
	if not assert_true(task != null and other_task != null and task.assigned_unit == leader and other_task.assigned_unit == other, "Both tasks dispatched through normal APIs"):
		await _teardown_main(ctx)
		return
	var old_order := task.assigned_order
	var revision := leader.get_order_revision()
	var authorization := task.tree_cut_authorization
	var group_id := task.group_id
	var other_order := other_task.assigned_order
	var other_rev := other.get_order_revision()
	var refused := MoveOrder.new(leader.global_position)
	var causes: Array[int] = []
	var release_callbacks: Array[bool] = []
	tree.worker_slot_released.connect(func(source: ResourceSource) -> void:
		dispatcher._flush_dispatch()
		release_callbacks.append(not source.is_worker_reserved(leader) and task.assigned_order == old_order)
	, CONNECT_ONE_SHOT)
	leader.order_finished.connect(func(order: UnitOrder) -> void:
		if order == old_order:
			causes.append(order.get_interruption_cause())
			refused.mark_cancelled(UnitOrder.REASON_CANCELLED)
	, CONNECT_ONE_SHOT)
	leader.order_interruption_cause_committed.connect(func(order: UnitOrder, cause: int) -> void:
		if order == old_order:
			causes.append(cause)
	)
	assert_false(leader.issue_personal_order(refused), "Successor invalidated inside real terminal callback")
	assert_eq(leader.get_last_order_rejection_reason(), "order_not_pending")
	assert_eq(causes, [UnitOrder.InterruptionCause.NONE, UnitOrder.InterruptionCause.ADMIN_CANCEL])
	assert_eq(release_callbacks, [true], "Reentrant dispatch retains the correlation while real release happens")
	assert_eq(leader.get_order_revision(), revision + 1, "Only retirement of the predecessor advances the revision")
	assert_null(leader.get_current_order())
	assert_false(leader.is_personal_wait_timer_active())
	await wait_process_frames(4)
	assert_eq(board.get_active_task_for_source(tree), task)
	assert_eq(task.group_id, group_id)
	assert_eq(task.tree_cut_authorization, authorization)
	assert_true(task.excluded_unit_ids.has(leader.get_instance_id()))
	assert_false(tree.is_worker_reserved(leader))
	assert_eq(other.get_current_order(), other_order)
	assert_eq(other.get_order_revision(), other_rev)
	assert_true(rock.is_worker_reserved(other))
	assert_false(board.has_pending_dispatch_lease(task.task_id))
	assert_false(board.has_pending_dispatch_lease(other_task.task_id))
	assert_eq(dispatcher.get_pending_interruption_classification_count(), 0)
	await _teardown_main(ctx)


func _authorize_wood_and_stone(ctx: Dictionary, tree: ResourceSource, rock: ResourceSource) -> void:
	var leader: Unit = ctx["leader_a"]
	var other: Unit = ctx["leader_b"]
	var input: AutonomousGatherInput = ctx["gi"]
	var selection: SourceSelectionModel = ctx["source_model"]
	leader.global_position = tree.global_position + Vector3(-2.4, 0.0, 0.0)
	other.global_position = rock.global_position + Vector3(-2.4, 0.0, 0.0)
	selection.add_sources([tree, rock])
	assert_true(bool(input.authorize_selected_category(&"wood").get("ok")))
	assert_true(bool(input.authorize_selected_category(&"stone").get("ok")))
	await wait_process_frames(5)


func before_each() -> void:
	Engine.physics_ticks_per_second = 120
	Engine.time_scale = 1.0


func after_each() -> void:
	Engine.physics_ticks_per_second = 60
	Engine.time_scale = 1.0
	if get_tree() != null:
		get_tree().paused = false


func _boot_main(wait_sec: float = 0.16) -> Dictionary:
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
		"sel": main.get_selection_manager(),
		"gi": gi,
		"source_model": gi.get_source_selection_model() if gi != null else null,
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


func _install_adversarial_community_order(
	board: CommunityWorkBoard,
	task: WorkTask,
	unit: Unit,
	adv_ord: Stage2AAdversarialGatherOrder
) -> bool:
	var lease: CommunityWorkBoard.DispatchLease = board.begin_task_dispatch(task, unit)
	assert_not_null(lease, "Real DispatchLease created by CommunityWorkBoard")
	var ok: bool = unit.issue_community_order(adv_ord, lease)
	if not ok:
		return false
	assert_true(board.commit_task_dispatch(lease), "Real DispatchLease committed")
	task.assigned_unit = unit
	task.assigned_order = adv_ord
	task.assigned_order_revision = unit.get_order_revision()
	task.state = WorkTask.State.IN_PROGRESS
	board.notify_task_updated(task)
	return true


# ==============================================================================
# OBS01 COMPLEMENTAR — Stage 2A Behavioral Adversarial Coverage (Cases A..E)
# ==============================================================================
func test_obs01_stage2a_adversarial_real_apis_cases_a_to_e() -> void:
	var ctx := await _boot_main(0.25)
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var inv: SettlementInventory = ctx["inv"] as SettlementInventory
	var camp: CampStorageZone = ctx["camp"] as CampStorageZone
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var world: World3D = main.get_world_3d()
	var region_id: StringName = ctx["region_id"] as StringName
	var tree: ResourceSource = _find_source(main, &"wood_tree_01")
	var rock: ResourceSource = _find_source(main, &"stone_rock_01")
	var bush: ResourceSource = _find_source(main, &"food_bush_01")
	var uid_a: int = leader_a.get_instance_id()

	var snap_wood_0 := Audit.capture(get_tree(), world, region_id, &"wood", inv)
	var snap_stone_0 := Audit.capture(get_tree(), world, region_id, &"stone", inv)

	# Keep LeaderB idle near tree to test concurrent dispatch attempts (Case E)!
	leader_a.global_position = tree.global_position + Vector3(-1.4, 0.0, 0.0)
	leader_b.global_position = tree.global_position + Vector3(1.5, 0.0, 0.0)
	var reg := board.register_gather_task(tree)
	var task: WorkTask = reg["task"] as WorkTask
	var orig_auth: GatherResourceOrder.CutAuthorization = task.tree_cut_authorization
	assert_not_null(orig_auth)

	var adv_ord := Stage2AAdversarialGatherOrder.new(tree, camp, inv, -1.0, -1.0, true, region_id, orig_auth)
	assert_true(_install_adversarial_community_order(board, task, leader_a, adv_ord), "Real community install of adversarial GatherResourceOrder succeeds")
	await wait_physics_frames(2)

	var rev0: int = leader_a.get_order_revision()
	assert_eq(leader_a.get_current_order(), adv_ord)
	assert_eq(task.assigned_order_revision, rev0)
	assert_true(tree.is_worker_reserved(leader_a), "OBS01: LeaderA holds effective reservation on tree")
	assert_false(tree.is_worker_reserved(leader_b), "OBS01: LeaderB has no reservation on tree")
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.COMMUNITY_WORKING)

	# ------------------------------------------------------------------
	# CASE A: Initial refusal in can_cancel_now() == false (Stage 0)
	# ------------------------------------------------------------------
	adv_ord.refuse_can_cancel_now = true
	var mv_a := MoveOrder.new(leader_a.global_position + Vector3(-3.0, 0.0, 0.0))
	assert_false(leader_a.issue_personal_order(mv_a), "Case A: Stage 0 can_cancel_now() refusal rejects MoveOrder")
	leader_a.cancel_current_order(UnitOrder.REASON_CANCELLED)
	assert_eq(leader_a.get_current_order(), adv_ord, "Case A: Stage 0 can_cancel_now() refusal keeps order active on admin cancel")
	assert_eq(adv_ord.cancel_attempt_count, 0, "Case A: cancel() never called when Stage 0 refuses")
	assert_eq(leader_a.get_current_order(), adv_ord, "Case A: previous order remains owner")
	assert_eq(leader_a.get_order_revision(), rev0, "Case A: _order_revision strictly unchanged")
	assert_eq(task.assigned_order_revision, rev0, "Case A: task revision unchanged")
	assert_eq(task.assigned_unit, leader_a, "Case A: task assignment preserved")
	assert_eq(task.tree_cut_authorization, orig_auth, "Case A: CutAuthorization preserved")
	assert_true(tree.is_worker_reserved(leader_a), "Case A: effective reservation preserved")
	assert_false(task.excluded_unit_ids.has(uid_a), "Case A: zero exclusion created")
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.COMMUNITY_WORKING)
	assert_false(leader_a.is_personal_wait_timer_active(), "Case A: D-05 never started")
	assert_false(board.has_pending_dispatch_lease(task.task_id), "Case A: zero orphan DispatchLease")
	assert_eq(disp.get_pending_interruption_classification_count(), 0, "Case A: zero orphan pending classification")
	adv_ord.refuse_can_cancel_now = false

	# ------------------------------------------------------------------
	# CASE B + C + E: Late Stage 2A refusal inside cancel() + reentrant _flush_dispatch() + idle LeaderB
	# ------------------------------------------------------------------
	adv_ord.refuse_in_cancel_stage_2a = true
	var flushed_in_stage2a := [false]
	adv_ord.on_cancel_attempt = func() -> void:
		flushed_in_stage2a[0] = true
		disp._flush_dispatch()

	var mv_b := MoveOrder.new(leader_a.global_position + Vector3(-3.0, 0.0, 0.0))
	assert_false(leader_a.issue_personal_order(mv_b), "Case B/C/E: late Stage 2A refusal rejects MoveOrder cleanly")
	assert_true(flushed_in_stage2a[0], "Case C: reentrant _flush_dispatch() ran inside Stage 2 cancel attempt")
	assert_eq(adv_ord.cancel_attempt_count, 1)
	assert_eq(leader_a.get_current_order(), adv_ord, "Case B: previous order remains active owner")
	assert_eq(leader_a.get_order_revision(), rev0, "Case B: _order_revision strictly unchanged on Stage 2A refusal")
	assert_eq(task.assigned_order_revision, rev0, "Case B: WorkTask.assigned_order_revision coherent")
	assert_eq(task.assigned_unit, leader_a, "Case B/C: task assignment preserved during reentrant flush")
	assert_null(leader_b.get_current_order(), "Case E: zero double-dispatch to idle LeaderB during Stage 2A refusal")
	assert_true(tree.is_worker_reserved(leader_a), "Case B: LeaderA keeps effective reservation")
	assert_false(tree.is_worker_reserved(leader_b), "Case E: LeaderB did not acquire reservation")
	assert_eq(task.tree_cut_authorization, orig_auth, "Case B: CutAuthorization intact")
	assert_false(task.excluded_unit_ids.has(uid_a), "Case B: zero exclusion on uncommitted interruption")
	assert_eq(adv_ord.get_interruption_cause(), UnitOrder.InterruptionCause.NONE, "Case B: zero interruption cause committed")
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.COMMUNITY_WORKING)
	assert_false(leader_a.is_personal_wait_timer_active(), "Case B: D-05 not started on rejected MoveOrder")
	assert_false(board.has_pending_dispatch_lease(task.task_id), "Case B: zero orphan DispatchLease")
	assert_eq(disp.get_pending_interruption_classification_count(), 0, "Case B: zero orphan pending classification")

	# Also verify late Stage 2A refusal on cancel_current_order() with reentrant flush!
	flushed_in_stage2a[0] = false
	leader_a.cancel_current_order(UnitOrder.REASON_CANCELLED)
	assert_true(flushed_in_stage2a[0], "Case B (admin): Stage 2A refusal ran reentrant flush")
	assert_eq(leader_a.get_current_order(), adv_ord)
	assert_eq(leader_a.get_order_revision(), rev0, "Case B (admin): _order_revision strictly unchanged")
	assert_eq(task.assigned_unit, leader_a)
	assert_null(leader_b.get_current_order(), "Case E (admin): LeaderB not double-dispatched")
	assert_true(tree.is_worker_reserved(leader_a))
	assert_false(task.excluded_unit_ids.has(uid_a))
	assert_eq(disp.get_pending_interruption_classification_count(), 0)

	# ------------------------------------------------------------------
	# CASE D + E: Real Stage 2B cancel where worker_slot_released precedes order_finished
	#             (MoveOrder -> PERSONAL_MOVE + legitimate LeaderB takeover)
	# ------------------------------------------------------------------
	adv_ord.refuse_in_cancel_stage_2a = false
	adv_ord.on_cancel_attempt = Callable()
	var slot_cb_fired := [false]
	var slot_cb := func(_s: ResourceSource) -> void:
		if not slot_cb_fired[0]:
			slot_cb_fired[0] = true
			disp._flush_dispatch()
	tree.worker_slot_released.connect(slot_cb)
	assert_true(leader_a.issue_personal_order(MoveOrder.new(leader_a.global_position)), "Case D: real MoveOrder succeeds once Stage 2A refusal lifts")
	tree.worker_slot_released.disconnect(slot_cb)
	disp._flush_dispatch()

	assert_true(slot_cb_fired[0], "Case D: worker_slot_released fired before order_finished and triggered reentrant flush")
	assert_false(tree.is_worker_reserved(leader_a), "Case D: LeaderA reservation released")
	assert_eq(adv_ord.get_interruption_cause(), UnitOrder.InterruptionCause.PERSONAL_MOVE)
	assert_false(task.excluded_unit_ids.has(uid_a), "Case D: PERSONAL_MOVE creates zero exclusion")
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.PERSONAL_POST_MOVE_WAIT, "Case D: LeaderA entered D-05 wait cleanly")
	assert_eq(task.assigned_unit, leader_b, "Case E: LeaderB legitimately assumed tree after Stage 2B completion")
	assert_true(tree.is_worker_reserved(leader_b), "Case E: LeaderB holds effective reservation on tree")
	assert_eq(task.tree_cut_authorization, orig_auth, "Case D/E: CutAuthorization preserved")
	assert_false(board.has_pending_dispatch_lease(task.task_id))
	assert_eq(disp.get_pending_interruption_classification_count(), 0)

	disp.cancel_tasks_for_sources([tree], &"wood")
	leader_a.cancel_current_order()
	leader_b.cancel_current_order()
	await wait_process_frames(2)

	# Case D (PERSONAL_OTHER) + Case E: worker_slot_released flush on stone_rock_01 preserves PERSONAL_OTHER exclusion and personal successor
	leader_a.global_position = rock.global_position + Vector3(-1.5, 0.0, 0.0)
	leader_b.global_position = rock.global_position + Vector3(3.0, 0.0, 0.0)
	var reg_r := board.register_gather_task(rock)
	var task_r: WorkTask = reg_r["task"] as WorkTask
	disp._flush_dispatch()
	assert_eq(task_r.assigned_unit, leader_a)
	assert_true(rock.is_worker_reserved(leader_a))
	var comm_r: UnitOrder = leader_a.get_current_order()
	var slot_cb_r_fired := [false]
	var slot_cb_r := func(_s: ResourceSource) -> void:
		if not slot_cb_r_fired[0]:
			slot_cb_r_fired[0] = true
			disp._flush_dispatch()
	rock.worker_slot_released.connect(slot_cb_r)
	var personal_bush := GatherResourceOrder.new(bush, camp, inv, -1.0, -1.0, true, region_id)
	assert_true(leader_a.issue_personal_order(personal_bush))
	rock.worker_slot_released.disconnect(slot_cb_r)
	disp._flush_dispatch()

	assert_true(slot_cb_r_fired[0])
	assert_false(rock.is_worker_reserved(leader_a), "Case D (PERSONAL_OTHER): old rock reservation released")
	assert_eq(comm_r.get_interruption_cause(), UnitOrder.InterruptionCause.PERSONAL_OTHER)
	assert_true(task_r.excluded_unit_ids.has(uid_a), "Case D (PERSONAL_OTHER): exclusion preserved across slot-release flush")
	assert_eq(leader_a.get_current_order(), personal_bush, "Case D (PERSONAL_OTHER): personal successor uncorrupted")
	assert_eq(task_r.assigned_unit, leader_b, "Case E (PERSONAL_OTHER): LeaderB legitimately took rock")
	assert_true(rock.is_worker_reserved(leader_b))
	assert_eq(disp.get_pending_interruption_classification_count(), 0)

	leader_a.cancel_current_order()
	disp.cancel_tasks_for_sources([rock], &"stone")
	await wait_process_frames(2)

	assert_true(bool(Audit.verify_conservation(snap_wood_0, Audit.capture(get_tree(), world, region_id, &"wood", inv)).get("ok", false)), "OBS01 Stage2A: D0-A04 wood conservation holds")
	assert_true(bool(Audit.verify_conservation(snap_stone_0, Audit.capture(get_tree(), world, region_id, &"stone", inv)).get("ok", false)), "OBS01 Stage2A: D0-A04 stone conservation holds")
	await _teardown_main(ctx)


# ==============================================================================
# OBS02 — Canonical D03-09 (Admin Exclusion) & D03-10 (CutAuthorization Preservation)
# ==============================================================================
func test_obs02_canonical_d03_09_admin_exclusion_and_d03_10_cut_auth_preservation() -> void:
	var ctx := await _boot_main(0.18)
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var gi: AutonomousGatherInput = ctx["gi"] as AutonomousGatherInput
	var model: SourceSelectionModel = ctx["source_model"] as SourceSelectionModel
	var inv: SettlementInventory = ctx["inv"] as SettlementInventory
	var camp: CampStorageZone = ctx["camp"] as CampStorageZone
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var region_id: StringName = ctx["region_id"] as StringName
	var tree: ResourceSource = _find_source(main, &"wood_tree_01")
	var rock: ResourceSource = _find_source(main, &"stone_rock_01")
	var bush: ResourceSource = _find_source(main, &"food_bush_01")
	var uid_a: int = leader_a.get_instance_id()

	# Keep LeaderB busy so LeaderA is the only available worker for tree.
	leader_b.personal_post_move_wait_sec = 20.0
	assert_true(leader_b.issue_personal_order(MoveOrder.new(leader_b.global_position)))

	# ------------------------------------------------------------------
	# D03-10 (canonical §26.3): CutAuthorization + cut progress preserved across MoveOrder, D-05 wait, pause, and return
	# ------------------------------------------------------------------
	tree.set_gather_cycle_timings(0.25, 0.0)
	leader_a.global_position = tree.global_position + Vector3(-1.5, 0.0, 0.0)
	model.select_single(tree)
	assert_true(bool(gi.authorize_selected_category(&"wood").get("ok", false)))
	await wait_process_frames(2)
	var task_tree: WorkTask = board.get_active_task_for_source(tree)
	assert_not_null(task_tree)
	assert_eq(task_tree.assigned_unit, leader_a)
	var auth_10: GatherResourceOrder.CutAuthorization = task_tree.tree_cut_authorization
	assert_not_null(auth_10)
	assert_true(auth_10.is_valid_for(tree))

	Engine.time_scale = 3.0
	assert_true(await _until(func() -> bool: return tree.is_worker_reserved(leader_a) and tree.get_tree_cut_progress_sec() > 0.1, 900), "D03-10: chopping progress started")
	Engine.time_scale = 1.0
	var cut_before_move: float = tree.get_tree_cut_progress_sec()
	assert_gt(cut_before_move, 0.1)

	# Interrupt with personal MoveOrder -> enters D-05 wait -> pause/resume -> natural return!
	assert_true(leader_a.issue_personal_order(MoveOrder.new(leader_a.global_position)))
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.PERSONAL_POST_MOVE_WAIT)
	assert_false(tree.is_worker_reserved(leader_a), "D03-10: reservation released during wait")
	assert_eq(task_tree.tree_cut_authorization, auth_10, "D03-10: CutAuthorization identity preserved during wait")
	assert_true(auth_10.is_valid_for(tree), "D03-10: CutAuthorization still valid during wait")
	assert_true(is_equal_approx(tree.get_tree_cut_progress_sec(), cut_before_move), "D03-10: cut progress frozen intact during D-05 wait")

	get_tree().paused = true
	await get_tree().create_timer(0.12, true).timeout
	assert_eq(task_tree.tree_cut_authorization, auth_10, "D03-10: CutAuthorization preserved during pause")
	assert_true(auth_10.is_valid_for(tree))
	get_tree().paused = false

	await get_tree().create_timer(0.28).timeout
	await wait_process_frames(3)
	await wait_physics_frames(2)
	assert_eq(task_tree.assigned_unit, leader_a, "D03-10: LeaderA returned to same tree")
	assert_eq(task_tree.tree_cut_authorization, auth_10, "D03-10: exact same CutAuthorization reused on return")
	assert_true(auth_10.is_valid_for(tree))
	assert_true(tree.is_worker_reserved(leader_a), "D03-10: reservation re-acquired on return")
	assert_true(tree.get_tree_cut_progress_sec() >= cut_before_move, "D03-10: cut progress not lost on return")

	# ------------------------------------------------------------------
	# D03-09 (canonical §26.3): Administrative exclusion persists across D-05 until explicit reauthorization
	# ------------------------------------------------------------------
	leader_a.cancel_current_order(UnitOrder.REASON_CANCELLED)
	await wait_process_frames(3)
	assert_null(leader_a.get_current_order(), "D03-09: administrative cancel cleared active order")
	assert_true(task_tree.excluded_unit_ids.has(uid_a), "D03-09: ADMIN_CANCEL records persistent exclusion")
	assert_null(task_tree.assigned_unit)

	# Subsequent MoveOrder + natural D-05 expiration MUST NOT clear administrative exclusion!
	assert_true(leader_a.issue_personal_order(MoveOrder.new(leader_a.global_position)))
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.PERSONAL_POST_MOVE_WAIT)
	await get_tree().create_timer(0.28).timeout
	await wait_process_frames(3)
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.COMMUNITY_FREE)
	assert_true(task_tree.excluded_unit_ids.has(uid_a), "D03-09: administrative exclusion persists after D-05 expiration")
	assert_null(task_tree.assigned_unit, "D03-09: LeaderA remains excluded until explicit player reauthorization")

	# Explicit player reauthorization clears exclusion and admits LeaderA again.
	# Drive to BLOCKED_REAUTHORIZATION first by also excluding LeaderB so HUD reauthorization path is exercised.
	leader_b.cancel_current_order()
	disp._flush_dispatch()
	if task_tree.assigned_unit == leader_b:
		leader_b.cancel_current_order()
		disp._flush_dispatch()
	await wait_process_frames(2)
	assert_true(task_tree.is_blocked_reauthorization(), "D03-09: task legitimately BLOCKED_REAUTHORIZATION")
	leader_b.issue_personal_order(MoveOrder.new(leader_b.global_position))

	model.select_single(tree)
	assert_true(bool(gi.authorize_selected_category(&"wood").get("ok", false)), "D03-09: explicit player reauthorization succeeds")
	await wait_process_frames(3)
	assert_false(task_tree.is_blocked_reauthorization())
	assert_false(task_tree.excluded_unit_ids.has(uid_a), "D03-09: explicit reauthorization clears administrative exclusion")
	assert_eq(task_tree.assigned_unit, leader_a, "D03-09: LeaderA legitimately dispatched after explicit reauthorization")

	disp.cancel_tasks_for_sources([tree], &"wood")
	await wait_process_frames(2)

	# Complementary B0-Q05 B check (distinct from D03-09): PERSONAL_OTHER also excludes worker
	leader_a.global_position = rock.global_position + Vector3(-1.5, 0.0, 0.0)
	var reg_r := board.register_gather_task(rock)
	var task_r: WorkTask = reg_r["task"] as WorkTask
	disp._flush_dispatch()
	assert_eq(task_r.assigned_unit, leader_a)
	assert_true(leader_a.issue_personal_order(GatherResourceOrder.new(bush, camp, inv, -1.0, -1.0, true, region_id)))
	assert_true(task_r.excluded_unit_ids.has(uid_a), "B0-Q05 B (separate from D03-09): PERSONAL_OTHER excludes worker")
	leader_a.cancel_current_order()
	disp.cancel_tasks_for_sources([rock], &"stone")

	await _teardown_main(ctx)


# ==============================================================================
# §12 — D-05 Calibration Parameter Coherence (3 / 8 / 15 s) & Cooperative Pause
# ==============================================================================
func test_b4_d05_calibration_values_propagation_and_pause_instrument() -> void:
	var ctx := await _boot_main(Unit.DEFAULT_EXPERIMENTAL_POST_MOVE_WAIT_SEC)
	var main: MainScene = ctx["main"] as MainScene
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit

	# D-05 R2 default reaches the existing and future units.
	assert_true(is_equal_approx(main.experimental_personal_post_move_wait_sec, 10.0), "Default MainScene wait == 10.0 s")
	assert_true(is_equal_approx(leader_a.personal_post_move_wait_sec, 10.0))
	assert_true(is_equal_approx(leader_b.personal_post_move_wait_sec, 10.0))
	assert_false(leader_a.has_personal_wait_timer(), "Zero D-05 Timer at startup")
	assert_false(main.use_d2_2_hud, "use_d2_2_hud == false preserved")

	# Verify propagation across all three experimental candidates (3, 8, 15 s)
	for candidate: float in Unit.EXPERIMENTAL_POST_MOVE_WAIT_OPTIONS_SEC:
		main.set_experimental_personal_post_move_wait_sec(candidate)
		assert_true(is_equal_approx(main.experimental_personal_post_move_wait_sec, candidate), "MainScene property synchronized for %.1f s" % candidate)
		assert_true(is_equal_approx(leader_a.personal_post_move_wait_sec, candidate), "LeaderA wait == %.1f s" % candidate)
		assert_true(is_equal_approx(leader_b.personal_post_move_wait_sec, candidate), "LeaderB wait == %.1f s" % candidate)

	# Verify subsequently added Founding House unit inherits active experimental duration (15.0 s)
	var extra_founder: Unit = UNIT_SCENE.instantiate() as Unit
	extra_founder.name = "ExtraFounderB4"
	var def := CharacterDefinition.new()
	def.character_id = &"extra_founder_b4"
	def.display_name = "Descendente B4"
	def.house_affiliation = CharacterDefinition.HouseAffiliation.FOUNDING_HOUSE
	def.founding_house_origin = CharacterDefinition.FoundingHouseOrigin.DIRECT_DESCENDANT
	def.age_stage = CharacterDefinition.AgeStage.ADULT
	extra_founder.definition = def
	main.get_node("Units").add_child(extra_founder)
	assert_true(is_equal_approx(extra_founder.personal_post_move_wait_sec, 15.0), "Subsequently added unit inherits active experimental wait == 15.0 s")
	assert_false(extra_founder.has_personal_wait_timer(), "Lazy timer not created on add_child")

	# Verify cooperative D2SimulationPauseController pauses & resumes D-05 Timer cleanly
	main.set_experimental_personal_post_move_wait_sec(0.25)
	assert_true(leader_a.issue_personal_order(MoveOrder.new(leader_a.global_position)))
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.PERSONAL_POST_MOVE_WAIT)
	var pause_ctrl := D2SimulationPauseController.new()
	main.add_child(pause_ctrl)
	pause_ctrl.configure(main.get_node("RtsCameraRig") as RtsCameraRig, main.get_economy_clock())
	assert_true(pause_ctrl.request_pause(D2SimulationPauseController.REASON_HUD_PAUSE), "Cooperative pause engages")
	assert_true(get_tree().paused)
	var left_before: float = leader_a.get_personal_wait_time_left()
	await get_tree().create_timer(0.32, true).timeout
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.PERSONAL_POST_MOVE_WAIT, "D-05 does not expire during cooperative pause longer than wait_sec")
	assert_true(absf(leader_a.get_personal_wait_time_left() - left_before) <= 0.03, "D-05 remaining time frozen during pause")
	assert_true(pause_ctrl.release_pause(D2SimulationPauseController.REASON_HUD_PAUSE), "Cooperative pause releases cleanly")
	assert_false(get_tree().paused)
	await get_tree().create_timer(0.35, true).timeout
	await wait_process_frames(3)
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.COMMUNITY_FREE, "D-05 expires using remaining simulated time after unpause")
	pause_ctrl.unbind()
	pause_ctrl.queue_free()

	await _teardown_main(ctx)
