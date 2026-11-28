class_name MainScene
extends Node3D
## Root composition script connecting level data, world navigation, economy runtime,
## units, selection, and camera rig without relying on hidden singletons or autoloads.

const FOOD_DEFINITION: ResourceDefinition = preload("res://data/resources/food.tres")
const WOOD_DEFINITION: ResourceDefinition = preload("res://data/resources/wood.tres")
const STONE_DEFINITION: ResourceDefinition = preload("res://data/resources/stone.tres")
const SHELTER_BASIC_DEFINITION: BuildingDefinition = preload("res://data/buildings/shelter_basic.tres")
const STORAGE_DEPOT_DEFINITION: BuildingDefinition = preload("res://data/buildings/storage_depot.tres")
const TREE_SOURCE_SCENE: PackedScene = preload("res://src/economy/sources/tree_source.tscn")
const ROCK_SOURCE_SCENE: PackedScene = preload("res://src/economy/sources/rock_source.tscn")
const BUSH_SOURCE_SCENE: PackedScene = preload("res://src/economy/sources/bush_source.tscn")

@export var use_provenance_economy: bool = false
@export var automatic_cancellation_recovery: bool = true
@export var use_d2_2_hud: bool = false
## Explicit R-03A playable multi-source grove on MainScene (preserves TestMap's 6 canonical sources).
@export var include_playable_community_grove: bool = true
## Experimental provisional D-05 personal post-move wait duration (3 / 8 / 15 s candidates; 8.0 s provisional).
@export var experimental_personal_post_move_wait_sec: float = Unit.DEFAULT_EXPERIMENTAL_POST_MOVE_WAIT_SEC:
	set(value):
		var clamped: float = maxf(value, 0.0) if is_finite(value) else 0.0
		experimental_personal_post_move_wait_sec = clamped
		if is_node_ready() and not _applying_experimental_wait:
			set_experimental_personal_post_move_wait_sec(clamped)

@onready var _test_map: TestMap = $TestMap
@onready var _camera_rig: RtsCameraRig = $RtsCameraRig
@onready var _units_root: Node3D = $Units
@onready var _selection_manager: SelectionManager = $SelectionManager
@onready var _command_controller: CommandController = $CommandController
@onready var _input_controller: RtsInputController = $RtsInputController
@onready var _community_work_board: CommunityWorkBoard = get_node_or_null("CommunityWorkBoard") as CommunityWorkBoard
@onready var _community_task_dispatcher: CommunityTaskDispatcher = get_node_or_null("CommunityTaskDispatcher") as CommunityTaskDispatcher
@onready var _destination_marker: DestinationMarker = $DestinationMarker
@onready var _economy_clock: EconomyClockController = get_node_or_null("EconomyClockController") as EconomyClockController
@onready var _placement_controller: PlacementController = get_node_or_null("PlacementController") as PlacementController
@onready var _selection_box_overlay: SelectionBoxOverlay = $UiLayer/SelectionBoxOverlay
@onready var _resource_hud: ResourceHud = get_node_or_null("UiLayer/ResourceHud") as ResourceHud
@onready var _placement_test_overlay: PlacementTestOverlay = get_node_or_null("UiLayer/PlacementTestOverlay") as PlacementTestOverlay
@onready var _community_selection_actions_hud: CommunitySelectionActionsHud = get_node_or_null("UiLayer/CommunitySelectionActionsHud") as CommunitySelectionActionsHud
@onready var _autonomous_gather_feedback: AutonomousGatherFeedback = get_node_or_null("UiLayer/AutonomousGatherFeedback") as AutonomousGatherFeedback

var _time_provider: SimulatedWorldTimeProvider = null
var _camp_storage_zone: CampStorageZone = null
var _ground_pile_manager: GroundPileManager = null
var _settlement_inventory: SettlementInventory = null
var _construction_sites_root: Node3D = null
var _construction_manager: ConstructionManager = null
var _community_extra_sources_root: Node3D = null
var _test_workers_controller: TemporaryTestWorkersController = null
var _economy_domain_owner_token: RefCounted = null
var _economy_world_ref: WeakRef = null
var _economy_region_id: StringName = &"default"
var _last_domain_release_result: Dictionary = {}
var _pending_controlled_teardown: Dictionary = {}
var _economy_admission_reason: String = ""
var _d2_hud_root: D2HudRoot = null
var _applying_experimental_wait: bool = false
var _b4_test_pause_controller: D2SimulationPauseController = null
var _b4_test_pause_hotkey_node: Node = null


