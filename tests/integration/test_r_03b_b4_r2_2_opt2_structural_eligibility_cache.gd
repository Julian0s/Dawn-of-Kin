extends TestCase
## Permanent integration suite for R-03B B4-R2.2 / OPT-2 (OPT2-T01..OPT2-T18).
## Validates safe ephemeral structural eligibility reuse within mutation-free segments,
## strict 4-category eligibility precedence, conservative invalidation across all 18
## regional/identity/provenance/site/receipt/permission dependencies, live authority
## boundary revalidation, D0-A04 conservation, D2-P01 reduction, deterministic scaling,
## and full preservation of homologated OPT-1 coalescing.

const MAIN_SCENE: PackedScene = preload("res://src/main/main.tscn")
const UNIT_SCENE: PackedScene = preload("res://src/units/unit.tscn")
const SHELTER_DEF: BuildingDefinition = preload("res://data/buildings/shelter_basic.tres")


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


func _spawn_custom_unit(
	ctx: Dictionary,
	node_name: String,
	char_id: StringName,
	display_name_text: String,
	affiliation: CharacterDefinition.HouseAffiliation,
	origin: CharacterDefinition.FoundingHouseOrigin,
	age: CharacterDefinition.AgeStage,
	pos: Vector3,
	admit: bool = true
) -> Unit:
	var units_root: Node3D = ctx["units_root"] as Node3D
	var nav: WorldNavigation = ctx["nav"] as WorldNavigation
	var def := CharacterDefinition.new()
	def.character_id = char_id
	def.display_name = display_name_text
	def.house_affiliation = affiliation
	def.founding_house_origin = origin
	def.age_stage = age
	var u: Unit = UNIT_SCENE.instantiate() as Unit
	u.name = node_name
	u.definition = def
	u.position = units_root.to_local(pos)
	units_root.add_child(u)
	u.set_world_navigation(nav)
	if admit:
		var adm: Dictionary = ReservedWithdrawalCoordinator.admit_empty_provenance_units(
			[u], units_root, ctx["camp"] as CampStorageZone, ctx["inv"] as SettlementInventory, ctx["region_id"] as StringName
		)
		assert_true(bool(adm.get("ok", false)), "Custom unit %s must admit cleanly: %s" % [node_name, str(adm)])
	return u


func _capture_opt2_counters(disp: CommunityTaskDispatcher) -> Dictionary:
	if not disp.has_method("get_structural_eligibility_eval_count"):
		return {
			"supported": false,
			"evals": -1,
			"hits": -1,
			"invalidations": -1,
			"authority_revals": -1,
			"flushes": disp.get_flush_execution_count(),
			"requests": disp.get_dispatch_request_count(),
			"scheduled": disp.get_deferred_flush_schedule_count(),
		}
	return {
		"supported": true,
		"evals": int(disp.call("get_structural_eligibility_eval_count")),
		"hits": int(disp.call("get_structural_eligibility_cache_hit_count")),
		"invalidations": int(disp.call("get_eval_cache_invalidation_count")),
		"authority_revals": int(disp.call("get_authority_revalidation_count")),
		"flushes": disp.get_flush_execution_count(),
		"requests": disp.get_dispatch_request_count(),
		"scheduled": disp.get_deferred_flush_schedule_count(),
	}


func _delta_counters(before: Dictionary, after: Dictionary) -> Dictionary:
	return {
		"supported": bool(after.get("supported", false)),
		"evals": int(after["evals"]) - int(before["evals"]),
		"hits": int(after["hits"]) - int(before["hits"]),
		"invalidations": int(after["invalidations"]) - int(before["invalidations"]),
		"authority_revals": int(after["authority_revals"]) - int(before["authority_revals"]),
		"flushes": int(after["flushes"]) - int(before["flushes"]),
		"requests": int(after["requests"]) - int(before["requests"]),
		"scheduled": int(after["scheduled"]) - int(before["scheduled"]),
	}


# ==============================================================================
# OPT2-T01: Proven reduction of repeated structural evaluations in stable state
# ==============================================================================
func test_opt2_t01_proven_reduction_of_repeated_validations_in_stable_state() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var rocks := _find_sources_by_resource(main, &"stone")
	var bushes := _find_sources_by_resource(main, &"food")

	# Keep both founders busy on personal move so all 8 stone+food tasks stay unassigned in stable state.
	assert_true(leader_a.issue_personal_order(MoveOrder.new(Vector3(-12.0, 0.0, -10.0))))
	assert_true(leader_b.issue_personal_order(MoveOrder.new(Vector3(-12.0, 0.0, -8.0))))
	var stone_gid: int = board.allocate_group_id()
	var food_gid: int = board.allocate_group_id()
	var tasks: Array[WorkTask] = []
	for r: ResourceSource in rocks:
		tasks.append(board.register_gather_task(r, stone_gid)["task"] as WorkTask)
	for b: ResourceSource in bushes:
		tasks.append(board.register_gather_task(b, food_gid)["task"] as WorkTask)
	await wait_process_frames(3)

	# All 8 tasks already settled into PENDING_WORKERS / personal_control_active -> next flush is mutation-free.
	for t: WorkTask in tasks:
		assert_eq(t.state, WorkTask.State.PENDING_WORKERS)
		assert_eq(t.last_reason, "personal_control_active")

	var c0 := _capture_opt2_counters(disp)
	disp._flush_dispatch()
	var c1 := _capture_opt2_counters(disp)
	var d := _delta_counters(c0, c1)

	# Functional equivalence checks regardless of OPT-2 presence.
	assert_eq(d["flushes"], 1, "OPT2-T01: Exactly 1 flush executed")
	for t: WorkTask in tasks:
		assert_eq(t.state, WorkTask.State.PENDING_WORKERS, "OPT2-T01: Task remains PENDING_WORKERS")
		assert_eq(t.last_reason, "personal_control_active", "OPT2-T01: Exact wait reason preserved")
		assert_null(t.assigned_unit)

	# Authentic RED on OPT-1 -> GREEN on OPT-2: 2 units across 2 groups + 8 unassigned tasks
	# should evaluate structural eligibility ONCE per unit (2 evals, >= 18 cache hits, 0 invalidations).
	assert_true(d["supported"], "OPT2-T01: OPT-2 structural reuse telemetry must be active")
	if d["supported"]:
		assert_eq(d["evals"], 2, "OPT2-T01: Exactly 1 live structural evaluation per unit in mutation-free segment (got %d)" % d["evals"])
		assert_true(d["hits"] >= 18, "OPT2-T01: >= 18 structural cache hits across 2 groups + 8 unassigned tasks (got %d)" % d["hits"])
		assert_eq(d["invalidations"], 0, "OPT2-T01: Zero invalidations when no signals/mutations fired")

	await _teardown_main(ctx)


# ==============================================================================
# OPT2-T02: Equivalence of structural vs temporary classification (4 categories)
# ==============================================================================
func test_opt2_t02_structural_vs_temporary_classification_equivalence() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var trees := _find_sources_by_resource(main, &"wood")
	var bushes := _find_sources_by_resource(main, &"food")

	var baby := _spawn_custom_unit(
		ctx, "Opt2Baby", &"opt2_baby", "Bebe",
		CharacterDefinition.HouseAffiliation.FOUNDING_HOUSE,
		CharacterDefinition.FoundingHouseOrigin.DIRECT_DESCENDANT,
		CharacterDefinition.AgeStage.BABY,
		trees[0].global_position + Vector3(-1.4, 0.0, 0.0)
	)
	var child := _spawn_custom_unit(
		ctx, "Opt2Child", &"opt2_child", "Crianca",
		CharacterDefinition.HouseAffiliation.COMMUNITY,
		CharacterDefinition.FoundingHouseOrigin.NONE,
		CharacterDefinition.AgeStage.CHILD,
		bushes[0].global_position + Vector3(-1.4, 0.0, 0.0)
	)
	assert_true(leader_a.issue_personal_order(MoveOrder.new(Vector3(-12.0, 0.0, -10.0))))
	assert_true(leader_b.issue_personal_order(MoveOrder.new(Vector3(-12.0, 0.0, -8.0))))
	# Exclude both adult founders from wood tasks: baby is structurally ineligible (community_work_denied),
	# child is task-structurally ineligible for wood (age_restricted_task).
	# Neither structural failure may count as temporary wait -> wood tasks MUST become BLOCKED_REAUTHORIZATION!
	var wood_gid: int = board.allocate_group_id()
	var t_wood_0: WorkTask = board.register_gather_task(trees[0], wood_gid)["task"] as WorkTask
	var t_wood_1: WorkTask = board.register_gather_task(trees[1], wood_gid)["task"] as WorkTask
	t_wood_0.excluded_unit_ids[leader_a.get_instance_id()] = true
	t_wood_0.excluded_unit_ids[leader_b.get_instance_id()] = true
	t_wood_1.excluded_unit_ids[leader_a.get_instance_id()] = true
	t_wood_1.excluded_unit_ids[leader_b.get_instance_id()] = true

	var t_food_0: WorkTask = board.register_gather_task(bushes[0])["task"] as WorkTask
	await wait_process_frames(4)
	await wait_physics_frames(2)

	assert_eq(t_wood_0.state, WorkTask.State.BLOCKED_REAUTHORIZATION, "OPT2-T02: Structural exclusions never count as temporary wait (wood_0)")
	assert_eq(t_wood_1.state, WorkTask.State.BLOCKED_REAUTHORIZATION, "OPT2-T02: Structural exclusions never count as temporary wait (wood_1)")
	assert_eq(t_food_0.state, WorkTask.State.IN_PROGRESS, "OPT2-T02: CHILD legitimately assigned to FOOD")
	assert_eq(t_food_0.assigned_unit, child, "OPT2-T02: Exact worker identity is child")
	assert_null(baby.get_current_order(), "OPT2-T02: BABY never assigned")

	await _teardown_main(ctx)


