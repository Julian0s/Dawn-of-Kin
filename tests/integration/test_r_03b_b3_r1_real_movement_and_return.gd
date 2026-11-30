extends TestCase
## Integration test for R-03B B3-R1 (Part D):
## Full end-to-end playable RTS cycle on real MainScene with provenance enabled:
##   1. Authorize wood_tree_01 via real AutonomousGatherInput -> COMMUNITY_WORKING
##   2. Select founder via SelectionManager and command distant navigable ground destination via CommandController
##   3. Real physical movement across navigation (no teleport, no premature D-05 during travel) -> arrival SUCCEEDED
##   4. D-05 wait starts strictly AFTER arrival (PERSONAL_POST_MOVE_WAIT, timer active, zero premature dispatch, zero exclusion)
##   5. Natural Godot Timer expiration (NO manual _on_personal_wait_timeout call) -> event-driven return to SAME tree
##   6. Real physical approach + slot acquisition + actual wood cut resumption + RegionalConservationAudit (D0-A04).

const MAIN_SCENE: PackedScene = preload("res://src/main/main.tscn")
const Audit := preload("res://tests/framework/regional_conservation_audit.gd")


func before_each() -> void:
	Engine.physics_ticks_per_second = 120
	Engine.time_scale = 1.0


func after_each() -> void:
	Engine.physics_ticks_per_second = 60
	Engine.time_scale = 1.0


func _until(predicate: Callable, max_frames: int = 3600) -> bool:
	for _i: int in range(max_frames):
		if predicate.call():
			return true
		await wait_physics_frames(1)
	return predicate.call()


func _find_source(main: MainScene, sid: StringName) -> ResourceSource:
	for s: ResourceSource in main.get_test_map().get_resource_sources():
		if s.get_source_id() == sid:
			return s
	return null