class _B4TestPauseHotkeyHandler extends Node:
	var _pause_ctrl: D2SimulationPauseController = null
	var _feedback: AutonomousGatherFeedback = null

	func _init(pause_ctrl: D2SimulationPauseController, feedback: AutonomousGatherFeedback) -> void:
		name = "B4TestPauseHotkeyHandler"
		process_mode = Node.PROCESS_MODE_ALWAYS
		set_process(false)
		set_physics_process(false)
		_pause_ctrl = pause_ctrl
		_feedback = feedback

	func _unhandled_input(event: InputEvent) -> void:
		if _pause_ctrl == null or not is_instance_valid(_pause_ctrl):
			return
		if event is InputEventKey:
			var key_ev: InputEventKey = event as InputEventKey
			if key_ev.pressed and not key_ev.echo and key_ev.physical_keycode == KEY_P:
				if _pause_ctrl.has_reason(D2SimulationPauseController.REASON_HUD_PAUSE):
					_pause_ctrl.release_pause(D2SimulationPauseController.REASON_HUD_PAUSE)
				else:
					_pause_ctrl.request_pause(D2SimulationPauseController.REASON_HUD_PAUSE)
				var now_paused: bool = _pause_ctrl.is_paused()
				print("[R-03B HB-06] Simulation paused = %s (P key)" % str(now_paused))
				if _feedback != null and is_instance_valid(_feedback):
					if now_paused:
						_feedback.show_message("Simulação pausada (pressione P para retomar — teste HB-06)")
					else:
						_feedback.show_message("Simulação retomada (teste HB-06)")
				var vp: Viewport = get_viewport()
				if vp != null:
					vp.set_input_as_handled()


func _ready() -> void:
	_apply_experimental_cli_overrides()

	if _test_map != null and _camera_rig != null:
		_camera_rig.set_map_bounds(_test_map.get_map_bounds())

	var world_nav: WorldNavigation = _test_map.get_navigation() if _test_map != null else null
	if _units_root != null:
		if not _units_root.child_entered_tree.is_connected(_on_units_root_child_entered):
			_units_root.child_entered_tree.connect(_on_units_root_child_entered)
		for child: Node in _units_root.get_children():
			if child is Unit:
				var unit_node: Unit = child as Unit
				if world_nav != null:
					unit_node.set_world_navigation(world_nav)
				unit_node.personal_post_move_wait_sec = experimental_personal_post_move_wait_sec

	_setup_playable_community_grove(world_nav)
	_setup_economy(world_nav)
	_setup_construction(world_nav)
	if use_provenance_economy:
		var admission := ReservedWithdrawalCoordinator.admit_empty_provenance_units(
			get_units(), _units_root, _camp_storage_zone, _settlement_inventory, _economy_region_id
		)
		_economy_admission_reason = String(admission.get("reason", "invalid_domain")) if not admission.ok else ""
		if not _economy_admission_reason.is_empty():
			print("Economia RTS bloqueada: ", _economy_admission_reason)

	if _command_controller != null:
		_command_controller.configure(_selection_manager, world_nav, _destination_marker)
		_command_controller.configure_economy(
			_settlement_inventory, _camp_storage_zone, _economy_region_id,
			use_provenance_economy, _economy_admission_reason
		)
		if not _command_controller.command_rejected.is_connected(_on_command_rejected):
			_command_controller.command_rejected.connect(_on_command_rejected)

	if _economy_admission_reason.is_empty():
		_setup_placement(world_nav)

	if _input_controller != null:
		_input_controller.configure(
			_selection_manager,
			_camera_rig,
			_selection_box_overlay,
			_command_controller,
			_placement_controller if _economy_admission_reason.is_empty() else null
		)

	_setup_community_work(world_nav)

	if use_d2_2_hud:
		if _resource_hud != null:
			_resource_hud.unbind()
			_resource_hud.visible = false
			var legacy_stockpile: SettlementStockpilePanel = _resource_hud.get_stockpile_panel()
			if legacy_stockpile != null:
				legacy_stockpile.visible = false
			var legacy_unit_panel: SelectedUnitPanel = _resource_hud.get_selected_unit_panel()
			if legacy_unit_panel != null:
				legacy_unit_panel.visible = false
		_setup_d2_hud()
	elif _resource_hud != null:
		_resource_hud.configure(
			_settlement_inventory,
			_selection_manager,
			_camp_storage_zone,
			_ground_pile_manager,
			_community_work_board
		)
	_setup_b4_test_pause_hotkey_if_requested()


func _apply_experimental_cli_overrides() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--experimental-post-move-wait-sec="):
			var raw_val: String = arg.substr("--experimental-post-move-wait-sec=".length()).strip_edges()
			if raw_val.is_valid_float():
				var parsed: float = float(raw_val)
				var clamped: float = maxf(parsed, 0.0) if is_finite(parsed) else Unit.DEFAULT_EXPERIMENTAL_POST_MOVE_WAIT_SEC
				_applying_experimental_wait = true
				experimental_personal_post_move_wait_sec = clamped
				_applying_experimental_wait = false
				print("[R-03B D-05] experimental_personal_post_move_wait_sec = %.1f s (CLI)" % clamped)