# ==============================================================================
# OPT2-T03: Manual exclusion strictly precedes temporary unavailability
# ==============================================================================
func test_opt2_t03_manual_exclusion_precedes_temporary_unavailability() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var rocks := _find_sources_by_resource(main, &"stone")

	# Both founders are busy on personal move AND excluded on rocks[0..1],
	# while ONLY leader_a is excluded on rocks[2] (leader_b is busy -> temporary wait).
	assert_true(leader_a.issue_personal_order(MoveOrder.new(Vector3(-12.0, 0.0, -10.0))))
	assert_true(leader_b.issue_personal_order(MoveOrder.new(Vector3(-12.0, 0.0, -8.0))))
	var gid: int = board.allocate_group_id()
	var t0: WorkTask = board.register_gather_task(rocks[0], gid)["task"] as WorkTask
	var t1: WorkTask = board.register_gather_task(rocks[1], gid)["task"] as WorkTask
	var t2: WorkTask = board.register_gather_task(rocks[2], gid)["task"] as WorkTask
	t0.excluded_unit_ids[leader_a.get_instance_id()] = true
	t0.excluded_unit_ids[leader_b.get_instance_id()] = true
	t1.excluded_unit_ids[leader_a.get_instance_id()] = true
	t1.excluded_unit_ids[leader_b.get_instance_id()] = true
	t2.excluded_unit_ids[leader_a.get_instance_id()] = true

	disp._flush_dispatch()
	assert_eq(t0.state, WorkTask.State.BLOCKED_REAUTHORIZATION, "OPT2-T03: Busy+excluded all workers -> BLOCKED_REAUTHORIZATION (t0)")
	assert_eq(t1.state, WorkTask.State.BLOCKED_REAUTHORIZATION, "OPT2-T03: Busy+excluded all workers -> BLOCKED_REAUTHORIZATION (t1)")
	assert_eq(t2.state, WorkTask.State.PENDING_WORKERS, "OPT2-T03: 1 excluded + 1 busy non-excluded -> PENDING_WORKERS (t2)")
	assert_true(
		t2.last_reason in ["manually_overridden", "personal_control_active"],
		"OPT2-T03: Exact wait reason for mixed exclusion/temp wait: %s" % t2.last_reason
	)
	assert_eq(disp._check_pre_nav_eligibility(leader_a, t0), "manually_overridden", "OPT2-T03: Pre-nav reports manually_overridden before personal_control_active")
	await _teardown_main(ctx)


# ==============================================================================
# OPT2-T04: Permission / aptitude change during dispatch invalidates cache
# ==============================================================================
func test_opt2_t04_permission_change_during_processing_invalidates_cache() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var trees := _find_sources_by_resource(main, &"wood")

	leader_a.global_position = trees[0].global_position + Vector3(-1.5, 0.0, 0.0)
	leader_b.global_position = trees[1].global_position + Vector3(-2.5, 0.0, 0.0)
	var gid: int = board.allocate_group_id()
	var t0: WorkTask = board.register_gather_task(trees[0], gid)["task"] as WorkTask
	var t1: WorkTask = board.register_gather_task(trees[1], gid)["task"] as WorkTask

	# Synthetic adversarial callback during first task_assigned: downgrade leader_b to BABY!
	var mutated := [false]
	var cb := func(_task: WorkTask, assigned_u: Unit, _ord: GatherResourceOrder) -> void:
		if not mutated[0] and assigned_u == leader_a:
			mutated[0] = true
			var baby_def := leader_b.get_definition().duplicate() as CharacterDefinition
			baby_def.age_stage = CharacterDefinition.AgeStage.BABY
			leader_b.definition = baby_def
	disp.task_assigned.connect(cb)

	var c0 := _capture_opt2_counters(disp)
	disp._flush_dispatch()
	disp.task_assigned.disconnect(cb)
	var c1 := _capture_opt2_counters(disp)
	var d := _delta_counters(c0, c1)

	assert_true(mutated[0], "OPT2-T04: Adversarial permission mutation fired during flush")
	assert_eq(t0.assigned_unit, leader_a, "OPT2-T04: First task assigned to leader_a")
	assert_null(t1.assigned_unit, "OPT2-T04: Downgraded leader_b MUST NOT be assigned via stale cache")
	assert_eq(t1.state, WorkTask.State.PENDING_WORKERS)
	assert_null(leader_b.get_current_order())
	if d["supported"]:
		assert_true(d["invalidations"] >= 1, "OPT2-T04: Cache invalidated on dispatch boundary")
	await _teardown_main(ctx)


# ==============================================================================
# OPT2-T05: Provenance or UnitCarryLoad identity change during processing
# ==============================================================================
func test_opt2_t05_provenance_or_carry_load_mutation_during_processing() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var rocks := _find_sources_by_resource(main, &"stone")

	leader_a.global_position = rocks[0].global_position + Vector3(-1.5, 0.0, 0.0)
	leader_b.global_position = rocks[1].global_position + Vector3(-2.5, 0.0, 0.0)
	var gid: int = board.allocate_group_id()
	var t0: WorkTask = board.register_gather_task(rocks[0], gid)["task"] as WorkTask
	var t1: WorkTask = board.register_gather_task(rocks[1], gid)["task"] as WorkTask

	# Synthetic adversarial callback: replace leader_b's carry load with non-provenance load mid-flush!
	var mutated := [false]
	var cb := func(_task: WorkTask, assigned_u: Unit, _ord: GatherResourceOrder) -> void:
		if not mutated[0] and assigned_u == leader_a:
			mutated[0] = true
			leader_b._carry_load = UnitCarryLoad.new(20)
	disp.task_assigned.connect(cb)

	disp._flush_dispatch()
	disp.task_assigned.disconnect(cb)

	assert_true(mutated[0], "OPT2-T05: Carry load mutation fired mid-flush")
	assert_eq(t0.assigned_unit, leader_a)
	assert_null(t1.assigned_unit, "OPT2-T05: Unit with replaced non-provenance carry_load MUST be rejected")
	assert_eq(disp._check_unit_structural_eligibility(leader_b, rocks[1].get_world_3d()), "unreconciled_cargo")
	await _teardown_main(ctx)


# ==============================================================================
# OPT2-T06: Reentrant introduction of duplicate provenance_unit_id mid-flush
# ==============================================================================
func test_opt2_t06_reentrant_duplicate_provenance_identity() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var rocks := _find_sources_by_resource(main, &"stone")

	leader_a.global_position = rocks[0].global_position + Vector3(-1.5, 0.0, 0.0)
	leader_b.global_position = rocks[1].global_position + Vector3(-2.5, 0.0, 0.0)
	var gid: int = board.allocate_group_id()
	var t0: WorkTask = board.register_gather_task(rocks[0], gid)["task"] as WorkTask
	var t1: WorkTask = board.register_gather_task(rocks[1], gid)["task"] as WorkTask

	# Synthetic adversarial callback: spawn a rogue unit in same World3D with leader_b's provenance_unit_id!
	var spawned_dup := [false]
	var cb := func(_task: WorkTask, assigned_u: Unit, _ord: GatherResourceOrder) -> void:
		if not spawned_dup[0] and assigned_u == leader_a:
			spawned_dup[0] = true
			var rogue := _spawn_custom_unit(
				ctx, "RogueDupUnit", &"rogue_dup_char", "Clone Adversario",
				CharacterDefinition.HouseAffiliation.COMMUNITY,
				CharacterDefinition.FoundingHouseOrigin.NONE,
				CharacterDefinition.AgeStage.ADULT,
				Vector3(8.0, 0.0, 8.0),
				false
			)
			rogue.set_meta(&"region_id", ctx["region_id"] as StringName)
			rogue.get_carry_load().enable_provenance(leader_b.get_carry_load().get_provenance_unit_id())
	disp.task_assigned.connect(cb)

	disp._flush_dispatch()
	disp.task_assigned.disconnect(cb)

	assert_true(spawned_dup[0], "OPT2-T06: Duplicate identity unit injected mid-flush")
	assert_eq(t0.assigned_unit, leader_a)
	assert_null(t1.assigned_unit, "OPT2-T06: Neither leader_b nor rogue duplicate may be assigned")
	assert_eq(disp._check_unit_structural_eligibility(leader_b, rocks[1].get_world_3d()), "ambiguous_unit_identity")
	await _teardown_main(ctx)