func test_real_command_controller_move_arrival_d05_wait_and_automatic_same_task_resumption() -> void:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_test_child(vp)

	# Use a real non-zero D-05 duration (0.35 s) preserving MainScene's 10.0 s default in production.
	var main: MainScene = MAIN_SCENE.instantiate() as MainScene
	main.use_provenance_economy = true
	main.automatic_cancellation_recovery = true
	main.use_d2_2_hud = false
	main.experimental_personal_post_move_wait_sec = 0.35
	vp.add_child(main)
	for founder: Unit in main.get_units():
		founder.set_automatic_work_return(true)
	await wait_process_frames(2)
	await wait_physics_frames(2)

	var nav: WorldNavigation = main.get_test_map().get_navigation()
	assert_true(await _until(func() -> bool: return nav.is_navigation_ready(), 360), "Navigation ready")

	var board: CommunityWorkBoard = main.get_community_work_board()
	var disp: CommunityTaskDispatcher = main.get_community_task_dispatcher()
	var cmd: CommandController = main.get_command_controller()
	var sel: SelectionManager = main.get_selection_manager()
	var gi: AutonomousGatherInput = main.get_input_controller() as AutonomousGatherInput
	var model: SourceSelectionModel = gi.get_source_selection_model()
	var inv: SettlementInventory = main.get_settlement_inventory()
	var world: World3D = main.get_world_3d()
	var region_id: StringName = main.get_construction_manager().get_region_id()
	var leader_a: Unit = main.get_node("Units/LeaderA") as Unit
	var leader_b: Unit = main.get_node("Units/LeaderB") as Unit
	var tree: ResourceSource = _find_source(main, &"wood_tree_01")
	assert_not_null(tree)

	# Speed up tree cutting timings slightly so Phase 1 & Phase 6 work resumption are deterministic within test budget,
	# while preserving real movement speed & real navigation.
	tree.set_gather_cycle_timings(0.25, 0.0)

	# Keep LeaderB occupied on a personal move away from tree so LeaderA works tree alone.
	leader_b.personal_post_move_wait_sec = 30.0
	sel.select_single(leader_b)
	assert_true(cmd.command_at(PickResult.from_ground(Vector3(-12.0, 0.0, -10.0), Vector3.UP)))
	await wait_process_frames(1)

	# ------------------------------------------------------------------
	# FASE 1 — Trabalho comunitário (autorização legítima + atribuição)
	# ------------------------------------------------------------------
	leader_a.global_position = tree.global_position + Vector3(-2.4, 0.0, 0.0)
	model.select_single(tree)
	var auth_res: Dictionary = gi.authorize_selected_category(&"wood")
	assert_true(bool(auth_res.get("ok", false)), "Fase 1: Legitimate wood authorization succeeds")
	assert_true(await _until(func() -> bool:
		var t: WorkTask = board.get_active_task_for_source(tree)
		return t != null and t.assigned_unit == leader_a and leader_a.get_control_mode() == UnitControlState.ControlMode.COMMUNITY_WORKING
	, 600), "Fase 1: LeaderA dispatched to wood_tree_01 (COMMUNITY_WORKING)")

	var task: WorkTask = board.get_active_task_for_source(tree)
	var orig_task_id: int = task.task_id
	var orig_group_id: int = task.group_id
	var orig_auth := task.tree_cut_authorization
	var first_order: UnitOrder = task.assigned_order
	var first_rev: int = leader_a.get_order_revision()
	assert_not_null(orig_auth)
	assert_not_null(first_order)
	assert_eq(task.assigned_order_revision, first_rev, "Fase 1: task revision coherent with unit")

	# Wait for real cut progress to begin before interrupting and prove effective reservation possession (OBS01).
	Engine.time_scale = 3.0
	assert_true(await _until(func() -> bool: return tree.is_worker_reserved(leader_a) and tree.get_tree_cut_progress_sec() > 0.0, 900), "Fase 1: tree chopping started with effective reservation")
	Engine.time_scale = 1.0
	assert_true(tree.is_worker_reserved(leader_a), "Fase 1 (OBS01): LeaderA holds effective reservation on wood_tree_01")
	var snap_wood_0 := Audit.capture(get_tree(), world, region_id, &"wood", inv)
	assert_true(bool(snap_wood_0.get("ok", false)))

	# ------------------------------------------------------------------
	# FASE 2 — Comando real do jogador via SelectionManager + CommandController
	# ------------------------------------------------------------------
	var pos_at_command: Vector3 = leader_a.global_position
	var dest_target := pos_at_command + Vector3(-3.8, 0.0, 2.8)
	var nav_dest: Vector3 = nav.snap_to_navmesh(dest_target)
	assert_gt(Vector2(pos_at_command.x, pos_at_command.z).distance_to(Vector2(nav_dest.x, nav_dest.z)), 2.5, "Fase 2: destination clearly distinct (> 2.5 m)")

	sel.select_single(leader_a)
	var cmd_ok: bool = cmd.command_at(PickResult.from_ground(nav_dest, Vector3.UP))
	assert_true(cmd_ok, "Fase 2: CommandController accepted real ground MoveOrder")
	var move_ord: MoveOrder = leader_a.get_current_order() as MoveOrder
	assert_not_null(move_ord, "Fase 2: MoveOrder installed")
	assert_false(move_ord.is_finished(), "Fase 2: MoveOrder MUST NOT finish synchronously at origin")
	assert_eq(leader_a.get_control_mode(), UnitControlState.ControlMode.PERSONAL_ACTIVE, "Fase 2: PERSONAL_ACTIVE")
	assert_eq(first_order.get_interruption_cause(), UnitOrder.InterruptionCause.PERSONAL_MOVE, "Fase 2: old gather interrupted by PERSONAL_MOVE")
	assert_false(tree.is_worker_reserved(leader_a), "Fase 2 (OBS01): prior reservation effectively released upon interruption")
	assert_false(leader_a.is_personal_wait_timer_active(), "Fase 2: D-05 timer MUST NOT start upon issuing command")
	assert_false(task.excluded_unit_ids.has(leader_a.get_instance_id()), "Fase 2: zero permanent exclusion on MoveOrder")

	# ------------------------------------------------------------------
	# FASE 3 — Deslocamento físico real (sem teletransporte)
	# ------------------------------------------------------------------
	var saw_wait_during_move: bool = false
	var saw_reassigned_during_move: bool = false
	var saw_reserved_during_move: bool = false
	var arrived: bool = false
	var step_frames: int = 0
	var wait_started_on_arrival: bool = false

	# Keep real simulation rate (1.0) during travel & wait so native Timer measures authentic simulation time!
	while step_frames < 1800:
		await wait_physics_frames(1)
		step_frames += 1
		if not move_ord.is_finished():
			if leader_a.is_personal_wait_timer_active() or leader_a.get_control_mode() == UnitControlState.ControlMode.PERSONAL_POST_MOVE_WAIT:
				saw_wait_during_move = true
			if task.assigned_unit != null:
				saw_reassigned_during_move = true
			if tree.is_worker_reserved(leader_a):
				saw_reserved_during_move = true
		else:
			arrived = true
			wait_started_on_arrival = (leader_a.get_control_mode() == UnitControlState.ControlMode.PERSONAL_POST_MOVE_WAIT)
			break

	assert_true(arrived, "Fase 3: real MoveOrder finished within navigation timeout")
	assert_false(saw_wait_during_move, "Fase 3/4: D-05 wait NEVER started before arrival")
	assert_false(saw_reassigned_during_move, "Fase 3: zero premature community order while moving")
	assert_false(saw_reserved_during_move, "Fase 3 (OBS01): zero premature reservation during personal move")
	assert_true(move_ord.is_succeeded(), "Fase 3: MoveOrder SUCCEEDED")
	var pos_at_arrival: Vector3 = leader_a.global_position
	var traveled_dist: float = Vector2(pos_at_command.x, pos_at_command.z).distance_to(Vector2(pos_at_arrival.x, pos_at_arrival.z))
	var remaining_to_dest: float = Vector2(pos_at_arrival.x, pos_at_arrival.z).distance_to(Vector2(nav_dest.x, nav_dest.z))
	assert_gt(traveled_dist, 2.5, "Fase 3: real physical displacement occurred (> 2.5 m, dist=%.2f m)" % traveled_dist)
	assert_lt(remaining_to_dest, 0.85, "Fase 3: arrived within navigation tolerance (< 0.85 m, err=%.2f m)" % remaining_to_dest)

	# ------------------------------------------------------------------
	# FASE 4 — Espera D-05 iniciada estritamente pós-chegada
	# ------------------------------------------------------------------
	assert_true(wait_started_on_arrival, "Fase 4: transitioned to PERSONAL_POST_MOVE_WAIT upon arrival")
	assert_null(leader_a.get_current_order(), "Fase 4: current order is null during wait")
	assert_eq(leader_a.get_state(), Unit.State.IDLE, "Fase 4: unit state IDLE during wait")
	assert_false(tree.is_worker_reserved(leader_a), "Fase 4 (OBS01): zero premature reservation during D-05 wait")
	assert_true(leader_a.is_personal_wait_timer_active(), "Fase 4: native D-05 Timer active")
	assert_gt(leader_a.get_personal_wait_time_left(), 0.15, "Fase 4: D-05 timer running with remaining time")
	assert_gt(leader_a.get_personal_wait_token_id(), 0, "Fase 4: valid wait token")
	assert_gt(leader_a.get_order_revision(), first_rev, "Fase 4: monotonic revision advanced")
	assert_eq(task.state, WorkTask.State.PENDING_WORKERS, "Fase 4: previous wood task still authorized (PENDING_WORKERS)")
	assert_eq(task.task_id, orig_task_id)
	assert_eq(task.group_id, orig_group_id)
	assert_eq(task.tree_cut_authorization, orig_auth)
	assert_false(task.excluded_unit_ids.has(leader_a.get_instance_id()))
	disp._flush_dispatch()
	assert_null(task.assigned_unit, "Fase 4: no premature community assignment while D-05 active")
	assert_false(tree.is_worker_reserved(leader_a), "Fase 4 (OBS01): still unreserved after flush during D-05 wait")

	# ------------------------------------------------------------------
	# FASE 5 — Expiração legítima natural do Timer D-05 e despacho orientado a eventos
	# ------------------------------------------------------------------
	# NEVER call _on_personal_wait_timeout() manually — wait naturally for the 0.35 s Timer!
	assert_true(await _until(func() -> bool:
		return leader_a.get_control_mode() == UnitControlState.ControlMode.COMMUNITY_WORKING and task.assigned_unit == leader_a
	, 600), "Fase 5: natural Timer expiration returned LeaderA automatically to SAME wood task")
	assert_false(leader_a.is_personal_wait_timer_active(), "Fase 5: wait timer disarmed")
	assert_eq(task.task_id, orig_task_id, "Fase 5: same task_id returned")
	assert_eq(task.group_id, orig_group_id, "Fase 5: same group_id returned")
	assert_eq(task.tree_cut_authorization, orig_auth, "Fase 5: same CutAuthorization preserved")
	assert_ne(task.assigned_order, first_order, "Fase 5: new GatherResourceOrder dispatched naturally")
	assert_eq(leader_a.get_current_order(), task.assigned_order, "Fase 5: unit current order matches task.assigned_order")
	assert_eq(task.assigned_order_revision, leader_a.get_order_revision(), "Fase 5: task revision coherent with unit revision")
	assert_gt(leader_a.get_order_revision(), first_rev, "Fase 5: revision strictly monotonic")

	# ------------------------------------------------------------------
	# FASE 6 — Retomada efetiva física (posse real da reserva, aproximação, corte contínuo e conservação)
	# ------------------------------------------------------------------
	var resumed_order: GatherResourceOrder = task.assigned_order
	var resumed_rev: int = leader_a.get_order_revision()
	var stage_at_resume_start: ResourceSource.TreeHarvestStage = tree.get_tree_harvest_stage()
	var cut_at_resume_start: float = tree.get_tree_cut_progress_sec()
	var carry_at_resume_start: int = leader_a.get_carry_load().get_amount(&"wood")
	var working_reach_limit: float = tree.get_interaction_radius() + 0.05
	Engine.time_scale = 3.0
	assert_true(await _until(func() -> bool:
		var flat_dist: float = Vector2(leader_a.global_position.x - tree.global_position.x, leader_a.global_position.z - tree.global_position.z).length()
		var work_resumed: bool = (
			tree.get_tree_cut_progress_sec() > cut_at_resume_start + 0.05
			if stage_at_resume_start < ResourceSource.TreeHarvestStage.FELLING
			else leader_a.get_carry_load().get_amount(&"wood") > carry_at_resume_start
		)
		return (
			resumed_order.is_active()
			and leader_a.get_current_order() == resumed_order
			and task.assigned_order == resumed_order
			and task.assigned_order_revision == resumed_rev
			and tree.is_worker_reserved(leader_a)
			and flat_dist <= working_reach_limit
			and work_resumed
		)
	, 1800), "Fase 6 (OBS01): LeaderA physically approached tree, holds effective reservation, and resumed wood cutting/extraction")
	Engine.time_scale = 1.0

	var dist_to_tree_after_resume: float = Vector2(leader_a.global_position.x, leader_a.global_position.z).distance_to(Vector2(tree.global_position.x, tree.global_position.z))
	assert_true(tree.is_worker_reserved(leader_a), "Fase 6 (OBS01): effective reservation strictly held by LeaderA")
	assert_eq(leader_a.get_current_order(), resumed_order, "Fase 6: resumed GatherResourceOrder still active owner")
	assert_eq(task.assigned_order_revision, leader_a.get_order_revision(), "Fase 6: order revision remains coherent")
	assert_true(dist_to_tree_after_resume <= working_reach_limit, "Fase 6: LeaderA within working interaction reach (dist=%.2f m <= %.2f m)" % [dist_to_tree_after_resume, working_reach_limit])
	if stage_at_resume_start < ResourceSource.TreeHarvestStage.FELLING:
		assert_gt(tree.get_tree_cut_progress_sec(), cut_at_resume_start + 0.05, "Fase 6 (OBS01): cut progress genuinely advanced after return")
	else:
		assert_gt(leader_a.get_carry_load().get_amount(&"wood"), carry_at_resume_start, "Fase 6 (OBS01): wood extraction genuinely advanced after return")
	assert_eq(task.task_id, orig_task_id, "Fase 6: task_id continuity")
	assert_eq(task.group_id, orig_group_id, "Fase 6: group_id continuity")
	assert_eq(task.tree_cut_authorization, orig_auth, "Fase 6: CutAuthorization continuity")

	# Verify clean cancellation & D0-A04 regional conservation
	var snap_wood_1 := Audit.capture(get_tree(), world, region_id, &"wood", inv)
	assert_true(bool(Audit.verify_conservation(snap_wood_0, snap_wood_1).get("ok", false)), "Fase 6: D0-A04 wood conservation holds")
	assert_eq(disp.get_pending_interruption_classification_count(), 0)

	main.request_controlled_teardown()
	vp.get_parent().remove_child(vp)
	vp.queue_free()
	await wait_process_frames(2)