func _setup_b4_test_pause_hotkey_if_requested() -> void:
	if use_d2_2_hud:
		return
	var requested: bool = false
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--b4-test-pause-hotkey":
			requested = true
			break
	if not requested:
		return
	if _b4_test_pause_controller == null:
		_b4_test_pause_controller = D2SimulationPauseController.new()
		_b4_test_pause_controller.name = "B4TestPauseController"
		add_child(_b4_test_pause_controller)
		_b4_test_pause_controller.configure(_camera_rig, _economy_clock)
	if _b4_test_pause_hotkey_node == null:
		_b4_test_pause_hotkey_node = _B4TestPauseHotkeyHandler.new(_b4_test_pause_controller, _autonomous_gather_feedback)
		add_child(_b4_test_pause_hotkey_node)
	print("[R-03B HB-06] B4 test pause hotkey enabled (P key -> cooperative D2SimulationPauseController)")


func _on_units_root_child_entered(node: Node) -> void:
	if node is Unit and is_instance_valid(node):
		(node as Unit).personal_post_move_wait_sec = experimental_personal_post_move_wait_sec


func _setup_d2_hud() -> void:
	var ui_layer: Node = get_node_or_null("UiLayer")
	if ui_layer == null:
		return
	_d2_hud_root = D2HudRoot.new()
	_d2_hud_root.name = "D2HudRoot"
	ui_layer.add_child(_d2_hud_root)
	var build_defs: Array[BuildingDefinition] = [SHELTER_BASIC_DEFINITION, STORAGE_DEPOT_DEFINITION]
	var active_placement: PlacementController = _placement_controller if _economy_admission_reason.is_empty() else null
	_d2_hud_root.configure(
		_settlement_inventory,
		_camp_storage_zone,
		_ground_pile_manager,
		_camera_rig,
		_economy_clock,
		_selection_manager,
		get_units(),
		active_placement,
		build_defs
	)
	if not _d2_hud_root.layout_updated.is_connected(_on_d2_layout_updated):
		_d2_hud_root.layout_updated.connect(_on_d2_layout_updated)
	_on_d2_layout_updated(_d2_hud_root.get_current_scale())


func _on_d2_layout_updated(_scale_factor: float) -> void:
	if _d2_hud_root == null or not is_instance_valid(_d2_hud_root):
		return
	var debug_panel: Control = get_node_or_null("UiLayer/DebugOverlay/Panel") as Control
	if debug_panel != null:
		debug_panel.offset_top = _d2_hud_root.get_debug_overlay_top_offset()


func _setup_placement(world_nav: WorldNavigation) -> void:
	if _placement_controller != null:
		_placement_controller.configure(
			_camera_rig,
			_test_map,
			world_nav,
			_camp_storage_zone,
			_ground_pile_manager,
			self,
			_units_root
		)
		if not _placement_controller.placement_confirmed.is_connected(_on_placement_confirmed):
			_placement_controller.placement_confirmed.connect(_on_placement_confirmed)
	if _placement_test_overlay != null and _placement_controller != null:
		_placement_test_overlay.configure(
			_placement_controller,
			SHELTER_BASIC_DEFINITION,
			STORAGE_DEPOT_DEFINITION
		)
		_placement_test_overlay.configure_construction(
			_construction_manager,
			_command_controller,
			_selection_manager,
			_input_controller
		)
		if _test_workers_controller == null:
			_test_workers_controller = TemporaryTestWorkersController.new()
		_test_workers_controller.configure(
			_units_root,
			world_nav,
			_camp_storage_zone,
			_selection_manager,
			_construction_sites_root,
			_settlement_inventory,
			_economy_region_id,
			use_provenance_economy
		)
		_placement_test_overlay.configure_test_workers(_test_workers_controller)
		_placement_test_overlay.use_game_catalog()
		_placement_test_overlay.use_context_inspector()
		if use_d2_2_hud:
			_placement_test_overlay.set_placement_status_banner_suppressed(true)
		if _autonomous_gather_feedback != null and is_instance_valid(_autonomous_gather_feedback):
			_autonomous_gather_feedback.bind_top_avoidance_target(_placement_test_overlay.get_status_banner_control())
	if _placement_controller != null and not use_d2_2_hud:
		var construction_hud := ConstructionHud.new()
		construction_hud.name = "ConstructionHud"
		$UiLayer.add_child(construction_hud)
		construction_hud.configure(_placement_controller, [SHELTER_BASIC_DEFINITION, STORAGE_DEPOT_DEFINITION])
	var inspector := BuildingInspectorPanel.new()
	inspector.name = "BuildingInspectorPanel"
	$UiLayer.add_child(inspector)
	var d3_manager := _construction_manager if use_provenance_economy and _economy_admission_reason.is_empty() else null
	inspector.configure(_input_controller, _selection_manager, d3_manager, get_node_or_null("UiLayer/DebugOverlay/Panel") as Control)