# ==============================================================================
# OPT2-T07: Improperly shared UnitCarryLoad between units or domains
# ==============================================================================
func test_opt2_t07_shared_carry_load_between_units_or_domains() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var rocks := _find_sources_by_resource(main, &"stone")

	leader_a.global_position = rocks[0].global_position + Vector3(-1.5, 0.0, 0.0)
	leader_b.global_position = rocks[1].global_position + Vector3(-2.5, 0.0, 0.0)
	var gid: int = board.allocate_group_id()
	var t0: WorkTask = board.register_gather_task(rocks[0], gid)["task"] as WorkTask
	var t1: WorkTask = board.register_gather_task(rocks[1], gid)["task"] as WorkTask

	# Synthetic adversarial callback: share leader_b's UnitCarryLoad object with a peer unit in another domain!
	var shared_injected := [false]
	var other_vp := SubViewport.new()
	other_vp.own_world_3d = true
	other_vp.size = Vector2i(64, 64)
	other_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	main.add_child(other_vp)

	var cb := func(_task: WorkTask, assigned_u: Unit, _ord: GatherResourceOrder) -> void:
		if not shared_injected[0] and assigned_u == leader_a:
			shared_injected[0] = true
			var foreign_u: Unit = UNIT_SCENE.instantiate() as Unit
			foreign_u.name = "ForeignSharedLoadUnit"
			var fdef := leader_b.get_definition().duplicate() as CharacterDefinition
			fdef.character_id = &"foreign_shared_load"
			foreign_u.definition = fdef
			other_vp.add_child(foreign_u)
			foreign_u._carry_load = leader_b.get_carry_load()
	disp.task_assigned.connect(cb)

	disp._flush_dispatch()
	disp.task_assigned.disconnect(cb)

	assert_true(shared_injected[0], "OPT2-T07: Cross-world shared carry_load injected mid-flush")
	assert_eq(t0.assigned_unit, leader_a)
	assert_null(t1.assigned_unit, "OPT2-T07: Unit sharing UnitCarryLoad across domains MUST be rejected")
	assert_eq(disp._check_unit_structural_eligibility(leader_b, rocks[1].get_world_3d()), "ambiguous_unit_identity")
	await _teardown_main(ctx)


# ==============================================================================
# OPT2-T08: Regional metadata, World3D mismatch, or unit validity change
# ==============================================================================
func test_opt2_t08_regional_world3d_and_unit_validity_changes() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var rocks := _find_sources_by_resource(main, &"stone")

	# Part A: Distinct World3D must never collide with cached structural entry of main World3D.
	var other_vp := SubViewport.new()
	other_vp.own_world_3d = true
	other_vp.size = Vector2i(64, 64)
	other_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	main.add_child(other_vp)
	var other_world: World3D = other_vp.find_world_3d()
	assert_ne(other_world, rocks[0].get_world_3d(), "OPT2-T08: Distinct World3D created")
	assert_eq(disp._check_unit_structural_eligibility(leader_a, rocks[0].get_world_3d()), "", "OPT2-T08: Valid in own world")
	assert_eq(disp._check_unit_structural_eligibility(leader_a, other_world), "world_mismatch", "OPT2-T08: Rejected in foreign world")

	# Part B: Reentrant region_id metadata mutation on leader_b mid-flush invalidates cache.
	leader_a.global_position = rocks[0].global_position + Vector3(-1.5, 0.0, 0.0)
	leader_b.global_position = rocks[1].global_position + Vector3(-2.5, 0.0, 0.0)
	var gid: int = board.allocate_group_id()
	var t0: WorkTask = board.register_gather_task(rocks[0], gid)["task"] as WorkTask
	var t1: WorkTask = board.register_gather_task(rocks[1], gid)["task"] as WorkTask

	var region_mutated := [false]
	var cb := func(_task: WorkTask, assigned_u: Unit, _ord: GatherResourceOrder) -> void:
		if not region_mutated[0] and assigned_u == leader_a:
			region_mutated[0] = true
			leader_b.set_meta(&"region_id", &"foreign_region")
	disp.task_assigned.connect(cb)

	disp._flush_dispatch()
	disp.task_assigned.disconnect(cb)

	assert_true(region_mutated[0], "OPT2-T08: Region metadata mutated mid-flush")
	assert_eq(t0.assigned_unit, leader_a)
	assert_null(t1.assigned_unit, "OPT2-T08: Unit moved to foreign region_id MUST NOT be dispatched")
	assert_eq(disp._check_unit_structural_eligibility(leader_b, rocks[1].get_world_3d()), "unit_not_admitted")
	await _teardown_main(ctx)


# ==============================================================================
# OPT2-T09: Changes in ConstructionSites, claims, receipts, or pickups mid-flush
# ==============================================================================
func test_opt2_t09_sites_claims_receipts_pickups_mutation_invalidates_cache() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var inv: SettlementInventory = ctx["inv"] as SettlementInventory
	var cm: ConstructionManager = ctx["cm"] as ConstructionManager
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var rocks := _find_sources_by_resource(main, &"stone")

	# Prepare a ConstructionSite and a distinct-region peer unit with the SAME provenance_unit_id as leader_b.
	# Initially peer belongs EXCLUSIVELY to &"other_region", so leader_b is legitimately valid in &"default".
	inv.deposit(&"wood", 12)
	inv.deposit(&"stone", 6)
	var site_res: Dictionary = cm.try_create_site_from_placement(SHELTER_DEF, Vector3(-6.0, 0.0, 2.0))
	assert_true(bool(site_res.get("ok", false)), "OPT2-T09: ConstructionSite created cleanly")
	var site: ConstructionSite = site_res["site"] as ConstructionSite

	var peer := _spawn_custom_unit(
		ctx, "OtherRegionPeer", &"other_region_peer", "Peer Outra Regiao",
		CharacterDefinition.HouseAffiliation.COMMUNITY,
		CharacterDefinition.FoundingHouseOrigin.NONE,
		CharacterDefinition.AgeStage.ADULT,
		Vector3(9.0, 0.0, 9.0),
		false
	)
	peer.set_meta(&"region_id", &"other_region")
	peer.get_carry_load().enable_provenance(leader_b.get_carry_load().get_provenance_unit_id())
	assert_eq(
		disp._check_unit_structural_eligibility(leader_b, rocks[1].get_world_3d()),
		"",
		"OPT2-T09: Initially leader_b is valid because peer is proven exclusively in other_region"
	)

	leader_a.global_position = rocks[0].global_position + Vector3(-1.5, 0.0, 0.0)
	leader_b.global_position = rocks[1].global_position + Vector3(-2.5, 0.0, 0.0)
	var gid: int = board.allocate_group_id()
	var t0: WorkTask = board.register_gather_task(rocks[0], gid)["task"] as WorkTask
	var t1: WorkTask = board.register_gather_task(rocks[1], gid)["task"] as WorkTask

	# Synthetic adversarial callback: peer enters site._transit_claims in region &"default" mid-flush!
	# Now peer participates in BOTH &"other_region" and &"default" -> leader_b becomes ambiguous_unit_identity!
	var claim_injected := [false]
	var cb := func(_task: WorkTask, assigned_u: Unit, _ord: GatherResourceOrder) -> void:
		if not claim_injected[0] and assigned_u == leader_a:
			claim_injected[0] = true
			site._transit_claims[peer.get_instance_id()] = {"unit": peer, "amount": 1}
	disp.task_assigned.connect(cb)

	disp._flush_dispatch()
	disp.task_assigned.disconnect(cb)

	assert_true(claim_injected[0], "OPT2-T09: Site transit claim injected mid-flush")
	assert_eq(t0.assigned_unit, leader_a)
	assert_null(t1.assigned_unit, "OPT2-T09: Site claim invalidating leader_b's regional identity MUST be caught immediately")
	assert_eq(disp._check_unit_structural_eligibility(leader_b, rocks[1].get_world_3d()), "ambiguous_unit_identity")
	site._transit_claims.erase(peer.get_instance_id())
	await _teardown_main(ctx)