func _setup_construction(world_nav: WorldNavigation) -> void:
	_construction_sites_root = get_node_or_null("ConstructionSites") as Node3D
	if _construction_sites_root == null:
		_construction_sites_root = Node3D.new()
		_construction_sites_root.name = "ConstructionSites"
		add_child(_construction_sites_root)

	_construction_manager = get_node_or_null("ConstructionManager") as ConstructionManager
	if _construction_manager == null:
		_construction_manager = ConstructionManager.new()
		_construction_manager.name = "ConstructionManager"
		add_child(_construction_manager)

	var defs: Dictionary = {
		&"food": FOOD_DEFINITION,
		&"wood": WOOD_DEFINITION,
		&"stone": STONE_DEFINITION,
	}
	_construction_manager.configure(
		_construction_sites_root,
		_settlement_inventory,
		defs,
		_camp_storage_zone,
		world_nav,
		_economy_region_id
	)
	if use_provenance_economy and automatic_cancellation_recovery:
		_construction_manager.enable_cancellation_recovery()


func set_experimental_personal_post_move_wait_sec(seconds: float) -> void:
	var clamped: float = maxf(seconds, 0.0) if is_finite(seconds) else 0.0
	_applying_experimental_wait = true
	experimental_personal_post_move_wait_sec = clamped
	_applying_experimental_wait = false
	if _units_root == null or not is_instance_valid(_units_root):
		return
	for child: Node in _units_root.get_children():
		if child is Unit and is_instance_valid(child):
			(child as Unit).personal_post_move_wait_sec = clamped


func preflight_economic_teardown() -> Dictionary:
	if _ground_pile_manager == null or _settlement_inventory == null:
		return {"ok": false, "reason": "missing_economy"}
	if _settlement_inventory.is_transaction_busy():
		return {"ok": false, "reason": "transaction_in_progress"}
	var custody := CancellationLifecycleGuard.inspect_storage(_ground_pile_manager)
	if not custody.ok:
		return custody
	for unit: Unit in get_units():
		var load := unit.get_carry_load()
		if unit._is_reserved_withdrawal_locked() or load.is_transaction_busy():
			return {"ok": false, "reason": "transaction_in_progress"}
		if not load.is_empty() or load.get_current_weight() > 0 or (load.is_provenance_enabled() and not load.validate_provenance()):
			return {"ok": false, "reason": "pending_material_obligation"}
	return {"ok": true, "reason": ""}


## Explicit internal entry; no UI/quit binding is introduced. _exit_tree cannot veto free().
func request_controlled_teardown() -> Dictionary:
	var check := preflight_economic_teardown()
	if not check.ok:
		return check
	if get_parent() == null or not is_inside_tree():
		return {"ok": false, "reason": "invalid_scene"}
	# Quiesce cooperative economic entry points before tree-exit observers run.
	# Keep local owners: _exit_tree clears MainScene's composition references.
	var storage := _ground_pile_manager
	var inventory := _settlement_inventory
	var camp := _camp_storage_zone
	var world := get_world_3d()
	var tree := get_tree()
	var domain_owner := _economy_domain_owner_token
	var region := storage.get_bound_withdrawal_region()
	if region.is_empty():
		region = _economy_region_id
	var authority := CancellationRecoveryTransaction._authority(world, region)
	if authority != null and (authority.storage == null or authority.storage.get_ref() != storage or authority.has_active_operation()):
		return {"ok": false, "reason": "ambiguous_or_busy_economic_domain"}
	var teardown_token := RefCounted.new()
	var units_snapshot: Array[Unit] = get_units()
	var loads: Array[UnitCarryLoad] = []
	var orders: Array[Dictionary] = []
	if authority != null:
		authority.is_executing = true
	inventory._is_delivering = true
	storage._is_preparing_withdrawal = true
	if is_instance_valid(camp):
		camp._coordinator_transaction_locked = true
	for unit: Unit in units_snapshot:
		var load := unit.get_carry_load()
		loads.append(load)
		var teardown_entry: Dictionary = unit._begin_controlled_teardown(teardown_token)
		if not teardown_entry.is_empty():
			orders.append(teardown_entry)
		load._coordinator_transaction_locked = true
		load._provenance_busy = true
	_teardown_community_work()
	get_parent().remove_child(self)
	for load: UnitCarryLoad in loads:
		load._coordinator_transaction_locked = false
		load._provenance_busy = false
	if is_instance_valid(camp):
		camp._coordinator_transaction_locked = false
	storage._is_preparing_withdrawal = false
	inventory._is_delivering = false
	if authority != null:
		authority.is_executing = false
	return _reconcile_controlled_teardown({
		"token": teardown_token,
		"units": units_snapshot,
		"orders": orders,
		"storage": storage,
		"inventory": inventory,
		"world": world,
		"tree": tree,
		"domain_owner": domain_owner,
		"region": region,
	})