# ==============================================================================
# OPT2-T10: Reauthorization, blocking, or cancellation during evaluation
# ==============================================================================
func test_opt2_t10_reauthorization_blocking_cancellation_during_evaluation() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var rocks := _find_sources_by_resource(main, &"stone")

	assert_true(leader_a.issue_personal_order(MoveOrder.new(Vector3(-12.0, 0.0, -10.0))))
	assert_true(leader_b.issue_personal_order(MoveOrder.new(Vector3(-12.0, 0.0, -8.0))))
	var gid: int = board.allocate_group_id()
	var t0: WorkTask = board.register_gather_task(rocks[0], gid)["task"] as WorkTask
	var t1: WorkTask = board.register_gather_task(rocks[1], gid)["task"] as WorkTask
	var t2: WorkTask = board.register_gather_task(rocks[2], gid)["task"] as WorkTask

	# Callback on task_waiting for t0 cancels t1 and blocks t2 -> cache MUST invalidate cleanly.
	var triggered := [false]
	var cb := func(waiting_task: WorkTask, _reason: String) -> void:
		if not triggered[0] and waiting_task == t0:
			triggered[0] = true
			board.close_task(t1, WorkTask.State.CANCELLED, "reentrant_cancel_eval")
			board.block_for_reauthorization(t2)
	disp.task_waiting.connect(cb)

	var c0 := _capture_opt2_counters(disp)
	disp._flush_dispatch()
	disp.task_waiting.disconnect(cb)
	var c1 := _capture_opt2_counters(disp)
	var d := _delta_counters(c0, c1)

	assert_true(triggered[0], "OPT2-T10: task_waiting reentrant callback fired")
	assert_eq(t0.state, WorkTask.State.PENDING_WORKERS)
	assert_eq(t1.state, WorkTask.State.CANCELLED, "OPT2-T10: Cancelled task stays CANCELLED")
	assert_eq(t2.state, WorkTask.State.BLOCKED_REAUTHORIZATION, "OPT2-T10: Blocked task stays BLOCKED_REAUTHORIZATION")
	if d["supported"]:
		assert_true(d["invalidations"] >= 1, "OPT2-T10: task_waiting listener invalidated eval cache")

	# Close t0, reauthorize t2, and free leader_a -> t2 must dispatch cleanly afterward.
	board.close_task(t0, WorkTask.State.CANCELLED, "cleanup_t0")
	leader_a.cancel_current_order()
	board.reauthorize_gather_task(t2)
	await wait_process_frames(3)
	assert_eq(t2.state, WorkTask.State.IN_PROGRESS, "OPT2-T10: Reauthorized task dispatches cleanly")
	assert_eq(t2.assigned_unit, leader_a)
	await _teardown_main(ctx)


# ==============================================================================
# OPT2-T11: Live authority revalidation before order installation
# ==============================================================================
func test_opt2_t11_live_authority_revalidation_before_installation() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var rocks := _find_sources_by_resource(main, &"stone")

	leader_b.issue_personal_order(MoveOrder.new(Vector3(-12.0, 0.0, -8.0)))
	leader_a.global_position = rocks[0].global_position + Vector3(-1.5, 0.0, 0.0)
	var t0: WorkTask = board.register_gather_task(rocks[0])["task"] as WorkTask

	var c0 := _capture_opt2_counters(disp)
	disp._flush_dispatch()
	var c1 := _capture_opt2_counters(disp)
	var d := _delta_counters(c0, c1)

	assert_eq(t0.state, WorkTask.State.IN_PROGRESS)
	assert_eq(t0.assigned_unit, leader_a)
	assert_false(board.has_pending_dispatch_lease(t0.task_id), "OPT2-T11: Lease committed with zero orphan")
	if d["supported"]:
		assert_eq(d["authority_revals"], 1, "OPT2-T11: Live uncached authority revalidation ran inside _try_dispatch_unit_to_task")

	# Direct authority boundary check: mutating unit to BABY right before _try_dispatch_unit_to_task MUST reject!
	leader_a.cancel_current_order()
	var t1: WorkTask = board.register_gather_task(rocks[1])["task"] as WorkTask
	var baby_def := leader_a.get_definition().duplicate() as CharacterDefinition
	baby_def.age_stage = CharacterDefinition.AgeStage.BABY
	leader_a.definition = baby_def
	assert_false(disp._try_dispatch_unit_to_task(t1, leader_a), "OPT2-T11: Direct live authority check rejects downgraded unit")
	assert_false(board.has_pending_dispatch_lease(t1.task_id), "OPT2-T11: Zero orphan lease on live authority rejection")
	assert_null(t1.assigned_unit)
	await _teardown_main(ctx)


# ==============================================================================
# OPT2-T12: Reentrant callback during community assignment preserves personal successor
# ==============================================================================
func test_opt2_t12_reentrant_callback_during_community_assignment() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var rocks := _find_sources_by_resource(main, &"stone")

	leader_a.global_position = rocks[0].global_position + Vector3(-1.5, 0.0, 0.0)
	leader_b.global_position = rocks[1].global_position + Vector3(-2.5, 0.0, 0.0)
	var gid: int = board.allocate_group_id()
	var t0: WorkTask = board.register_gather_task(rocks[0], gid)["task"] as WorkTask
	var t1: WorkTask = board.register_gather_task(rocks[1], gid)["task"] as WorkTask

	var personal_succ := MoveOrder.new(Vector3(3.0, 0.0, 3.0))
	var redirected := [false]
	var cb := func(_new_s: Unit.State, _prev_s: Unit.State) -> void:
		if not redirected[0]:
			redirected[0] = true
			# Redirect leader_b personally right inside leader_a's order start()!
			leader_b.issue_personal_order(personal_succ)
	leader_a.state_changed.connect(cb)

	disp._flush_dispatch()
	leader_a.state_changed.disconnect(cb)

	assert_true(redirected[0], "OPT2-T12: Reentrant personal order issued during assignment")
	assert_eq(t0.assigned_unit, leader_a)
	assert_eq(leader_b.get_current_order(), personal_succ, "OPT2-T12: Personal successor preserved intact")
	assert_null(t1.assigned_unit, "OPT2-T12: t1 MUST NOT assign leader_b after reentrant personal order")
	assert_eq(t1.last_reason, "personal_control_active")
	await _teardown_main(ctx)


# ==============================================================================
# OPT2-T13: Teardown and reentrant Dispatcher reconfiguration
# ==============================================================================
func test_opt2_t13_teardown_and_reconfiguration_during_flush() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var old_board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var cmd: CommandController = ctx["cmd"] as CommandController
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var rocks := _find_sources_by_resource(main, &"stone")
	var bushes := _find_sources_by_resource(main, &"food")

	leader_b.issue_personal_order(MoveOrder.new(Vector3(-12.0, 0.0, -8.0)))
	leader_a.global_position = rocks[0].global_position + Vector3(-1.5, 0.0, 0.0)
	var new_board := CommunityWorkBoard.new()
	new_board.name = "Opt2SuccessorBoard"
	main.add_child(new_board)
	new_board.configure(ctx["region_id"] as StringName, main.get_world_3d())
	var new_task: WorkTask = new_board.register_gather_task(bushes[0])["task"] as WorkTask

	var reconfigured := [false]
	var cb := func(_pick: PickResult, _pos: Vector3, _cnt: int, _reach: bool) -> void:
		if not reconfigured[0]:
			reconfigured[0] = true
			disp.configure(
				new_board, cmd, ctx["nav"] as WorldNavigation, ctx["units_root"] as Node,
				ctx["camp"] as CampStorageZone, ctx["inv"] as SettlementInventory,
				ctx["region_id"] as StringName, true, ""
			)
	cmd.command_issued.connect(cb)
	var old_task: WorkTask = old_board.register_gather_task(rocks[0])["task"] as WorkTask
	disp._flush_dispatch()
	cmd.command_issued.disconnect(cb)

	assert_true(reconfigured[0])
	assert_false(old_board.has_pending_dispatch_lease(old_task.task_id))
	assert_null(old_task.assigned_unit)
	await wait_process_frames(4)
	assert_eq(new_task.state, WorkTask.State.IN_PROGRESS, "OPT2-T13: New board dispatches cleanly after reentrant reconfigure")
	assert_eq(new_task.assigned_unit, leader_a)
	new_board.teardown()
	await _teardown_main(ctx)


# ==============================================================================
# OPT2-T14: Deterministic FIFO, distance, tie-break, revisions, and lease equivalence
# ==============================================================================
func test_opt2_t14_fifo_distance_tiebreak_and_assignments_equivalence() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var rocks := _find_sources_by_resource(main, &"stone")
	var bushes := _find_sources_by_resource(main, &"food")

	# Group 1 (stone) registered before Group 2 (food). Put leader_b much closer to rocks[1] and leader_a closer to rocks[0].
	leader_a.global_position = rocks[0].global_position + Vector3(-1.4, 0.0, 0.0)
	leader_b.global_position = rocks[1].global_position + Vector3(-1.4, 0.0, 0.0)
	var g1: int = board.allocate_group_id()
	var g2: int = board.allocate_group_id()
	var t_r0: WorkTask = board.register_gather_task(rocks[0], g1)["task"] as WorkTask
	var t_r1: WorkTask = board.register_gather_task(rocks[1], g1)["task"] as WorkTask
	var t_f0: WorkTask = board.register_gather_task(bushes[0], g2)["task"] as WorkTask
	var rev_a_before: int = leader_a.get_order_revision()
	var rev_b_before: int = leader_b.get_order_revision()

	disp._flush_dispatch()

	assert_eq(t_r0.assigned_unit, leader_a, "OPT2-T14: Group 1 FIFO + nearest distance assigns leader_a -> rocks[0]")
	assert_eq(t_r1.assigned_unit, leader_b, "OPT2-T14: Group 1 FIFO + nearest distance assigns leader_b -> rocks[1]")
	assert_null(t_f0.assigned_unit, "OPT2-T14: Group 2 waits in FIFO order behind Group 1")
	assert_eq(t_f0.state, WorkTask.State.PENDING_WORKERS)
	assert_eq(t_f0.last_reason, "busy")
	assert_eq(t_r0.assigned_order_revision, leader_a.get_order_revision())
	assert_eq(t_r1.assigned_order_revision, leader_b.get_order_revision())
	assert_true(leader_a.get_order_revision() > rev_a_before)
	assert_true(leader_b.get_order_revision() > rev_b_before)
	assert_false(board.has_pending_dispatch_lease(t_r0.task_id))
	assert_false(board.has_pending_dispatch_lease(t_r1.task_id))
	assert_eq(disp.get_pending_interruption_classification_count(), 0)
	await _teardown_main(ctx)


func _audit_wood(ctx: Dictionary) -> Dictionary:
	var main: MainScene = ctx["main"] as MainScene
	return RegionalConservationAudit.capture(
		main.get_tree(),
		main.get_world_3d(),
		ctx["region_id"] as StringName,
		&"wood",
		ctx["inv"] as SettlementInventory
	)


# ==============================================================================
# OPT2-T15: Regional economic conservation D0-A04 under selective cancel + redispatch
# ==============================================================================
func test_opt2_t15_regional_conservation_d0_a04() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var agi: AutonomousGatherInput = ctx["agi"] as AutonomousGatherInput
	var sel: SourceSelectionModel = ctx["sel"] as SourceSelectionModel
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var all_sources := main.get_test_map().get_all_region_resource_sources()

	var audit_before: Dictionary = _audit_wood(ctx)
	assert_true(bool(audit_before.get("ok", false)), "OPT2-T15: Initial D0-A04 wood audit valid")
	var wood_total_before: int = int(audit_before["total_physical"])

	sel.add_sources(all_sources)
	for res_id: StringName in [&"wood", &"stone", &"food"]:
		agi.authorize_selected_category(res_id)
	await wait_process_frames(4)
	await wait_physics_frames(2)

	var cancel_res: Dictionary = agi.cancel_selected_category(&"wood")
	assert_true(bool(cancel_res.get("ok", false)))
	await wait_process_frames(4)
	await wait_physics_frames(2)

	var audit_after: Dictionary = _audit_wood(ctx)
	assert_true(bool(audit_after.get("ok", false)), "OPT2-T15: Post-cancel D0-A04 wood audit valid")
	assert_eq(int(audit_after["total_physical"]), wood_total_before, "OPT2-T15: Total physical wood strictly conserved")
	assert_eq(board.get_active_tasks().size(), 8, "OPT2-T15: Stone + food tasks remain active")
	await _teardown_main(ctx)


# ==============================================================================
# OPT2-T16: D2-P01 (6 trees cancelled keeping stone & food active) — reduction + equivalence
# ==============================================================================
func test_opt2_t16_d2_p01_six_trees_keeping_stone_food_active() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var agi: AutonomousGatherInput = ctx["agi"] as AutonomousGatherInput
	var sel: SourceSelectionModel = ctx["sel"] as SourceSelectionModel
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var all_sources := main.get_test_map().get_all_region_resource_sources()

	sel.add_sources(all_sources)
	for res_id: StringName in [&"wood", &"stone", &"food"]:
		agi.authorize_selected_category(res_id)
	await wait_process_frames(4)

	var wood_before: int = int(_audit_wood(ctx)["total_physical"])
	var c0 := _capture_opt2_counters(disp)
	var cancel_res: Dictionary = agi.cancel_selected_category(&"wood")
	await wait_process_frames(3)
	var c1 := _capture_opt2_counters(disp)
	var d := _delta_counters(c0, c1)

	assert_true(bool(cancel_res.get("ok", false)))
	assert_eq(int(cancel_res.get("cancelled_count", 0)), 6, "OPT2-T16: 6 wood tasks cancelled")
	assert_eq(board.get_active_tasks().size(), 8, "OPT2-T16: 4 stone + 4 food remain active")
	assert_eq(sel.get_selected_sources().size(), 14, "OPT2-T16: All 14 selected sources preserved")
	assert_eq(d["flushes"], 1, "OPT2-T16: OPT-1 coalescing preserved (1 flush)")
	assert_eq(d["scheduled"], 1, "OPT2-T16: OPT-1 coalescing preserved (1 scheduled callback)")

	var assigned_count: int = 0
	for t: WorkTask in board.get_active_tasks():
		assert_false(board.has_pending_dispatch_lease(t.task_id), "OPT2-T16: Zero orphan leases")
		if t.state == WorkTask.State.IN_PROGRESS and t.assigned_unit != null:
			assigned_count += 1
		else:
			assert_eq(t.state, WorkTask.State.PENDING_WORKERS)
			assert_eq(t.last_reason, "busy")
	assert_eq(assigned_count, 2, "OPT2-T16: Exactly 2 workers legitimately reassigned")
	assert_eq(disp.get_pending_interruption_classification_count(), 0)
	assert_eq(int(_audit_wood(ctx)["total_physical"]), wood_before, "OPT2-T16: D0-A04 preserved")

	# Authentic RED on OPT-1 (22 structural evals, 0 cache hits) -> GREEN on OPT-2 (<= 8 evals, >= 14 cache hits, 2 authority revals).
	assert_true(d["supported"], "OPT2-T16: OPT-2 structural reuse must be active in D2-P01")
	if d["supported"]:
		assert_true(d["evals"] <= 8, "OPT2-T16: D2-P01 structural evals reduced from 22 to <= 8 (got %d)" % d["evals"])
		assert_true(d["hits"] >= 14, "OPT2-T16: D2-P01 structural cache hits >= 14 (got %d)" % d["hits"])
		assert_eq(d["authority_revals"], 2, "OPT2-T16: Both assignments ran live uncached authority revalidation")
	await _teardown_main(ctx)