func complete_pending_controlled_teardown() -> Dictionary:
	if _pending_controlled_teardown.is_empty():
		return {"ok": false, "reason": "no_pending_teardown", "failures": []}
	return _reconcile_controlled_teardown(_pending_controlled_teardown)


func _reconcile_controlled_teardown(ctx: Dictionary) -> Dictionary:
	var teardown_token: RefCounted = ctx.get("token") as RefCounted
	var units_snapshot: Array = ctx.get("units", []) as Array
	var orders: Array = ctx.get("orders", []) as Array
	var storage: GroundPileManager = ctx.get("storage") as GroundPileManager
	var inventory: SettlementInventory = ctx.get("inventory") as SettlementInventory
	var world: World3D = ctx.get("world") as World3D
	var tree: SceneTree = ctx.get("tree") as SceneTree
	var domain_owner: RefCounted = ctx.get("domain_owner") as RefCounted
	var region: StringName = ctx.get("region", &"") as StringName

	var failures: Array[Dictionary] = []
	var failed_unit_ids: Dictionary = {}
	for raw_entry: Variant in orders:
		var entry: Dictionary = raw_entry as Dictionary
		var teardown_unit: Unit = entry.get("unit") as Unit
		var teardown_order: UnitOrder = entry.get("order") as UnitOrder
		var teardown_rev: int = int(entry.get("revision", -1))
		if teardown_order == null:
			continue
		if not is_instance_valid(teardown_unit):
			if teardown_order.is_active():
				failures.append({"classification": "order_still_active", "reason": "unit_invalid_with_active_order", "order": teardown_order})
			elif not _is_order_terminally_reconciled(teardown_order, null):
				failures.append({"classification": "unreconciled_terminal_record", "reason": "unit_invalid_unreconciled_order", "order": teardown_order})
			continue

		if teardown_order.is_active():
			var finalized: bool = teardown_unit._finalize_controlled_teardown_order(teardown_token, teardown_order, teardown_rev)
			if finalized:
				if not _is_unit_reconciled_after_teardown(teardown_unit, teardown_order, teardown_rev):
					failures.append({"classification": "unreconciled_terminal_record", "reason": "teardown_postcondition_failed", "unit": teardown_unit, "order": teardown_order})
					failed_unit_ids[teardown_unit.get_instance_id()] = true
			else:
				if _is_unit_reconciled_after_teardown(teardown_unit, teardown_order, teardown_rev):
					teardown_unit._clear_controlled_teardown_token(teardown_token)
				else:
					var failure := _classify_teardown_finalization_failure(teardown_unit, teardown_order, teardown_token, teardown_rev)
					failures.append(failure)
					failed_unit_ids[teardown_unit.get_instance_id()] = true
		else:
			teardown_unit._clear_controlled_teardown_token(teardown_token)
			if not _is_unit_reconciled_after_teardown(teardown_unit, teardown_order, teardown_rev):
				failures.append({"classification": "unreconciled_terminal_record", "reason": "terminal_order_unreconciled", "unit": teardown_unit, "order": teardown_order})
				failed_unit_ids[teardown_unit.get_instance_id()] = true

	for raw_unit: Variant in units_snapshot:
		var unit: Unit = raw_unit as Unit
		if not is_instance_valid(unit):
			continue
		var remaining: UnitOrder = unit.get_current_order()
		if remaining != null and not failed_unit_ids.has(unit.get_instance_id()):
			failures.append({
				"classification": "order_still_active" if remaining.is_active() else "unreconciled_terminal_record",
				"reason": "remaining_unit_order",
				"unit": unit,
				"order": remaining,
			})

	if not failures.is_empty():
		var primary_reason: String = String(failures[0].get("reason", "teardown_finalization_failed"))
		var pending := ctx.duplicate()
		pending["failures"] = failures
		pending["reason"] = primary_reason
		_pending_controlled_teardown = pending
		return {"ok": false, "reason": primary_reason, "failures": failures}

	if storage != null:
		storage.cleanup()
	_last_domain_release_result = ReservedWithdrawalCoordinator.release_regional_domain(world, region, storage, domain_owner, tree, inventory)
	if not bool(_last_domain_release_result.get("ok", false)):
		var release_reason: String = String(_last_domain_release_result.get("reason", "domain_release_failed"))
		var release_failures: Array[Dictionary] = [{"classification": "domain_release_failed", "reason": release_reason}]
		var pending_rel := ctx.duplicate()
		pending_rel["failures"] = release_failures
		pending_rel["reason"] = release_reason
		_pending_controlled_teardown = pending_rel
		return {"ok": false, "reason": release_reason, "failures": release_failures}

	_pending_controlled_teardown = {}
	queue_free()
	return {"ok": true, "reason": "", "failures": []}


static func _is_order_terminally_reconciled(order: UnitOrder, unit: Unit) -> bool:
	if order == null or not order.is_finished() or not order.was_finished_notified():
		return false
	if order.status == UnitOrder.Status.CANCELLED and order.get_interruption_cause() == UnitOrder.InterruptionCause.NONE:
		return false
	if unit != null and is_instance_valid(unit) and unit.get_current_order() != null:
		return false
	return true