# ==============================================================================
# OPT2-T17: Deterministic scalability across worker counts (2, 4, 8) and task counts
# ==============================================================================
func test_opt2_t17_deterministic_scalability_workers_and_tasks() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var all_sources := main.get_test_map().get_all_region_resource_sources()

	# Spawn 6 additional adult workers (total 8 units), all busy on MoveOrder -> pure unassigned scaling check.
	var camp_pos: Vector3 = (ctx["camp"] as CampStorageZone).global_position
	var extra_units: Array[Unit] = []
	for i: int in range(6):
		var u := _spawn_custom_unit(
			ctx, "ScaleWorker%d" % i, StringName("scale_worker_%d" % i), "Escala %d" % i,
			CharacterDefinition.HouseAffiliation.FOUNDING_HOUSE,
			CharacterDefinition.FoundingHouseOrigin.DIRECT_DESCENDANT,
			CharacterDefinition.AgeStage.ADULT,
			camp_pos + Vector3(-4.0 + float(i) * 1.4, 0.0, 3.5)
		)
		extra_units.append(u)

	for u: Unit in main.get_units():
		assert_true(u.issue_personal_order(MoveOrder.new(Vector3(-12.0, 0.0, -9.0))))

	var g_wood: int = board.allocate_group_id()
	var g_stone: int = board.allocate_group_id()
	var g_food: int = board.allocate_group_id()
	for s: ResourceSource in all_sources:
		var gid: int = g_wood if s.get_resource_id() == &"wood" else (g_stone if s.get_resource_id() == &"stone" else g_food)
		board.register_gather_task(s, gid)
	await wait_process_frames(3)
	assert_eq(board.get_active_tasks().size(), 14, "OPT2-T17: 14 unassigned tasks active across 3 groups")
	assert_eq(main.get_units().size(), 8, "OPT2-T17: 8 units active in scene")

	# Measure 1 flush in stable unassigned state: OPT-1 would execute (3 groups + 14 tasks) * 8 = 136 evals!
	# OPT-2 must execute exactly 8 live structural evals (1 per unit, O(W) independent of T=14 and G=3!).
	var c0 := _capture_opt2_counters(disp)
	disp._flush_dispatch()
	var c1 := _capture_opt2_counters(disp)
	var d := _delta_counters(c0, c1)

	for t: WorkTask in board.get_active_tasks():
		assert_eq(t.state, WorkTask.State.PENDING_WORKERS)
		assert_eq(t.last_reason, "personal_control_active")
		assert_null(t.assigned_unit)

	assert_true(d["supported"], "OPT2-T17: OPT-2 structural reuse telemetry active")
	if d["supported"]:
		assert_eq(d["evals"], 8, "OPT2-T17: Exactly W=8 structural evals independent of T=14 tasks and G=3 groups (got %d)" % d["evals"])
		assert_true(d["hits"] >= 128, "OPT2-T17: >= 128 structural cache hits (got %d)" % d["hits"])
		assert_eq(d["invalidations"], 0)
	await _teardown_main(ctx)


# ==============================================================================
# OPT2-T18: Preservation of homologated OPT-1 coalescing and zero-polling
# ==============================================================================
func test_opt2_t18_preserves_homologated_opt1_coalescing_and_zero_polling() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var rocks := _find_sources_by_resource(main, &"stone")

	assert_false(disp.is_processing(), "OPT2-T18: Zero process polling")
	assert_false(disp.is_physics_processing(), "OPT2-T18: Zero physics polling")

	var c0 := _capture_opt2_counters(disp)
	for r: ResourceSource in rocks:
		board.register_gather_task(r)
	for _k: int in range(8):
		disp.request_dispatch()
	await wait_process_frames(3)
	var c1 := _capture_opt2_counters(disp)
	var d := _delta_counters(c0, c1)

	assert_true(d["requests"] >= 12, "OPT2-T18: Multiple burst requests recorded")
	assert_eq(d["scheduled"], 1, "OPT2-T18: Coalesced into exactly 1 deferred callback")
	assert_eq(d["flushes"], 1, "OPT2-T18: Coalesced into exactly 1 flush with zero idle reruns")

	# Steady state produces zero flushes and zero structural evals.
	var c2 := _capture_opt2_counters(disp)
	await wait_process_frames(6)
	var c3 := _capture_opt2_counters(disp)
	var d_idle := _delta_counters(c2, c3)
	assert_eq(d_idle["flushes"], 0, "OPT2-T18: Zero flushes in steady state")
	if d_idle["supported"]:
		assert_eq(d_idle["evals"], 0, "OPT2-T18: Zero structural evals in steady state")
	await _teardown_main(ctx)


# ==============================================================================
# OPT2-T19 (OPT2-OBS01): Unequivocal task_structural key without 20-bit weight truncation
# ==============================================================================
func test_opt2_t19_obs01_no_weight_truncation_collision_in_task_structural_cache() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var leader_a: Unit = ctx["leader_a"] as Unit
	var leader_b: Unit = ctx["leader_b"] as Unit
	var trees := _find_sources_by_resource(main, &"wood")
	var rocks := _find_sources_by_resource(main, &"stone")
	var bushes := _find_sources_by_resource(main, &"food")

	# Two valid STONE definitions sharing identical lower 20 bits (10 == 1048586 & 0xFFFFF).
	var light_weight: int = 10
	var heavy_weight: int = (1 << 20) + light_weight # 1048586
	assert_eq(
		(int(WorkTask.Kind.GATHER_STONE) << 20) | (light_weight & 0xFFFFF),
		(int(WorkTask.Kind.GATHER_STONE) << 20) | (heavy_weight & 0xFFFFF),
		"OPT2-T19: Fixture confirms exact 20-bit masked key collision of legacy key formula"
	)

	var base_stone_def: ResourceDefinition = rocks[0].get_definition()
	var def_light: ResourceDefinition = base_stone_def.duplicate() as ResourceDefinition
	def_light.unit_weight = light_weight
	var def_heavy: ResourceDefinition = base_stone_def.duplicate() as ResourceDefinition
	def_heavy.unit_weight = heavy_weight
	assert_true(def_light.is_valid(), "OPT2-T19: Light definition valid")
	assert_true(def_heavy.is_valid(), "OPT2-T19: Heavy definition (> 20-bit) valid under ResourceDefinition.is_valid()")

	# Preserve and check real baseline wood/stone/food weights first.
	assert_eq(trees[0].get_definition().unit_weight, 2, "OPT2-T19: Preserved wood weight == 2")
	assert_eq(rocks[0].get_definition().unit_weight, 3, "OPT2-T19: Preserved stone weight == 3")
	assert_eq(bushes[0].get_definition().unit_weight, 1, "OPT2-T19: Preserved food weight == 1")

	# Part A (heavy evaluated BEFORE light in same dispatch loop for same unit & category):
	# rocks[0] = heavy (1048586 > cap 20 -> insufficient_carry_capacity),
	# rocks[1] = light (10 <= cap 20 -> eligible!).
	# Keep leader_a busy; leader_b is IDLE with default cap 20.
	assert_true(leader_a.issue_personal_order(MoveOrder.new(Vector3(-12.0, 0.0, -10.0))))
	leader_b.global_position = rocks[1].global_position + Vector3(-1.4, 0.0, 0.0)
	rocks[0].definition = def_heavy
	rocks[1].definition = def_light

	var gid_a: int = board.allocate_group_id()
	var t_heavy_a: WorkTask = board.register_gather_task(rocks[0], gid_a)["task"] as WorkTask
	var t_light_a: WorkTask = board.register_gather_task(rocks[1], gid_a)["task"] as WorkTask
	# Ensure resource_definition reflects the test source definitions cleanly.
	assert_eq(t_heavy_a.source.get_definition().unit_weight, heavy_weight)
	assert_eq(t_light_a.source.get_definition().unit_weight, light_weight)

	# Uncached ground-truth reference BEFORE flush:
	assert_eq(disp._check_task_structural_eligibility(leader_b, t_heavy_a), "insufficient_carry_capacity")
	assert_eq(disp._check_task_structural_eligibility(leader_b, t_light_a), "")

	disp._flush_dispatch()

	assert_null(t_heavy_a.assigned_unit, "OPT2-T19A: Heavy task (> cap 20) not assigned")
	assert_eq(t_heavy_a.state, WorkTask.State.PENDING_WORKERS)
	assert_eq(t_heavy_a.last_reason, "insufficient_carry_capacity", "OPT2-T19A: Heavy task exact reason preserved")
	assert_eq(t_light_a.assigned_unit, leader_b, "OPT2-T19A: Light task (weight 10) MUST NOT collide with heavy task cache entry")
	assert_eq(t_light_a.state, WorkTask.State.IN_PROGRESS)

	# Part B (light evaluated BEFORE heavy while workers are busy -> then compare uncached vs cached reasons):
	# Both leader_a (cap 20) and leader_b (cap 20) busy; leader_b cancelled personal move, instead keep both busy
	# and add a 3rd unit with high capacity (cap = heavy_weight + 10) vs regular cap = 20.
	board.close_task(t_heavy_a, WorkTask.State.CANCELLED, "part_b_reset")
	board.close_task(t_light_a, WorkTask.State.CANCELLED, "part_b_reset")
	leader_b.cancel_current_order()
	assert_true(leader_b.issue_personal_order(MoveOrder.new(Vector3(-12.0, 0.0, -8.0))))

	var strong_u := _spawn_custom_unit(
		ctx, "Opt2StrongUnit", &"opt2_strong_u", "Forte",
		CharacterDefinition.HouseAffiliation.FOUNDING_HOUSE,
		CharacterDefinition.FoundingHouseOrigin.DIRECT_DESCENDANT,
		CharacterDefinition.AgeStage.ADULT,
		rocks[2].global_position + Vector3(-1.5, 0.0, 0.0)
	)
	assert_true(strong_u.get_carry_load().set_base_capacity(heavy_weight + 10))
	assert_true(strong_u.issue_personal_order(MoveOrder.new(Vector3(-12.0, 0.0, -6.0))))

	rocks[2].definition = def_light
	rocks[3].definition = def_heavy
	# Also verify category separation using exact same weight on WOOD vs STONE for a CHILD unit:
	var child_u := _spawn_custom_unit(
		ctx, "Opt2ChildWeightSep", &"opt2_child_wsep", "Crianca Peso",
		CharacterDefinition.HouseAffiliation.COMMUNITY,
		CharacterDefinition.FoundingHouseOrigin.NONE,
		CharacterDefinition.AgeStage.CHILD,
		bushes[0].global_position + Vector3(-1.4, 0.0, 0.0)
	)
	var def_heavy_food: ResourceDefinition = bushes[0].get_definition().duplicate() as ResourceDefinition
	def_heavy_food.unit_weight = light_weight
	bushes[0].definition = def_heavy_food

	var gid_b: int = board.allocate_group_id()
	var t_light_b: WorkTask = board.register_gather_task(rocks[2], gid_b)["task"] as WorkTask
	var t_heavy_b: WorkTask = board.register_gather_task(rocks[3], gid_b)["task"] as WorkTask
	var t_wood_sep: WorkTask = board.register_gather_task(trees[0], gid_b)["task"] as WorkTask
	var t_food_sep: WorkTask = board.register_gather_task(bushes[0], gid_b)["task"] as WorkTask

	var cache := disp._create_eval_cache()
	# Populate light STONE first, then check heavy STONE, WOOD, FOOD across units:
	for u: Unit in [leader_b, strong_u, child_u]:
		assert_eq(
			disp._check_task_structural_eligibility_cached(u, t_light_b, cache),
			disp._check_task_structural_eligibility(u, t_light_b),
			"OPT2-T19B: Light stone matches uncached for %s" % u.name
		)
		assert_eq(
			disp._check_task_structural_eligibility_cached(u, t_heavy_b, cache),
			disp._check_task_structural_eligibility(u, t_heavy_b),
			"OPT2-T19B: Heavy stone matches uncached without 20-bit collision for %s" % u.name
		)
		assert_eq(
			disp._check_task_structural_eligibility_cached(u, t_wood_sep, cache),
			disp._check_task_structural_eligibility(u, t_wood_sep),
			"OPT2-T19B: Wood matches uncached for %s" % u.name
		)
		assert_eq(
			disp._check_task_structural_eligibility_cached(u, t_food_sep, cache),
			disp._check_task_structural_eligibility(u, t_food_sep),
			"OPT2-T19B: Food with same weight matches uncached for %s" % u.name
		)
	# Explicitly verify distinct outcomes on leader_b (light="" vs heavy="insufficient_carry_capacity"),
	# strong_u (light="" and heavy=""), and child_u (food="" vs stone/wood="age_restricted_task").
	assert_eq(disp._check_task_structural_eligibility_cached(leader_b, t_light_b, cache), "")
	assert_eq(disp._check_task_structural_eligibility_cached(leader_b, t_heavy_b, cache), "insufficient_carry_capacity")
	assert_eq(disp._check_task_structural_eligibility_cached(strong_u, t_heavy_b, cache), "")
	assert_eq(disp._check_task_structural_eligibility_cached(child_u, t_food_sep, cache), "")
	assert_eq(disp._check_task_structural_eligibility_cached(child_u, t_light_b, cache), UnitControlPermissions.REASON_AGE_RESTRICTED_TASK)
	assert_eq(disp._check_task_structural_eligibility_cached(child_u, t_wood_sep, cache), UnitControlPermissions.REASON_AGE_RESTRICTED_TASK)

	# Place leader_b closest to rocks[3] so its cap-20 insufficient_carry_capacity precedes busy strong_u,
	# while child_u stays closest to bushes[0] and picks up light food.
	leader_b.global_position = rocks[3].global_position + Vector3(-1.2, 0.0, 0.0)
	strong_u.global_position = Vector3(-14.0, 0.0, -14.0)
	disp._flush_dispatch()
	assert_eq(t_heavy_b.last_reason, "insufficient_carry_capacity", "OPT2-T19B: Flush preserves insufficient_carry_capacity on t_heavy_b (closest candidate leader_b has cap 20)")
	assert_eq(t_food_sep.assigned_unit, child_u, "OPT2-T19B: Child legitimately assigned to food (weight 10)")

	await _teardown_main(ctx)


# ==============================================================================
# OPT2-T20 (OPT2-OBS02): Reentrant unit availability mutation via task_waiting
# ==============================================================================
func test_opt2_t20_obs02_reentrant_unit_availability_change_via_task_waiting() -> void:
	# Part A: Busy unit becomes AVAILABLE during task_waiting emission -> subsequent task in SAME flush uses fresh state.
	var ctx_a := await _boot_main()
	var main_a: MainScene = ctx_a["main"] as MainScene
	var board_a: CommunityWorkBoard = ctx_a["board"] as CommunityWorkBoard
	var disp_a: CommunityTaskDispatcher = ctx_a["dispatcher"] as CommunityTaskDispatcher
	var la_a: Unit = ctx_a["leader_a"] as Unit
	var lb_a: Unit = ctx_a["leader_b"] as Unit
	var rocks_a := _find_sources_by_resource(main_a, &"stone")
	var bushes_a := _find_sources_by_resource(main_a, &"food")

	assert_true(la_a.issue_personal_order(MoveOrder.new(Vector3(-12.0, 0.0, -10.0))))
	assert_true(lb_a.issue_personal_order(MoveOrder.new(Vector3(-12.0, 0.0, -8.0))))
	lb_a.global_position = bushes_a[0].global_position + Vector3(-1.4, 0.0, 0.0)

	var g1_a: int = board_a.allocate_group_id()
	var g2_a: int = board_a.allocate_group_id()
	var t0_a: WorkTask = board_a.register_gather_task(rocks_a[0], g1_a)["task"] as WorkTask
	var t1_a: WorkTask = board_a.register_gather_task(rocks_a[1], g1_a)["task"] as WorkTask
	var t2_a: WorkTask = board_a.register_gather_task(bushes_a[0], g2_a)["task"] as WorkTask

	var hits_inside_cb_a := [-1]
	var triggered_a := [false]
	var cb_a := func(waiting_task: WorkTask, reason: String) -> void:
		if not triggered_a[0] and waiting_task == t0_a:
			triggered_a[0] = true
			hits_inside_cb_a[0] = disp_a.get_structural_eligibility_cache_hit_count()
			assert_eq(reason, "personal_control_active", "OPT2-T20A: t0 wait reason before callback")
			# Mutate leader_b availability from busy/personal -> COMMUNITY_FREE + IDLE mid-flush!
			lb_a.cancel_current_order()
	disp_a.task_waiting.connect(cb_a)

	var c0_a := _capture_opt2_counters(disp_a)
	disp_a._flush_dispatch()
	disp_a.task_waiting.disconnect(cb_a)
	var c1_a := _capture_opt2_counters(disp_a)
	var d_a := _delta_counters(c0_a, c1_a)

	assert_true(triggered_a[0], "OPT2-T20A: task_waiting fired during pending task evaluation")
	assert_true(hits_inside_cb_a[0] - int(c0_a["hits"]) >= 2, "OPT2-T20A: Eval cache WAS populated & hit before task_waiting callback")
	assert_true(d_a["invalidations"] >= 1, "OPT2-T20A: task_waiting invalidated eval cache")
	assert_eq(t0_a.state, WorkTask.State.PENDING_WORKERS)
	assert_eq(t0_a.last_reason, "personal_control_active")
	assert_eq(t1_a.state, WorkTask.State.PENDING_WORKERS)
	# Group 2 runs immediately after Group 1 in the SAME flush and MUST see leader_b as newly available!
	assert_eq(t2_a.state, WorkTask.State.IN_PROGRESS, "OPT2-T20A: Group 2 in same flush assigns freed leader_b (no stale busy cache)")
	assert_eq(t2_a.assigned_unit, lb_a)
	assert_eq(lb_a.get_current_order().get_order_origin(), UnitOrder.OrderOrigin.COMMUNITY)
	assert_eq(t2_a.assigned_order_revision, lb_a.get_order_revision())
	assert_false(board_a.has_pending_dispatch_lease(t2_a.task_id), "OPT2-T20A: Zero orphan dispatch lease")
	await _teardown_main(ctx_a)

	# Part B: Initially IDLE unit becomes BUSY (personal MoveOrder) during task_waiting -> must NOT be dispatched via stale cache.
	var ctx_b := await _boot_main()
	var main_b: MainScene = ctx_b["main"] as MainScene
	var board_b: CommunityWorkBoard = ctx_b["board"] as CommunityWorkBoard
	var disp_b: CommunityTaskDispatcher = ctx_b["dispatcher"] as CommunityTaskDispatcher
	var la_b: Unit = ctx_b["leader_a"] as Unit
	var lb_b: Unit = ctx_b["leader_b"] as Unit
	var rocks_b := _find_sources_by_resource(main_b, &"stone")
	var bushes_b := _find_sources_by_resource(main_b, &"food")

	assert_true(la_b.issue_personal_order(MoveOrder.new(Vector3(-12.0, 0.0, -10.0))))
	var g1_b: int = board_b.allocate_group_id()
	var g2_b: int = board_b.allocate_group_id()
	var t0_b: WorkTask = board_b.register_gather_task(rocks_b[0], g1_b)["task"] as WorkTask
	t0_b.excluded_unit_ids[lb_b.get_instance_id()] = true
	var t1_b: WorkTask = board_b.register_gather_task(bushes_b[0], g2_b)["task"] as WorkTask
	# Reverse exclusion on t1_b: exclude la_b so lb_b is the only potentially eligible worker on t1_b!
	t1_b.excluded_unit_ids[la_b.get_instance_id()] = true

	var lb_personal_move := MoveOrder.new(Vector3(4.0, 0.0, 4.0))
	var hits_inside_cb_b := [-1]
	var triggered_b := [false]
	var cb_b := func(waiting_task: WorkTask, _reason: String) -> void:
		if not triggered_b[0] and waiting_task == t0_b:
			triggered_b[0] = true
			hits_inside_cb_b[0] = disp_b.get_structural_eligibility_cache_hit_count()
			assert_true(lb_b.issue_personal_order(lb_personal_move))
	disp_b.task_waiting.connect(cb_b)

	var c0_b := _capture_opt2_counters(disp_b)
	disp_b._flush_dispatch()
	disp_b.task_waiting.disconnect(cb_b)
	var c1_b := _capture_opt2_counters(disp_b)
	var d_b := _delta_counters(c0_b, c1_b)

	assert_true(triggered_b[0], "OPT2-T20B: task_waiting callback fired on t0_b")
	assert_true(hits_inside_cb_b[0] - int(c0_b["hits"]) >= 2, "OPT2-T20B: Cache was populated & hit before callback")
	assert_true(d_b["invalidations"] >= 1, "OPT2-T20B: Cache invalidated on task_waiting")
	assert_eq(lb_b.get_current_order(), lb_personal_move, "OPT2-T20B: Personal order preserved")
	assert_null(t1_b.assigned_unit, "OPT2-T20B: t1_b MUST NOT assign busy lb_b from stale cache")
	assert_eq(d_b["authority_revals"], 0, "OPT2-T20B: Caught in pre-nav evaluation BEFORE reaching _try_dispatch_unit_to_task")
	assert_eq(t1_b.state, WorkTask.State.PENDING_WORKERS)
	# Verify strict 4-category precedence + match with uncached pre-nav evaluation:
	assert_eq(disp_b._check_pre_nav_eligibility(la_b, t1_b), "manually_overridden")
	assert_eq(disp_b._check_pre_nav_eligibility(lb_b, t1_b), "personal_control_active")
	assert_eq(t1_b.last_reason, "manually_overridden", "OPT2-T20B: First sorted candidate la_b reports manual override before temporary wait, while lb_b provides temporary wait")
	assert_false(board_b.has_pending_dispatch_lease(t1_b.task_id))
	await _teardown_main(ctx_b)