static func _is_unit_reconciled_after_teardown(unit: Unit, order: UnitOrder, initial_rev: int) -> bool:
	if not is_instance_valid(unit):
		return _is_order_terminally_reconciled(order, null)
	if not _is_order_terminally_reconciled(order, unit):
		return false
	if unit.get_control_mode() != UnitControlState.ControlMode.COMMUNITY_FREE:
		return false
	if order.status == UnitOrder.Status.CANCELLED and initial_rev >= 0 and unit.get_order_revision() <= initial_rev:
		return false
	return true


static func _classify_teardown_finalization_failure(
	unit: Unit,
	order: UnitOrder,
	token: RefCounted,
	expected_rev: int
) -> Dictionary:
	if unit.is_inside_tree() or not unit._is_exiting_tree:
		return {"classification": "incompatible_context", "reason": "unit_not_exiting_tree", "unit": unit, "order": order}
	if unit._controlled_teardown_token != token:
		return {"classification": "incompatible_identity", "reason": "teardown_token_mismatch", "unit": unit, "order": order}
	if unit.get_current_order() != order or unit.get_order_revision() != expected_rev:
		return {"classification": "incompatible_identity", "reason": "order_or_revision_mismatch", "unit": unit, "order": order}
	if unit._is_reserved_withdrawal_locked() or not order.can_cancel_now() or order.is_active():
		return {"classification": "transactional_finalization_refused", "reason": "order_still_active_locked", "unit": unit, "order": order}
	return {"classification": "unreconciled_terminal_record", "reason": "teardown_finalization_failed", "unit": unit, "order": order}


func _on_placement_confirmed(
	definition: BuildingDefinition,
	world_position: Vector3,
	_result: PlacementValidator.ValidationResult
) -> void:
	if _construction_manager != null and is_instance_valid(_construction_manager):
		_construction_manager.try_create_site_from_placement(definition, world_position)


func _on_command_rejected(_pick: PickResult, reason: String) -> void:
	if _autonomous_gather_feedback == null or not is_instance_valid(_autonomous_gather_feedback):
		return
	match reason:
		UnitControlPermissions.REASON_PERSONAL_CONTROL_DENIED:
			_autonomous_gather_feedback.show_message("Moradores da comunidade não recebem comandos diretos.")
		UnitControlPermissions.REASON_AGE_RESTRICTED_TASK:
			_autonomous_gather_feedback.show_message("Esta unidade não pode executar esta tarefa pesada.")


func _exit_tree() -> void:
	if _b4_test_pause_hotkey_node != null and is_instance_valid(_b4_test_pause_hotkey_node):
		_b4_test_pause_hotkey_node.queue_free()
	_b4_test_pause_hotkey_node = null
	if _b4_test_pause_controller != null and is_instance_valid(_b4_test_pause_controller):
		_b4_test_pause_controller.unbind()
		_b4_test_pause_controller.queue_free()
	_b4_test_pause_controller = null
	if _units_root != null and is_instance_valid(_units_root):
		if _units_root.child_entered_tree.is_connected(_on_units_root_child_entered):
			_units_root.child_entered_tree.disconnect(_on_units_root_child_entered)
	_teardown_community_work()
	_community_extra_sources_root = null
	if _command_controller != null and is_instance_valid(_command_controller):
		if _command_controller.command_rejected.is_connected(_on_command_rejected):
			_command_controller.command_rejected.disconnect(_on_command_rejected)
	if _placement_controller != null and is_instance_valid(_placement_controller):
		if _placement_controller.placement_confirmed.is_connected(_on_placement_confirmed):
			_placement_controller.placement_confirmed.disconnect(_on_placement_confirmed)
	if _resource_hud != null:
		_resource_hud.unbind()
	if _d2_hud_root != null and is_instance_valid(_d2_hud_root):
		if _d2_hud_root.layout_updated.is_connected(_on_d2_layout_updated):
			_d2_hud_root.layout_updated.disconnect(_on_d2_layout_updated)
		_d2_hud_root.unbind()
	_d2_hud_root = null
	if _ground_pile_manager != null:
		var world: World3D = get_world_3d()
		if world == null and _economy_world_ref != null:
			world = _economy_world_ref.get_ref() as World3D
		var release_region: StringName = _ground_pile_manager.get_bound_withdrawal_region()
		if release_region.is_empty():
			release_region = _economy_region_id
		var domain_busy: bool = (
			(world != null and ReservedWithdrawalCoordinator.is_region_transaction_active_readonly(world, release_region))
			or _ground_pile_manager.is_locked()
			or _ground_pile_manager.is_batch_active()
			or (_settlement_inventory != null and _settlement_inventory.is_transaction_busy())
		)
		if domain_busy:
			if world != null and get_tree() != null and _economy_domain_owner_token != null:
				_last_domain_release_result = ReservedWithdrawalCoordinator.release_regional_domain(
					world,
					release_region,
					_ground_pile_manager,
					_economy_domain_owner_token,
					get_tree(),
					_settlement_inventory
				)
			else:
				_last_domain_release_result = {
					"ok": false,
					"released": false,
					"reason": "busy",
					"region_id": release_region,
				}
		else:
			_ground_pile_manager.cleanup()
			if world != null and get_tree() != null and _economy_domain_owner_token != null:
				_last_domain_release_result = ReservedWithdrawalCoordinator.release_regional_domain(
					world,
					release_region,
					_ground_pile_manager,
					_economy_domain_owner_token,
					get_tree(),
					_settlement_inventory
				)
			else:
				_last_domain_release_result = {
					"ok": false,
					"released": false,
					"reason": "missing_world_or_tree",
					"region_id": release_region,
				}
		_ground_pile_manager = null
	_economy_domain_owner_token = null
	_economy_world_ref = null
	_construction_manager = null
	_construction_sites_root = null
	_test_workers_controller = null
	_settlement_inventory = null
	_time_provider = null


func _setup_economy(world_nav: WorldNavigation) -> void:
	if _test_map == null:
		return
	_camp_storage_zone = _test_map.get_camp_storage_zone()
	var camp_piles_root: Node3D = _test_map.get_camp_piles_root()
	if _camp_storage_zone == null or camp_piles_root == null:
		return

	_camp_storage_zone.set_world_navigation(world_nav)
	_time_provider = SimulatedWorldTimeProvider.new(0.0)
	var definitions: Dictionary = {
		&"food": FOOD_DEFINITION,
		&"wood": WOOD_DEFINITION,
		&"stone": STONE_DEFINITION,
	}
	_ground_pile_manager = GroundPileManager.new(
		definitions,
		_camp_storage_zone,
		camp_piles_root,
		_time_provider
	)
	_economy_domain_owner_token = RefCounted.new()
	_ground_pile_manager.bind_domain_owner(_economy_domain_owner_token)
	var world: World3D = get_world_3d()
	_economy_world_ref = weakref(world) if world != null else null
	_last_domain_release_result = {}
	_settlement_inventory = SettlementInventory.new(_ground_pile_manager)

	if _economy_clock == null:
		_economy_clock = EconomyClockController.new()
		_economy_clock.name = "EconomyClockController"
		add_child(_economy_clock)
	_economy_clock.configure(_ground_pile_manager, _time_provider)


func get_units() -> Array[Unit]:
	var result: Array[Unit] = []
	if _units_root == null:
		return result
	for child: Node in _units_root.get_children():
		if child is Unit:
			result.append(child as Unit)
	return result


func get_test_map() -> TestMap:
	return _test_map


func get_selection_manager() -> SelectionManager:
	return _selection_manager


func get_input_controller() -> RtsInputController:
	return _input_controller


func get_selection_box_overlay() -> SelectionBoxOverlay:
	return _selection_box_overlay


func get_resource_hud() -> ResourceHud:
	return _resource_hud


func get_d2_hud_root() -> D2HudRoot:
	return _d2_hud_root


func get_command_controller() -> CommandController:
	return _command_controller


func get_destination_marker() -> DestinationMarker:
	return _destination_marker


func get_camp_storage_zone() -> CampStorageZone:
	return _camp_storage_zone


func get_ground_pile_manager() -> GroundPileManager:
	return _ground_pile_manager


func get_settlement_inventory() -> SettlementInventory:
	return _settlement_inventory


func get_economy_clock() -> EconomyClockController:
	return _economy_clock


func get_time_provider() -> SimulatedWorldTimeProvider:
	return _time_provider


func get_placement_controller() -> PlacementController:
	return _placement_controller


func get_placement_test_overlay() -> PlacementTestOverlay:
	return _placement_test_overlay


func get_construction_manager() -> ConstructionManager:
	return _construction_manager


func get_construction_sites_root() -> Node3D:
	return _construction_sites_root