# ==============================================================================
# OPT2-T21 (OPT2-OBS02): Reentrant unit aptitude/permission mutation via task_waiting
# ==============================================================================
func test_opt2_t21_obs02_reentrant_unit_aptitude_mutation_via_task_waiting() -> void:
	var ctx := await _boot_main()
	var main: MainScene = ctx["main"] as MainScene
	var board: CommunityWorkBoard = ctx["board"] as CommunityWorkBoard
	var disp: CommunityTaskDispatcher = ctx["dispatcher"] as CommunityTaskDispatcher
	var la: Unit = ctx["leader_a"] as Unit
	var lb: Unit = ctx["leader_b"] as Unit
	var rocks := _find_sources_by_resource(main, &"stone")

	# leader_a busy on MoveOrder; leader_b IDLE + ADULT initially.
	assert_true(la.issue_personal_order(MoveOrder.new(Vector3(-12.0, 0.0, -10.0))))
	var g1: int = board.allocate_group_id()
	var g2: int = board.allocate_group_id()
	var t0: WorkTask = board.register_gather_task(rocks[0], g1)["task"] as WorkTask
	t0.excluded_unit_ids[lb.get_instance_id()] = true
	var t1: WorkTask = board.register_gather_task(rocks[1], g2)["task"] as WorkTask
	t1.excluded_unit_ids[la.get_instance_id()] = true # Only lb could work t1 while la is excluded.

	var lb_rev_before: int = lb.get_order_revision()
	var hits_inside_cb := [-1]
	var triggered := [false]
	var cb := func(waiting_task: WorkTask, _reason: String) -> void:
		if not triggered[0] and waiting_task == t0:
			triggered[0] = true
			hits_inside_cb[0] = disp.get_structural_eligibility_cache_hit_count()
			# Downgrade lb aptitude to valid CHILD Direct Descendant mid-flush (CHILD cannot gather STONE -> structural task incompatibility)!
			var child_def := lb.get_definition().duplicate() as CharacterDefinition
			child_def.founding_house_origin = CharacterDefinition.FoundingHouseOrigin.DIRECT_DESCENDANT
			child_def.age_stage = CharacterDefinition.AgeStage.CHILD
			assert_true(child_def.is_valid(), "OPT2-T21: Valid CHILD CharacterDefinition")
			lb.definition = child_def
	disp.task_waiting.connect(cb)

	var c0 := _capture_opt2_counters(disp)
	disp._flush_dispatch()
	disp.task_waiting.disconnect(cb)
	var c1 := _capture_opt2_counters(disp)
	var d := _delta_counters(c0, c1)

	assert_true(triggered[0], "OPT2-T21: task_waiting callback fired during pending evaluation")
	assert_true(hits_inside_cb[0] - int(c0["hits"]) >= 2, "OPT2-T21: Eval cache WAS populated & hit before aptitude mutation")
	assert_true(d["invalidations"] >= 1, "OPT2-T21: task_waiting invalidated eval cache")

	# Without cache invalidation, t1 would see lb as cached ADULT/IDLE and attempt _try_dispatch_unit_to_task
	# (leaving authority_revals == 1 and t1 in PENDING_WORKERS).
	# With proper invalidation: pre-nav catches age_restricted_task (structural) for lb and manually_overridden for la,
	# zero workers provide temporary wait, authority_revals == 0, and t1 transitions cleanly to BLOCKED_REAUTHORIZATION!
	assert_eq(d["authority_revals"], 0, "OPT2-T21: Structural incompatibility caught in pre-nav without touching _try_dispatch_unit_to_task")
	assert_null(t1.assigned_unit, "OPT2-T21: Downgraded lb never assigned to stone")
	assert_null(lb.get_current_order())
	assert_eq(lb.get_order_revision(), lb_rev_before, "OPT2-T21: leader_b revision untouched")
	assert_eq(t1.state, WorkTask.State.BLOCKED_REAUTHORIZATION, "OPT2-T21: With la excluded and lb structurally ineligible, t1 MUST block for reauthorization")
	assert_eq(disp._check_pre_nav_eligibility(lb, t1), UnitControlPermissions.REASON_AGE_RESTRICTED_TASK, "OPT2-T21: Matches uncached structural classification for lb")
	assert_eq(disp._check_pre_nav_eligibility(la, t1), "manually_overridden", "OPT2-T21: Matches uncached 4-category precedence (manual before temporary) for la")
	assert_false(board.has_pending_dispatch_lease(t0.task_id))
	assert_false(board.has_pending_dispatch_lease(t1.task_id))
	await _teardown_main(ctx)