func _setup_playable_community_grove(_world_nav: WorldNavigation) -> void:
	if not include_playable_community_grove or _test_map == null:
		return
	var map_sources_root: Node3D = _test_map.get_resource_sources_root()
	if map_sources_root != null and map_sources_root.get_node_or_null("WoodTree03") != null:
		return
	if _community_extra_sources_root != null and is_instance_valid(_community_extra_sources_root):
		return

	# Parent under TestMap (sibling of TestMap/ResourceSources) so WorldNavigation bakes
	# all extra ResourceSource SolidBody colliders automatically on initial bake while
	# preserving TestMap.get_resource_sources() == 6 canonical sources.
	_community_extra_sources_root = Node3D.new()
	_community_extra_sources_root.name = "PlayableCommunitySources"
	_community_extra_sources_root.set_meta(&"region_id", _economy_region_id)
	_test_map.add_child(_community_extra_sources_root)

	var grove_specs: Array[Dictionary] = [
		{"scene": TREE_SOURCE_SCENE, "name": "WoodTree03", "id": &"wood_tree_03", "pos": Vector3(13.8, 0.0, -1.5), "amount": 24, "extract": 2},
		{"scene": TREE_SOURCE_SCENE, "name": "WoodTree04", "id": &"wood_tree_04", "pos": Vector3(14.6, 0.0, 0.8), "amount": 24, "extract": 2},
		{"scene": TREE_SOURCE_SCENE, "name": "WoodTree05", "id": &"wood_tree_05", "pos": Vector3(16.8, 0.0, -0.2), "amount": 24, "extract": 2},
		{"scene": TREE_SOURCE_SCENE, "name": "WoodTree06", "id": &"wood_tree_06", "pos": Vector3(20.2, 0.0, 0.8), "amount": 24, "extract": 2},
		{"scene": ROCK_SOURCE_SCENE, "name": "StoneRock03", "id": &"stone_rock_03", "pos": Vector3(-15.0, 0.0, 3.0), "amount": 18, "extract": 1},
		{"scene": ROCK_SOURCE_SCENE, "name": "StoneRock04", "id": &"stone_rock_04", "pos": Vector3(-17.0, 0.0, 4.8), "amount": 18, "extract": 1},
		{"scene": BUSH_SOURCE_SCENE, "name": "FoodBush03", "id": &"food_bush_03", "pos": Vector3(5.5, 0.0, 8.5), "amount": 30, "extract": 2},
		{"scene": BUSH_SOURCE_SCENE, "name": "FoodBush04", "id": &"food_bush_04", "pos": Vector3(1.5, 0.0, 11.5), "amount": 30, "extract": 2},
	]
	for spec: Dictionary in grove_specs:
		var packed: PackedScene = spec["scene"] as PackedScene
		var src: ResourceSource = packed.instantiate() as ResourceSource
		src.name = String(spec["name"])
		src.source_id = spec["id"] as StringName
		src.initial_amount = int(spec["amount"])
		src.max_extract_per_operation = int(spec["extract"])
		src.position = spec["pos"] as Vector3
		_community_extra_sources_root.add_child(src)


func _setup_community_work(world_nav: WorldNavigation) -> void:
	if _community_work_board == null or _community_task_dispatcher == null:
		return
	var region_id: StringName = _economy_region_id
	if _construction_manager != null and is_instance_valid(_construction_manager):
		region_id = _construction_manager.get_region_id()

	_community_work_board.configure(region_id, get_world_3d())
	_community_task_dispatcher.configure(
		_community_work_board,
		_command_controller,
		world_nav,
		_units_root,
		_camp_storage_zone,
		_settlement_inventory,
		region_id,
		use_provenance_economy,
		_economy_admission_reason
	)
	if _input_controller is AutonomousGatherInput:
		var gather_input: AutonomousGatherInput = _input_controller as AutonomousGatherInput
		gather_input.configure_community_work(
			_community_work_board,
			_community_task_dispatcher,
			_autonomous_gather_feedback,
			use_provenance_economy,
			_economy_admission_reason,
			_community_selection_actions_hud
		)
		if _community_selection_actions_hud != null and is_instance_valid(_community_selection_actions_hud):
			_community_selection_actions_hud.configure(
				gather_input.get_source_selection_model(),
				_community_work_board,
				use_provenance_economy,
				_economy_admission_reason
			)


func _teardown_community_work() -> void:
	if _community_selection_actions_hud != null and is_instance_valid(_community_selection_actions_hud):
		_community_selection_actions_hud.unbind()
	if _input_controller is AutonomousGatherInput and is_instance_valid(_input_controller):
		(_input_controller as AutonomousGatherInput).teardown_community_work()
	if _community_task_dispatcher != null and is_instance_valid(_community_task_dispatcher):
		_community_task_dispatcher.teardown()
	if _community_work_board != null and is_instance_valid(_community_work_board):
		_community_work_board.teardown()


func get_community_work_board() -> CommunityWorkBoard:
	return _community_work_board


func get_community_task_dispatcher() -> CommunityTaskDispatcher:
	return _community_task_dispatcher


func get_source_selection_model() -> SourceSelectionModel:
	if _input_controller is AutonomousGatherInput:
		return (_input_controller as AutonomousGatherInput).get_source_selection_model()
	return null


func get_community_selection_actions_hud() -> CommunitySelectionActionsHud:
	return _community_selection_actions_hud


func get_autonomous_gather_feedback() -> AutonomousGatherFeedback:
	return _autonomous_gather_feedback


func get_economy_admission_reason() -> String:
	return _economy_admission_reason


func get_last_domain_release_result() -> Dictionary:
	return _last_domain_release_result.duplicate(true)
