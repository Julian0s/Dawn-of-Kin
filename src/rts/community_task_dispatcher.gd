class_name CommunityTaskDispatcher
extends Node
## Unified event-driven community task dispatcher for single and logically grouped gather tasks (wood, stone, food).
## Zero per-frame polling: reacts to board, unit, navigation, slot-release, and inventory signals via deferred coalesced passes.
## Never holds economic balances, never overwrites active manual orders, and never silently unblocks BLOCKED_REAUTHORIZATION.

signal task_assigned(task: WorkTask, unit: Unit, order: GatherResourceOrder)
signal task_waiting(task: WorkTask, reason: String)
signal task_blocked(task: WorkTask, reason: String)
signal task_feedback(message: String)
signal dispatch_batch_started()
signal dispatch_batch_finished()

var _board: CommunityWorkBoard = null
var _command_controller: CommandController = null
var _world_nav: WorldNavigation = null
var _units_root: Node = null
var _camp_zone: CampStorageZone = null
var _inventory: SettlementInventory = null
var _region_id: StringName = &"default"
var _use_provenance: bool = true
var _economy_admission_reason: String = ""

var _unit_callbacks: Dictionary = {}
## Pending order-level correlations awaiting Unit.order_interruption_cause_committed (ratified B2-R2 two-event contract).
var _pending_interruption_classifications: Dictionary = {}
## Pending dispatch demand flag (preserved name for existing integration probes).
var _flush_queued: bool = false
## True while exactly one deferred _on_deferred_flush_dispatch callback is pending for _config_epoch.
var _deferred_flush_scheduled: bool = false
var _dispatching: bool = false
var _cancelling_batch_depth: int = 0
var _is_tearing_down: bool = false
var _config_epoch: int = 0
## One-shot guard preventing a committed assignment's own notify_task_updated() from self-scheduling an idle rerun.
var _internal_assignment_notify_task: WorkTask = null
var _dispatch_request_count: int = 0
var _deferred_flush_schedule_count: int = 0
var _flush_execution_count: int = 0
var _structural_eligibility_eval_count: int = 0
var _structural_eligibility_cache_hit_count: int = 0
var _eval_cache_invalidation_count: int = 0
var _authority_revalidation_count: int = 0


func get_pending_interruption_classification_count() -> int:
	return _pending_interruption_classifications.size()


func get_dispatch_request_count() -> int:
	return _dispatch_request_count


func get_deferred_flush_schedule_count() -> int:
	return _deferred_flush_schedule_count


func get_flush_execution_count() -> int:
	return _flush_execution_count


func get_structural_eligibility_eval_count() -> int:
	return _structural_eligibility_eval_count


func get_structural_eligibility_cache_hit_count() -> int:
	return _structural_eligibility_cache_hit_count


func get_eval_cache_invalidation_count() -> int:
	return _eval_cache_invalidation_count


func get_authority_revalidation_count() -> int:
	return _authority_revalidation_count


func _ready() -> void:
	set_process(false)
	set_physics_process(false)


func _exit_tree() -> void:
	teardown()


func teardown() -> void:
	_config_epoch += 1
	_is_tearing_down = true
	_cancelling_batch_depth = 0
	_unbind_all()
	_board = null
	_command_controller = null
	_world_nav = null
	_units_root = null
	_camp_zone = null
	_inventory = null


func configure(
	p_board: CommunityWorkBoard,
	p_command_controller: CommandController,
	p_world_nav: WorldNavigation,
	p_units_root: Node,
	p_camp_zone: CampStorageZone,
	p_inventory: SettlementInventory,
	p_region_id: StringName = &"default",
	p_use_provenance: bool = true,
	p_economy_admission_reason: String = ""
) -> void:
	_config_epoch += 1
	_unbind_all()
	_is_tearing_down = false
	_board = p_board
	_command_controller = p_command_controller
	_world_nav = p_world_nav
	_units_root = p_units_root
	_camp_zone = p_camp_zone
	_inventory = p_inventory
	_region_id = p_region_id if not p_region_id.is_empty() else &"default"
	_use_provenance = p_use_provenance
	_economy_admission_reason = p_economy_admission_reason

	if _board != null and is_instance_valid(_board):
		_board.task_registered.connect(_on_board_task_registered)
		_board.task_updated.connect(_on_board_task_updated)
		_board.task_closed.connect(_on_board_task_closed)
	if _world_nav != null and is_instance_valid(_world_nav):
		_world_nav.navigation_ready.connect(_on_navigation_ready)
	if _inventory != null:
		if not _inventory.inventory_changed.is_connected(_on_inventory_changed):
			_inventory.inventory_changed.connect(_on_inventory_changed)
	if _units_root != null and is_instance_valid(_units_root):
		_units_root.child_entered_tree.connect(_on_units_child_entered)
		_units_root.child_exiting_tree.connect(_on_units_child_exiting)
		for child: Node in _units_root.get_children():
			if child is Unit:
				_bind_unit(child as Unit)

	request_dispatch()


func request_dispatch() -> void:
	if _is_tearing_down or not is_inside_tree():
		return
	_dispatch_request_count += 1
	_flush_queued = true
	if _cancelling_batch_depth > 0 or _dispatching:
		return
	_schedule_deferred_flush()


func _schedule_deferred_flush() -> void:
	if _is_tearing_down or not is_inside_tree():
		return
	if _deferred_flush_scheduled:
		return
	_deferred_flush_scheduled = true
	_deferred_flush_schedule_count += 1
	call_deferred("_on_deferred_flush_dispatch", _config_epoch)


func _on_deferred_flush_dispatch(scheduled_epoch: int) -> void:
	if scheduled_epoch != _config_epoch or _is_tearing_down or not is_inside_tree():
		return
	_deferred_flush_scheduled = false
	if not _flush_queued:
		return
	if _cancelling_batch_depth > 0 or _dispatching:
		return
	_flush_dispatch()


func cancel_tasks_for_sources(
	sources: Array[ResourceSource],
	resource_id: StringName,
	reason: String = WorkTask.REASON_PLAYER_CANCELLED
) -> Dictionary:
	## Selective community work cancellation (R-03A D2 / D2-B).
	## Scope: strictly (sources ∩ resource_id ∩ valid regional domain ∩ active tasks).
	## Closes tasks on the board first (under batch reentrancy guard), then cooperatively
	## reconciles each worker's GatherResourceOrder without breaking provenance transactions
	## or overwriting personal orders.
	var empty_result: Dictionary = {
		"ok": false,
		"reason": "",
		"resource_id": resource_id,
		"cancelled_count": 0,
		"cancelled_task_ids": [],
		"delivering_count": 0,
		"stopped_immediately_count": 0,
		"deferred_transfer_count": 0,
		"preserved_personal_orders_count": 0,
		"rejected_domain_count": 0,
	}
	if _is_tearing_down or _board == null or not is_instance_valid(_board):
		empty_result["reason"] = "missing_board"
		return empty_result
	if not CommunityWorkBoard.SUPPORTED_RESOURCE_IDS.has(resource_id):
		empty_result["reason"] = "unsupported_resource"
		return empty_result

	var rejected_domain_count: int = 0
	var seen_sids: Dictionary = {}
	for src: ResourceSource in sources:
		if src == null or not is_instance_valid(src):
			continue
		var sid: int = src.get_instance_id()
		if seen_sids.has(sid):
			continue
		seen_sids[sid] = true
		if not _board.is_source_in_region_domain(src):
			rejected_domain_count += 1

	var cancellable_tasks: Array[WorkTask] = _board.get_cancellable_tasks_for_sources(sources, resource_id)
	if cancellable_tasks.is_empty():
		empty_result["rejected_domain_count"] = rejected_domain_count
		empty_result["reason"] = "region_mismatch" if rejected_domain_count > 0 else "no_cancellable_tasks"
		return empty_result

	var snapshot: Array[Dictionary] = []
	for task: WorkTask in cancellable_tasks:
		snapshot.append({
			"task": task,
			"task_id": task.task_id,
			"group_id": task.group_id,
			"source": task.source,
			"source_id": task.source_id,
			"resource_id": task.resource_id,
			"region_id": task.region_id,
			"unit": task.assigned_unit,
			"order": task.assigned_order,
			"order_revision": task.assigned_order_revision,
		})

	var owner_board: CommunityWorkBoard = _board
	var owner_epoch: int = _config_epoch
	var cancelled_task_ids: Array[int] = []
	var closed_by_batch: Dictionary = {}
	var delivering_count: int = 0
	var stopped_immediately_count: int = 0
	var deferred_transfer_count: int = 0
	var preserved_personal_orders_count: int = 0

	var continuity_snapshot: Dictionary[Unit, int] = {}
	if reason == WorkTask.REASON_PLAYER_CANCELLED:
		for unit: Unit in _collect_active_scene_units():
			if unit.get_work_continuity_resource() == resource_id:
				continuity_snapshot[unit] = unit.get_work_continuity_order_revision()

	_cancelling_batch_depth += 1

	# Phase 1 (board-first): close tasks as CANCELLED before touching any worker order so
	# order_finished callbacks cannot resurrect tasks or mark workers as excluded.
	for entry: Dictionary in snapshot:
		var task: WorkTask = entry["task"] as WorkTask
		if task != null and task.is_active():
			if _board != owner_board or _config_epoch != owner_epoch or not is_instance_valid(owner_board):
				break
			owner_board.close_task(task, WorkTask.State.CANCELLED, reason)
			cancelled_task_ids.append(int(entry["task_id"]))
			closed_by_batch[task] = true

	if (
		not cancelled_task_ids.is_empty()
		and reason == WorkTask.REASON_PLAYER_CANCELLED
		and _board == owner_board and _config_epoch == owner_epoch and is_instance_valid(owner_board)
	):
		_reconcile_cancelled_work_continuity(resource_id, continuity_snapshot)

	# Phase 2 (cooperative order reconciliation): reconcile only orders that still match
	# the exact snapshot identity & revision, preserving personal/replacement orders.
	for entry: Dictionary in snapshot:
		if (
			(_board != owner_board or _config_epoch != owner_epoch)
			and not closed_by_batch.has(entry["task"])
		):
			continue
		var unit: Unit = entry["unit"] as Unit
		var snap_order: GatherResourceOrder = entry["order"] as GatherResourceOrder
		var snap_rev: int = int(entry["order_revision"])
		if unit == null or not is_instance_valid(unit) or not unit.is_inside_tree() or snap_order == null:
			continue
		if (
			snap_order.is_active()
			and unit.get_current_order() == snap_order
			and unit.get_order_revision() == snap_rev
		):
			var action: String = _apply_community_cancel_to_order(unit, snap_order)
			match action:
				"finish_current_delivery", "transitioned_to_final_delivery":
					delivering_count += 1
				"cancelled_immediately":
					stopped_immediately_count += 1
					if unit.get_current_order() != null and unit.get_current_order() != snap_order:
						preserved_personal_orders_count += 1
				"deferred_during_transfer":
					deferred_transfer_count += 1
				"superseded_by_newer_order":
					preserved_personal_orders_count += 1
		elif unit.get_current_order() != null and unit.get_current_order() != snap_order:
			preserved_personal_orders_count += 1

	_cancelling_batch_depth = maxi(_cancelling_batch_depth - 1, 0)
	if _cancelling_batch_depth == 0:
		request_dispatch()

	return {
		"ok": not cancelled_task_ids.is_empty(),
		"reason": "" if not cancelled_task_ids.is_empty() else "already_closed",
		"resource_id": resource_id,
		"cancelled_count": cancelled_task_ids.size(),
		"cancelled_task_ids": cancelled_task_ids,
		"delivering_count": delivering_count,
		"stopped_immediately_count": stopped_immediately_count,
		"deferred_transfer_count": deferred_transfer_count,
		"preserved_personal_orders_count": preserved_personal_orders_count,
		"rejected_domain_count": rejected_domain_count,
	}


func _reconcile_cancelled_work_continuity(resource_id: StringName, continuity_snapshot: Dictionary[Unit, int]) -> void:
	if continuity_snapshot.is_empty():
		return
	for task: WorkTask in _board.get_active_tasks():
		if task.resource_id == resource_id and task.is_source_usable():
			return
	for unit: Unit in continuity_snapshot:
		if is_instance_valid(unit) and unit.get_parent() == _units_root and not unit.is_queued_for_deletion():
			unit._end_cancelled_work_continuity(resource_id, _region_id, continuity_snapshot[unit])


func _apply_community_cancel_to_order(unit: Unit, order: GatherResourceOrder) -> String:
	if unit == null or not is_instance_valid(unit) or order == null or not order.is_active():
		return "not_running"
	var order_res: Dictionary = order.request_community_cancel(unit.get_movement())
	var action: String = String(order_res.get("action", "not_running"))
	if action == "cancel_immediately":
		if unit.get_current_order() == order and order.is_active():
			unit.cancel_current_order(GatherResourceOrder.REASON_COMMUNITY_WORK_CANCELLED)
		return "cancelled_immediately"
	return action


func _unbind_all() -> void:
	_flush_queued = false
	_deferred_flush_scheduled = false
	_internal_assignment_notify_task = null
	if _board != null and is_instance_valid(_board):
		if _board.task_registered.is_connected(_on_board_task_registered):
			_board.task_registered.disconnect(_on_board_task_registered)
		if _board.task_updated.is_connected(_on_board_task_updated):
			_board.task_updated.disconnect(_on_board_task_updated)
		if _board.task_closed.is_connected(_on_board_task_closed):
			_board.task_closed.disconnect(_on_board_task_closed)
	if _world_nav != null and is_instance_valid(_world_nav):
		if _world_nav.navigation_ready.is_connected(_on_navigation_ready):
			_world_nav.navigation_ready.disconnect(_on_navigation_ready)
	if _inventory != null:
		if _inventory.inventory_changed.is_connected(_on_inventory_changed):
			_inventory.inventory_changed.disconnect(_on_inventory_changed)
	if _units_root != null and is_instance_valid(_units_root):
		if _units_root.child_entered_tree.is_connected(_on_units_child_entered):
			_units_root.child_entered_tree.disconnect(_on_units_child_entered)
		if _units_root.child_exiting_tree.is_connected(_on_units_child_exiting):
			_units_root.child_exiting_tree.disconnect(_on_units_child_exiting)
	for uid_key: Variant in _unit_callbacks.keys():
		var uid: int = int(uid_key)
		var entry: Dictionary = _unit_callbacks[uid] as Dictionary
		var unit_ref: WeakRef = entry.get("unit_ref") as WeakRef
		var unit: Unit = (unit_ref.get_ref() as Unit) if unit_ref != null else null
		_disconnect_unit_entry(unit, entry)
	_unit_callbacks.clear()
	_pending_interruption_classifications.clear()


func _bind_unit(unit: Unit) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	var uid: int = unit.get_instance_id()
	if _unit_callbacks.has(uid):
		return
	var on_finished: Callable = Callable(self, "_on_unit_order_finished").bind(uid)
	var on_cause_committed: Callable = Callable(self, "_on_unit_order_interruption_cause_committed").bind(uid)
	var on_state: Callable = Callable(self, "_on_unit_state_changed").bind(uid)
	var on_control_mode: Callable = Callable(self, "_on_unit_control_mode_changed").bind(uid)
	var on_exit: Callable = Callable(self, "_on_unit_tree_exited").bind(uid)
	unit.order_finished.connect(on_finished)
	unit.order_interruption_cause_committed.connect(on_cause_committed)
	unit.state_changed.connect(on_state)
	unit.control_mode_changed.connect(on_control_mode)
	var on_policy: Callable = _on_unit_work_policy_changed.bind(unit)
	unit.work_policy_changed.connect(on_policy)
	unit.tree_exited.connect(on_exit)
	_unit_callbacks[uid] = {
		"unit_ref": weakref(unit),
		"on_finished": on_finished,
		"on_cause_committed": on_cause_committed,
		"on_state": on_state,
		"on_control_mode": on_control_mode,
		"on_policy": on_policy,
		"on_exit": on_exit,
	}


func _unbind_unit(uid: int, unit: Unit = null) -> void:
	if not _unit_callbacks.has(uid):
		return
	var entry: Dictionary = _unit_callbacks[uid] as Dictionary
	_unit_callbacks.erase(uid)
	var resolved: Unit = unit
	if resolved == null or not is_instance_valid(resolved):
		var unit_ref: WeakRef = entry.get("unit_ref") as WeakRef
		resolved = (unit_ref.get_ref() as Unit) if unit_ref != null else null
	_disconnect_unit_entry(resolved, entry)


func _disconnect_unit_entry(unit: Unit, entry: Dictionary) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	var on_finished: Callable = entry.get("on_finished", Callable()) as Callable
	var on_cause_committed: Callable = entry.get("on_cause_committed", Callable()) as Callable
	var on_state: Callable = entry.get("on_state", Callable()) as Callable
	var on_control_mode: Callable = entry.get("on_control_mode", Callable()) as Callable
	var on_policy: Callable = entry.get("on_policy", Callable()) as Callable
	if on_policy.is_valid() and unit.work_policy_changed.is_connected(on_policy):
		unit.work_policy_changed.disconnect(on_policy)
	var on_exit: Callable = entry.get("on_exit", Callable()) as Callable
	if on_finished.is_valid() and unit.order_finished.is_connected(on_finished):
		unit.order_finished.disconnect(on_finished)
	if on_cause_committed.is_valid() and unit.order_interruption_cause_committed.is_connected(on_cause_committed):
		unit.order_interruption_cause_committed.disconnect(on_cause_committed)
	if on_state.is_valid() and unit.state_changed.is_connected(on_state):
		unit.state_changed.disconnect(on_state)
	if on_control_mode.is_valid() and unit.control_mode_changed.is_connected(on_control_mode):
		unit.control_mode_changed.disconnect(on_control_mode)
	if on_exit.is_valid() and unit.tree_exited.is_connected(on_exit):
		unit.tree_exited.disconnect(on_exit)


func _purge_pending_classifications_for_task(task: WorkTask) -> void:
	if task == null or _pending_interruption_classifications.is_empty():
		return
	var to_erase: Array = []
	for oid_key: Variant in _pending_interruption_classifications.keys():
		var rec: Dictionary = _pending_interruption_classifications[oid_key] as Dictionary
		if rec.get("task") == task:
			to_erase.append(oid_key)
	for oid_key: Variant in to_erase:
		_pending_interruption_classifications.erase(oid_key)


func _purge_pending_classifications_for_unit(uid: int) -> void:
	if _pending_interruption_classifications.is_empty():
		return
	var to_erase: Array = []
	for oid_key: Variant in _pending_interruption_classifications.keys():
		var rec: Dictionary = _pending_interruption_classifications[oid_key] as Dictionary
		if int(rec.get("uid", -1)) == uid:
			to_erase.append(oid_key)
	for oid_key: Variant in to_erase:
		_pending_interruption_classifications.erase(oid_key)


func _on_units_child_entered(child: Node) -> void:
	if child is Unit:
		_bind_unit(child as Unit)
		request_dispatch()


func _on_units_child_exiting(child: Node) -> void:
	if child is Unit:
		var unit: Unit = child as Unit
		_handle_unit_unavailable(unit.get_instance_id())
		_unbind_unit(unit.get_instance_id(), unit)


func _on_unit_tree_exited(uid: int) -> void:
	_handle_unit_unavailable(uid)
	_unbind_unit(uid, null)


func _handle_unit_unavailable(uid: int) -> void:
	_purge_pending_classifications_for_unit(uid)
	if _board == null or not is_instance_valid(_board):
		return
	for task: WorkTask in _board.get_active_tasks():
		if task.assigned_unit != null and task.assigned_unit.get_instance_id() == uid:
			task.clear_assignment()
			if task.is_source_usable():
				task.state = WorkTask.State.PENDING_WORKERS
				_board.notify_task_updated(task)
			else:
				_board.close_task(task, WorkTask.State.FAILED, "invalid_source")
	request_dispatch()


func _on_board_task_registered(_task: WorkTask) -> void:
	request_dispatch()


func _on_board_task_updated(task: WorkTask) -> void:
	var suppress_internal_assignment_request: bool = false
	if (
		task != null
		and _internal_assignment_notify_task == task
		and _board != null
		and is_instance_valid(_board)
		and _board.is_emitting_assignment_update()
		and _dispatching
		and _cancelling_batch_depth == 0
		and task.state == WorkTask.State.IN_PROGRESS
		and task.assigned_unit != null
	):
		# Consume one-shot self-notification guard so any reentrant update on this
		# same task from another listener still triggers request_dispatch().
		_internal_assignment_notify_task = null
		suppress_internal_assignment_request = true
	if task != null:
		if task.is_blocked_reauthorization():
			_purge_pending_classifications_for_task(task)
			return
		# Purge stale pending correlations if generation epoch or CutAuthorization changed (wood/stone/food).
		if not _pending_interruption_classifications.is_empty():
			var stale_keys: Array = []
			for oid_key: Variant in _pending_interruption_classifications.keys():
				var rec: Dictionary = _pending_interruption_classifications[oid_key] as Dictionary
				if rec.get("task") == task and (
					int(rec.get("task_auth_epoch", -1)) != task.authorization_epoch
					or rec.get("authorization") != task.tree_cut_authorization
				):
					stale_keys.append(oid_key)
			for oid_key: Variant in stale_keys:
				_pending_interruption_classifications.erase(oid_key)
	if not suppress_internal_assignment_request:
		request_dispatch()


func _on_board_task_closed(task: WorkTask) -> void:
	_purge_pending_classifications_for_task(task)
	request_dispatch()


func _on_navigation_ready() -> void:
	request_dispatch()


func _on_inventory_changed() -> void:
	request_dispatch()


func _on_unit_state_changed(new_state: Unit.State, _previous_state: Unit.State, _uid: int) -> void:
	if new_state == Unit.State.IDLE:
		request_dispatch()


func _on_unit_control_mode_changed(
	new_mode: UnitControlState.ControlMode,
	_previous_mode: UnitControlState.ControlMode,
	_uid: int
) -> void:
	if new_mode == UnitControlState.ControlMode.COMMUNITY_FREE:
		_resolve_committed_pending_classifications()
		request_dispatch()


func _on_unit_work_policy_changed(unit: Unit) -> void:
	if unit.is_community_dispatch_eligible():
		request_dispatch()


func _is_pending_record_valid_for_task(rec: Dictionary, task: WorkTask) -> bool:
	if _is_tearing_down or task == null or not task.is_active() or task.is_blocked_reauthorization():
		return false
	if int(rec.get("config_epoch", -1)) != _config_epoch:
		return false
	var rec_board: CommunityWorkBoard = rec.get("board") as CommunityWorkBoard
	if rec_board == null or rec_board != _board or not is_instance_valid(_board):
		return false
	if task.authorization_epoch != int(rec.get("task_auth_epoch", -1)):
		return false
	if task.tree_cut_authorization != rec.get("authorization"):
		return false
	return true


func _has_pending_classification_for_task(task: WorkTask) -> bool:
	if _pending_interruption_classifications.is_empty() or task == null:
		return false
	for rec_var: Variant in _pending_interruption_classifications.values():
		var rec: Dictionary = rec_var as Dictionary
		if rec.get("task") == task and _is_pending_record_valid_for_task(rec, task):
			return true
	return false


func _has_pending_classification_for_task_unit(task: WorkTask, uid: int) -> bool:
	if _pending_interruption_classifications.is_empty() or task == null:
		return false
	for rec_var: Variant in _pending_interruption_classifications.values():
		var rec: Dictionary = rec_var as Dictionary
		if int(rec.get("uid", -1)) == uid and rec.get("task") == task and _is_pending_record_valid_for_task(rec, task):
			return true
	return false


func _resolve_committed_pending_classifications() -> void:
	if _pending_interruption_classifications.is_empty():
		return
	var keys: Array = _pending_interruption_classifications.keys()
	for oid_key: Variant in keys:
		if not _pending_interruption_classifications.has(oid_key):
			continue
		var rec: Dictionary = _pending_interruption_classifications[oid_key] as Dictionary
		var order_ref: WeakRef = rec.get("order_ref") as WeakRef
		var order: UnitOrder = (order_ref.get_ref() as UnitOrder) if order_ref != null else null
		if order == null or not is_instance_valid(order):
			_pending_interruption_classifications.erase(oid_key)
			continue
		var rec_task: WorkTask = rec.get("task") as WorkTask
		if not _is_pending_record_valid_for_task(rec, rec_task):
			_pending_interruption_classifications.erase(oid_key)
			continue
		var committed_cause: UnitOrder.InterruptionCause = order.get_interruption_cause()
		if committed_cause != UnitOrder.InterruptionCause.NONE:
			_on_unit_order_interruption_cause_committed(order, committed_cause, int(rec.get("uid", -1)))


func _on_unit_order_finished(finished_order: UnitOrder, uid: int) -> void:
	if _board != null and is_instance_valid(_board):
		for task: WorkTask in _board.get_active_tasks():
			if task.assigned_order == finished_order:
				_handle_assigned_order_finished(task, finished_order, uid)
				break
	# Always defer dispatch so Unit.issue_order() finishes installing any replacing manual order first.
	request_dispatch()


func _on_unit_order_interruption_cause_committed(
	order: UnitOrder,
	cause: UnitOrder.InterruptionCause,
	uid: int
) -> void:
	if order == null:
		return
	var oid: int = order.get_instance_id()
	if not _pending_interruption_classifications.has(oid):
		return
	var rec: Dictionary = _pending_interruption_classifications[oid] as Dictionary
	_pending_interruption_classifications.erase(oid)
	if _is_tearing_down:
		return
	if int(rec.get("uid", -1)) != uid:
		return
	var task: WorkTask = rec.get("task") as WorkTask
	if not _is_pending_record_valid_for_task(rec, task):
		return
	if task.assigned_order == order:
		return
	var failure_reason: String = String(rec.get("failure_reason", order.failure_reason))
	_apply_interruption_cause_classification(task, cause, failure_reason, uid)
	request_dispatch()


func _apply_interruption_cause_classification(
	task: WorkTask,
	cause: UnitOrder.InterruptionCause,
	failure_reason: String,
	uid: int
) -> void:
	if task == null or not task.is_active() or task.is_blocked_reauthorization():
		return
	match cause:
		UnitOrder.InterruptionCause.PERSONAL_MOVE:
			# B0-Q05 B: Personal MoveOrder does NOT add permanent manual exclusion; preserves CutAuthorization.
			if task.assigned_unit == null and task.state == WorkTask.State.PENDING_WORKERS:
				task.last_reason = "personal_move_interrupted"
		UnitOrder.InterruptionCause.PERSONAL_DELIVERY:
			# Q04: delivery preserves continuity and leaves existing exclusions intact.
			pass
		UnitOrder.InterruptionCause.PERSONAL_OTHER:
			# Productive personal redirect adds manual exclusion on the interrupted task.
			task.excluded_unit_ids[uid] = true
		UnitOrder.InterruptionCause.ADMIN_CANCEL:
			# Structural removal, definition permission downgrade, or cooperative community cancel
			# does NOT record permanent manual exclusion; genuine administrative cancels DO.
			if not _is_non_excluding_admin_cancel_reason(failure_reason):
				task.excluded_unit_ids[uid] = true
		UnitOrder.InterruptionCause.SYSTEM_RECOVERY:
			# Economic recovery is not a player manual task exclusion.
			pass


static func _is_non_excluding_admin_cancel_reason(failure_reason: String) -> bool:
	return failure_reason in [
		UnitOrder.REASON_UNIT_EXITED,
		"definition_permission_changed",
		"temporary_worker_removed",
		GatherResourceOrder.REASON_COMMUNITY_WORK_CANCELLED,
	]


func _handle_assigned_order_finished(task: WorkTask, finished_order: UnitOrder, uid: int) -> void:
	var oid: int = finished_order.get_instance_id()
	_pending_interruption_classifications.erase(oid)
	var auth_snapshot: GatherResourceOrder.CutAuthorization = task.tree_cut_authorization
	var auth_epoch_snapshot: int = task.authorization_epoch
	task.clear_assignment()

	if finished_order.is_succeeded():
		if not task.is_source_usable():
			_board.close_task(task, WorkTask.State.COMPLETED, "")
			task_feedback.emit(_completed_feedback(task.resource_id))
		else:
			task.state = WorkTask.State.PENDING_WORKERS
			task.last_reason = ""
			_board.notify_task_updated(task)
		return

	if finished_order.status == UnitOrder.Status.CANCELLED:
		if not task.is_source_usable():
			_board.close_task(task, WorkTask.State.FAILED, "invalid_source")
			return
		var committed_cause: UnitOrder.InterruptionCause = finished_order.get_interruption_cause()
		task.state = WorkTask.State.PENDING_WORKERS
		task.last_reason = finished_order.failure_reason
		if committed_cause != UnitOrder.InterruptionCause.NONE:
			_apply_interruption_cause_classification(task, committed_cause, finished_order.failure_reason, uid)
		elif (
			not _is_non_excluding_admin_cancel_reason(finished_order.failure_reason)
			and (finished_order.failure_reason == UnitOrder.REASON_REPLACED or finished_order.failure_reason == UnitOrder.REASON_CANCELLED)
		):
			# Ratified B2-R2 two-event contract: cause is NOT yet committed at Stage 2 order_finished.
			# Record order-identity correlation and wait for order_interruption_cause_committed.
			_pending_interruption_classifications[oid] = {
				"order_ref": weakref(finished_order),
				"uid": uid,
				"task": task,
				"board": _board,
				"config_epoch": _config_epoch,
				"authorization": auth_snapshot,
				"task_auth_epoch": auth_epoch_snapshot,
				"failure_reason": finished_order.failure_reason,
			}
		_board.notify_task_updated(task)
		return

	var reason: String = finished_order.failure_reason
	if (
		reason == GatherResourceOrder.REASON_SOURCE_UNREACHABLE
		or reason == UnitOrder.REASON_STUCK
		or reason == GatherResourceOrder.REASON_SOURCE_DEPLETED
		or reason == GatherResourceOrder.REASON_INVALID_SOURCE
	):
		_board.close_task(task, WorkTask.State.FAILED, reason)
		if reason == GatherResourceOrder.REASON_SOURCE_UNREACHABLE or reason == UnitOrder.REASON_STUCK:
			task_feedback.emit(_unreachable_feedback(task.resource_id))
		return

	if not task.is_source_usable():
		_board.close_task(task, WorkTask.State.FAILED, "invalid_source")
		return

	task.state = WorkTask.State.PENDING_WORKERS
	task.last_reason = reason
	_board.notify_task_updated(task)


func _flush_dispatch() -> void:
	if _dispatching or _is_tearing_down:
		return
	if _cancelling_batch_depth > 0:
		_flush_queued = true
		return
	_flush_queued = false
	if not is_inside_tree() or _board == null or not is_instance_valid(_board) or _command_controller == null or not is_instance_valid(_command_controller):
		return

	var flush_epoch: int = _config_epoch
	var flush_board: CommunityWorkBoard = _board
	var active_tasks: Array[WorkTask] = flush_board.get_active_tasks()
	if active_tasks.is_empty():
		return

	_dispatching = true
	_flush_execution_count += 1
	dispatch_batch_started.emit()
	_resolve_committed_pending_classifications()

	# Pass 1: validate active tasks (preserve valid running tasks, never silently unblock BLOCKED_REAUTHORIZATION, close unusable sources).
	var pending_tasks: Array[WorkTask] = []
	for task: WorkTask in active_tasks:
		if _is_tearing_down or _config_epoch != flush_epoch or _board != flush_board or not is_instance_valid(flush_board):
			break
		if not task.is_active():
			continue
		if task.is_blocked_reauthorization():
			if not task.is_source_usable():
				var blocked_unusable: String = "source_depleted" if (task.is_source_valid() and task.source.is_depleted()) else "invalid_source"
				flush_board.close_task(task, WorkTask.State.FAILED, blocked_unusable)
			continue
		if task.assigned_unit != null:
			var u: Unit = task.assigned_unit
			var assigned_ord: GatherResourceOrder = task.assigned_order
			var order_still_valid: bool = (
				is_instance_valid(u)
				and u.is_inside_tree()
				and assigned_ord != null
				and assigned_ord.is_active()
				and u.get_current_order() == assigned_ord
				and u.get_order_revision() == task.assigned_order_revision
			)
			if order_still_valid:
				continue
			# B3-A01: If the owning Unit is actively inside Stage 2 cancelling this exact order
			# (e.g. worker_slot_released fired before super.cancel() / order_finished()), keep the
			# assignment intact until cancel() completes so order_finished correlation is never lost
			# and a Stage 2A refusal cannot leave two workers assigned simultaneously.
			if (
				is_instance_valid(u)
				and u.is_inside_tree()
				and assigned_ord != null
				and not assigned_ord.is_finished()
				and u.is_cancelling_order(assigned_ord)
			):
				continue
			# If assigned_ord already finished before order_finished reached Dispatcher, reconcile it
			# through _handle_assigned_order_finished() instead of wiping the pending correlation.
			if assigned_ord != null and assigned_ord.is_finished() and is_instance_valid(u):
				_handle_assigned_order_finished(task, assigned_ord, u.get_instance_id())
				if _is_tearing_down or _config_epoch != flush_epoch or _board != flush_board or not is_instance_valid(flush_board):
					break
				if not task.is_active() or task.is_blocked_reauthorization() or task.assigned_unit != null:
					continue
			else:
				task.clear_assignment()
				task.state = WorkTask.State.PENDING_WORKERS
		if not task.is_source_usable():
			var unusable_reason: String = "source_depleted" if (task.is_source_valid() and task.source.is_depleted()) else "invalid_source"
			flush_board.close_task(task, WorkTask.State.FAILED, unusable_reason)
			continue
		pending_tasks.append(task)

	# Pass 2: deterministic fair group-FIFO + spatial nearest dispatch across pending tasks.
	# Ephemeral local evaluation cache (OPT-2): lives strictly inside this flush call,
	# never persists across frames, and is conservatively invalidated at every mutation/signal boundary.
	if not _is_tearing_down and _config_epoch == flush_epoch and _board == flush_board and is_instance_valid(flush_board):
		var eval_cache: Dictionary = _create_eval_cache()
		var ordered_groups: Array[Array] = _partition_pending_tasks_by_group_fifo(pending_tasks)
		for group_tasks: Array in ordered_groups:
			if _is_tearing_down or _config_epoch != flush_epoch or _board != flush_board or not is_instance_valid(flush_board):
				break
			_dispatch_group_tasks(group_tasks, flush_epoch, flush_board, eval_cache)

	dispatch_batch_finished.emit()
	_dispatching = false

	if (
		_flush_queued
		and not _is_tearing_down
		and _cancelling_batch_depth == 0
		and is_inside_tree()
	):
		_schedule_deferred_flush()


func _partition_pending_tasks_by_group_fifo(pending_tasks: Array[WorkTask]) -> Array[Array]:
	var buckets: Dictionary = {}
	var group_order: Array[int] = []
	for task: WorkTask in pending_tasks:
		var gid: int = task.group_id if task.group_id > 0 else -task.task_id
		if not buckets.has(gid):
			var arr: Array[WorkTask] = []
			buckets[gid] = arr
			group_order.append(gid)
		(buckets[gid] as Array[WorkTask]).append(task)

	var result: Array[Array] = []
	for gid: int in group_order:
		result.append(buckets[gid] as Array)
	return result


func _create_eval_cache() -> Dictionary:
	return {
		"unit_structural": {},
		"unit_temporary": {},
		"task_structural": {},
		"economy_busy": {},
		"region_tx_active": {},
		"has_units": false,
		"units": [] as Array[Unit],
	}


func _invalidate_eval_cache(eval_cache: Dictionary) -> void:
	if eval_cache.is_empty():
		return
	_eval_cache_invalidation_count += 1
	(eval_cache["unit_structural"] as Dictionary).clear()
	(eval_cache["unit_temporary"] as Dictionary).clear()
	(eval_cache["task_structural"] as Dictionary).clear()
	(eval_cache["economy_busy"] as Dictionary).clear()
	(eval_cache["region_tx_active"] as Dictionary).clear()
	eval_cache["has_units"] = false
	(eval_cache["units"] as Array[Unit]).clear()


func _dispatch_group_tasks(
	group_tasks: Array,
	flush_epoch: int,
	flush_board: CommunityWorkBoard,
	eval_cache: Dictionary = {}
) -> void:
	# Repeatedly pair the closest available (unit, pending task) inside the group so
	# multiple workers naturally spread across distinct sources with zero starvation.
	# Ranks eligible (task, unit) pairs by Euclidean distance before querying navigation
	# so each assigned worker validates only the nearest reachable slot instead of O(W*N).
	var remaining: Array[WorkTask] = []
	for item: Variant in group_tasks:
		if item is WorkTask:
			var t: WorkTask = item as WorkTask
			if t.is_active() and t.state == WorkTask.State.PENDING_WORKERS:
				remaining.append(t)

	while not remaining.is_empty():
		if _is_tearing_down or _config_epoch != flush_epoch or _board != flush_board or not is_instance_valid(flush_board):
			return
		if _world_nav == null or not is_instance_valid(_world_nav) or not _world_nav.is_navigation_ready():
			break

		var candidate_pairs: Array[Dictionary] = []
		var raw_units: Array[Unit] = _get_active_scene_units_cached(eval_cache)
		var unit_base_eligible: Dictionary = {}
		var unit_labels: Dictionary = {}
		var usable_tasks: Array[WorkTask] = []

		for task: WorkTask in remaining:
			if not task.is_active() or task.state != WorkTask.State.PENDING_WORKERS:
				continue
			if not task.is_source_usable() or _is_economy_busy_cached(task.source, eval_cache):
				continue
			usable_tasks.append(task)

		if usable_tasks.is_empty() or raw_units.is_empty():
			break

		var sample_world: World3D = usable_tasks[0].source.get_world_3d()
		for unit: Unit in raw_units:
			var uid: int = unit.get_instance_id()
			unit_labels[uid] = String(unit.get_character_id())
			var unit_reason: String = _check_unit_base_eligibility_cached(unit, sample_world, eval_cache)
			unit_base_eligible[uid] = unit_reason.is_empty()

		for t_idx: int in range(usable_tasks.size()):
			var task: WorkTask = usable_tasks[t_idx]
			var task_world: World3D = task.source.get_world_3d()
			var same_world_as_sample: bool = task_world == sample_world
			for unit: Unit in raw_units:
				var uid: int = unit.get_instance_id()
				if same_world_as_sample:
					if not bool(unit_base_eligible.get(uid, false)):
						continue
					if not _check_task_specific_eligibility_cached(unit, task, eval_cache).is_empty():
						continue
				elif not _check_pre_nav_eligibility_cached(unit, task, eval_cache).is_empty():
					continue
				candidate_pairs.append({
					"dist_sq": unit.global_position.distance_squared_to(task.source.global_position),
					"task_idx": t_idx,
					"unit_name": String(unit_labels.get(uid, "")),
					"unit_id": uid,
					"task": task,
					"unit": unit,
				})

		if candidate_pairs.is_empty():
			break

		candidate_pairs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var da: float = float(a["dist_sq"])
			var db: float = float(b["dist_sq"])
			if da != db:
				return da < db
			var ta: int = int(a["task_idx"])
			var tb: int = int(b["task_idx"])
			if ta != tb:
				return ta < tb
			var na: String = String(a["unit_name"])
			var nb: String = String(b["unit_name"])
			if na != nb:
				return na < nb
			return int(a["unit_id"]) < int(b["unit_id"])
		)

		var best_task: WorkTask = null
		var best_unit: Unit = null
		var occupied_cache: Dictionary = {}
		for pair: Dictionary in candidate_pairs:
			var task: WorkTask = pair["task"] as WorkTask
			var unit: Unit = pair["unit"] as Unit
			if not unit.get_community_task_policy_rejection(task).is_empty():
				continue
			var uid: int = int(pair["unit_id"])
			var occupied: Array[Vector3]
			if occupied_cache.has(uid):
				occupied = occupied_cache[uid] as Array[Vector3]
			else:
				occupied = GatherSlotPlanner.collect_other_unit_positions(unit, true)
				occupied_cache[uid] = occupied
			var slot: Dictionary = GatherSlotPlanner.compute_source_approach_slot(
				unit.global_position,
				task.source,
				_world_nav,
				occupied
			)
			if bool(slot.get("valid", false)):
				best_task = task
				best_unit = unit
				break

		if best_task == null or best_unit == null:
			break

		var dispatched: bool = _try_dispatch_unit_to_task(best_task, best_unit)
		# Conservative mandatory invalidation after any dispatch attempt (order start, signals, callbacks).
		_invalidate_eval_cache(eval_cache)
		remaining.erase(best_task)
		if _is_tearing_down or _config_epoch != flush_epoch or _board != flush_board or not is_instance_valid(flush_board):
			return
		if not dispatched and best_task.is_active() and best_task.state == WorkTask.State.PENDING_WORKERS:
			# Fall through to final status evaluation below so this task records its wait/fail state cleanly.
			_evaluate_unassigned_task(best_task, eval_cache)

	# Any tasks in this group that did not receive a worker get their exact waiting / blocked / failed status.
	for task: WorkTask in remaining:
		if _is_tearing_down or _config_epoch != flush_epoch or _board != flush_board or not is_instance_valid(flush_board):
			return
		if task.is_active() and task.state == WorkTask.State.PENDING_WORKERS and task.assigned_unit == null:
			_evaluate_unassigned_task(task, eval_cache)


func _collect_active_scene_units() -> Array[Unit]:
	var units: Array[Unit] = []
	if _units_root == null or not is_instance_valid(_units_root):
		return units
	for child: Node in _units_root.get_children():
		if child is Unit:
			var unit: Unit = child as Unit
			if is_instance_valid(unit) and unit.is_inside_tree() and not unit.is_queued_for_deletion():
				units.append(unit)
	return units


func _get_active_scene_units_cached(eval_cache: Dictionary) -> Array[Unit]:
	if eval_cache.is_empty():
		return _collect_active_scene_units()
	if bool(eval_cache.get("has_units", false)):
		return eval_cache["units"] as Array[Unit]
	var units: Array[Unit] = _collect_active_scene_units()
	eval_cache["units"] = units
	eval_cache["has_units"] = true
	return units


func _check_unit_structural_eligibility(unit: Unit, expected_world: World3D) -> String:
	_structural_eligibility_eval_count += 1
	if unit == null or not is_instance_valid(unit) or not unit.is_inside_tree() or unit.is_queued_for_deletion():
		return "invalid_unit"
	if not UnitControlPermissions.can_be_community_worker_base(unit):
		return "community_work_denied"
	var carry_load: UnitCarryLoad = unit.get_carry_load()
	if carry_load == null:
		return "invalid_carry_load"
	if _use_provenance:
		if not carry_load.is_provenance_enabled() or not carry_load.validate_provenance():
			return "unreconciled_cargo"
		if unit.get_meta(&"region_id", &"") != _region_id:
			return "unit_not_admitted"
		if expected_world == null or unit.get_world_3d() != expected_world:
			return "world_mismatch"
		var id_check: Dictionary = ReservedWithdrawalCoordinator.validate_unit_identity_in_domain_readonly(
			expected_world, _region_id, unit, carry_load, get_tree()
		)
		if not bool(id_check.get("ok", false)):
			return String(id_check.get("reason", "ambiguous_unit_identity"))
	return ""


func _check_unit_temporary_eligibility(unit: Unit) -> String:
	var mode: UnitControlState.ControlMode = unit.get_control_mode()
	if (
		unit.has_pending_control_transition()
		or mode == UnitControlState.ControlMode.PERSONAL_ACTIVE
		or mode == UnitControlState.ControlMode.PERSONAL_POST_MOVE_WAIT
	):
		return "personal_control_active"
	if mode != UnitControlState.ControlMode.COMMUNITY_FREE:
		return "busy"
	if unit.get_current_order() != null and unit.get_current_order().is_active():
		return "busy"
	if unit.get_state() != Unit.State.IDLE:
		return "not_idle"
	if unit._is_reserved_withdrawal_locked():
		return "transaction_locked"
	var carry_load: UnitCarryLoad = unit.get_carry_load()
	if carry_load == null:
		return "invalid_carry_load"
	if carry_load.is_transaction_busy():
		return "transaction_locked"
	if _use_provenance and _has_non_free_provenance_lots(carry_load):
		return "reserved_or_recovery_cargo"
	return ""


func _check_unit_base_eligibility(unit: Unit, expected_world: World3D) -> String:
	var structural: String = _check_unit_structural_eligibility(unit, expected_world)
	if not structural.is_empty():
		return structural
	return _check_unit_temporary_eligibility(unit)


func _check_unit_structural_eligibility_cached(
	unit: Unit,
	expected_world: World3D,
	eval_cache: Dictionary
) -> String:
	if (
		eval_cache.is_empty()
		or unit == null
		or not is_instance_valid(unit)
		or expected_world == null
		or not is_instance_valid(expected_world)
	):
		return _check_unit_structural_eligibility(unit, expected_world)
	var world_id: int = expected_world.get_instance_id()
	var uid: int = unit.get_instance_id()
	var by_world: Dictionary = eval_cache["unit_structural"] as Dictionary
	var world_bucket: Dictionary
	if by_world.has(world_id):
		world_bucket = by_world[world_id] as Dictionary
		if world_bucket.has(uid):
			_structural_eligibility_cache_hit_count += 1
			return String(world_bucket[uid])
	else:
		world_bucket = {}
		by_world[world_id] = world_bucket
	var reason: String = _check_unit_structural_eligibility(unit, expected_world)
	world_bucket[uid] = reason
	return reason


func _check_unit_temporary_eligibility_cached(unit: Unit, eval_cache: Dictionary) -> String:
	if eval_cache.is_empty() or unit == null or not is_instance_valid(unit):
		return _check_unit_temporary_eligibility(unit)
	var uid: int = unit.get_instance_id()
	var temp_cache: Dictionary = eval_cache["unit_temporary"] as Dictionary
	if temp_cache.has(uid):
		return String(temp_cache[uid])
	var reason: String = _check_unit_temporary_eligibility(unit)
	temp_cache[uid] = reason
	return reason


func _check_unit_base_eligibility_cached(
	unit: Unit,
	expected_world: World3D,
	eval_cache: Dictionary
) -> String:
	# Preserves strict §6 precedence: structural FIRST, temporary SECOND.
	var structural: String = _check_unit_structural_eligibility_cached(unit, expected_world, eval_cache)
	if not structural.is_empty():
		return structural
	return _check_unit_temporary_eligibility_cached(unit, eval_cache)


func _try_dispatch_unit_to_task(task: WorkTask, chosen_unit: Unit) -> bool:
	if _is_tearing_down or task == null or not task.is_active() or task.state != WorkTask.State.PENDING_WORKERS:
		return false
	var owner_board: CommunityWorkBoard = _board
	var owner_cmd: CommandController = _command_controller
	var owner_epoch: int = _config_epoch
	if owner_board == null or not is_instance_valid(owner_board) or owner_cmd == null or not is_instance_valid(owner_cmd):
		return false
	# Live uncached authority boundary revalidation (OPT-2 §9: NEVER uses eval_cache).
	_authority_revalidation_count += 1
	if not _check_pre_nav_eligibility(chosen_unit, task).is_empty():
		return false

	var authorization := task.tree_cut_authorization
	if task.kind == WorkTask.Kind.GATHER_WOOD and authorization == null:
		return false
	var lease: CommunityWorkBoard.DispatchLease = owner_board.begin_task_dispatch(task, chosen_unit)
	if lease == null:
		return false

	var dispatch_res: Dictionary = owner_cmd.dispatch_community_gather(
		task.source,
		chosen_unit,
		authorization,
		lease
	)
	var order: GatherResourceOrder = dispatch_res.get("order") as GatherResourceOrder
	var installed_revision: int = int(dispatch_res.get("installed_revision", -1))
	var completed_sync: bool = bool(dispatch_res.get("completed_synchronously", false))
	var owner_board_alive: bool = owner_board != null and is_instance_valid(owner_board)
	var context_still_valid: bool = (
		not _is_tearing_down
		and _config_epoch == owner_epoch
		and _board == owner_board
		and _command_controller == owner_cmd
		and owner_board_alive
		and owner_board.is_inside_tree()
	)

	if not bool(dispatch_res.get("ok", false)):
		if owner_board_alive:
			owner_board.abort_task_dispatch(lease)
		if not context_still_valid:
			return false
		var still_pending_fail: bool = task.is_active() and task.state == WorkTask.State.PENDING_WORKERS and task.tree_cut_authorization == authorization
		if not still_pending_fail:
			return false
		var reject_reason: String = String(dispatch_res.get("reason", "dispatch_rejected"))
		if reject_reason in [
			GatherResourceOrder.REASON_SOURCE_UNREACHABLE,
			GatherResourceOrder.REASON_SOURCE_DEPLETED,
			"resource_source_depleted",
			"invalid_resource_source",
		]:
			owner_board.close_task(task, WorkTask.State.FAILED, reject_reason)
		else:
			_mark_task_waiting(task, reject_reason, "")
		return false

	if not context_still_valid or not owner_board.is_dispatch_lease_valid_for_commit(lease):
		if owner_board_alive:
			owner_board.abort_task_dispatch(lease)
		# The command can emit signals that tear down/reconfigure the dispatcher, close or reauthorize
		# the task, or install a personal successor. Only reconcile if the unit still owns this exact
		# community order instance and revision.
		if (
			order != null
			and order.is_active()
			and is_instance_valid(chosen_unit)
			and chosen_unit.is_inside_tree()
			and chosen_unit.get_current_order() == order
			and chosen_unit.get_order_revision() == installed_revision
		):
			_apply_community_cancel_to_order(chosen_unit, order)
		return false

	if completed_sync and order != null and order.is_succeeded():
		if not owner_board.commit_task_dispatch(lease):
			owner_board.abort_task_dispatch(lease)
			return false
		if not task.is_source_usable():
			owner_board.close_task(task, WorkTask.State.COMPLETED, "")
			if not _is_tearing_down and _config_epoch == owner_epoch and _board == owner_board:
				task_feedback.emit(_completed_feedback(task.resource_id))
		return true

	if (
		order == null
		or not order.is_active()
		or not is_instance_valid(chosen_unit)
		or chosen_unit.get_current_order() != order
		or chosen_unit.get_order_revision() != installed_revision
	):
		owner_board.abort_task_dispatch(lease)
		if task.is_active() and task.state == WorkTask.State.PENDING_WORKERS:
			var inactive_reason: String = order.failure_reason if (order != null and not order.failure_reason.is_empty()) else "order_not_active"
			_mark_task_waiting(task, inactive_reason, "")
		return false

	if not owner_board.commit_task_dispatch(lease):
		owner_board.abort_task_dispatch(lease)
		if chosen_unit.get_current_order() == order and chosen_unit.get_order_revision() == installed_revision:
			_apply_community_cancel_to_order(chosen_unit, order)
		return false

	task.assigned_unit = chosen_unit
	task.assigned_order = order
	task.assigned_order_revision = installed_revision
	task.state = WorkTask.State.IN_PROGRESS
	task.last_reason = ""
	_internal_assignment_notify_task = task
	owner_board.notify_task_updated(task, true)
	_internal_assignment_notify_task = null
	if not _reconcile_committed_assignment_after_signal(
		owner_board, owner_cmd, owner_epoch, task, chosen_unit, order, installed_revision, authorization
	):
		return false
	task_assigned.emit(task, chosen_unit, order)
	if not _reconcile_committed_assignment_after_signal(
		owner_board, owner_cmd, owner_epoch, task, chosen_unit, order, installed_revision, authorization
	):
		return false

	var unit_label: String = chosen_unit.get_definition().display_name if chosen_unit.get_definition() != null else String(chosen_unit.get_character_id())
	task_feedback.emit(_dispatch_feedback(task.resource_id, unit_label))
	return true


func _reconcile_committed_assignment_after_signal(
	owner_board: CommunityWorkBoard,
	owner_cmd: CommandController,
	owner_epoch: int,
	task: WorkTask,
	chosen_unit: Unit,
	order: GatherResourceOrder,
	installed_revision: int,
	authorization: GatherResourceOrder.CutAuthorization
) -> bool:
	var context_ok: bool = (
		not _is_tearing_down
		and _config_epoch == owner_epoch
		and _board == owner_board
		and _command_controller == owner_cmd
		and owner_board != null
		and is_instance_valid(owner_board)
		and owner_board.is_inside_tree()
	)
	var unit_alive: bool = (
		chosen_unit != null
		and is_instance_valid(chosen_unit)
		and chosen_unit.is_inside_tree()
		and not chosen_unit.is_queued_for_deletion()
	)
	var unit_owns_exact_order: bool = (
		unit_alive
		and order != null
		and order.is_active()
		and chosen_unit.get_current_order() == order
		and chosen_unit.get_order_revision() == installed_revision
	)
	var assignment_still_valid: bool = (
		context_ok
		and task != null
		and task.is_active()
		and task.state == WorkTask.State.IN_PROGRESS
		and task.assigned_unit == chosen_unit
		and task.assigned_order == order
		and task.assigned_order_revision == installed_revision
		and task.tree_cut_authorization == authorization
		and unit_owns_exact_order
	)
	if assignment_still_valid:
		return true

	# Clean up strictly this committed assignment if operational context or unit/task became invalid.
	if task != null and task.assigned_order == order and task.assigned_order_revision == installed_revision:
		task.clear_assignment()
		if task.is_active() and task.state == WorkTask.State.IN_PROGRESS:
			task.state = WorkTask.State.PENDING_WORKERS
			if context_ok and not task.is_source_usable():
				owner_board.close_task(task, WorkTask.State.FAILED, "invalid_source")
	if unit_owns_exact_order:
		_apply_community_cancel_to_order(chosen_unit, order)
	return false


func _evaluate_unassigned_task(task: WorkTask, eval_cache: Dictionary = {}) -> void:
	if not task.is_active() or task.is_blocked_reauthorization() or task.assigned_unit != null:
		return
	if not task.is_source_usable():
		var unusable_reason: String = "source_depleted" if (task.is_source_valid() and task.source.is_depleted()) else "invalid_source"
		_board.close_task(task, WorkTask.State.FAILED, unusable_reason)
		_invalidate_eval_cache(eval_cache)
		return
	if _world_nav == null or not is_instance_valid(_world_nav) or not _world_nav.is_navigation_ready():
		_mark_task_waiting(task, "navigation_not_ready", "", eval_cache)
		return
	if _use_provenance and not _economy_admission_reason.is_empty():
		_mark_task_waiting(task, _economy_admission_reason, "", eval_cache)
		return
	if _is_economy_busy_cached(task.source, eval_cache):
		_mark_task_waiting(task, "economy_busy", "", eval_cache)
		return

	var candidates: Array[Unit] = _collect_sorted_candidates(task.source.global_position, eval_cache)
	if candidates.is_empty():
		_mark_task_waiting(task, "no_workers", "Aguardando trabalhador disponível.", eval_cache)
		return

	var has_temporary_wait: bool = _has_pending_classification_for_task(task)
	var any_unreachable: bool = false
	var excluded_count: int = 0
	var first_reason: String = ""

	for unit: Unit in candidates:
		var pre_reason: String = _check_pre_nav_eligibility_cached(unit, task, eval_cache)
		if not pre_reason.is_empty():
			if pre_reason == "manually_overridden":
				excluded_count += 1
			elif pre_reason in ["busy", "not_idle", "personal_control_active", "pending_interruption_classification", "transaction_locked", "no_worker_slot", "reserved_or_recovery_cargo", Unit.REASON_INDIVIDUAL_WORK_HELD]:
				has_temporary_wait = true
			if first_reason.is_empty():
				first_reason = pre_reason
			continue

		var occupied: Array[Vector3] = GatherSlotPlanner.collect_other_unit_positions(unit, true)
		var slot: Dictionary = GatherSlotPlanner.compute_source_approach_slot(
			unit.global_position,
			task.source,
			_world_nav,
			occupied
		)
		if not bool(slot.get("valid", false)):
			any_unreachable = true
			if first_reason.is_empty():
				first_reason = "source_unreachable"

	if any_unreachable and not has_temporary_wait:
		_board.close_task(task, WorkTask.State.FAILED, "source_unreachable")
		task_feedback.emit(_unreachable_feedback(task.resource_id))
		_invalidate_eval_cache(eval_cache)
		return
	if excluded_count > 0 and not has_temporary_wait:
		_mark_task_blocked_reauthorization(task, eval_cache)
		return

	var wait_reason: String = first_reason if not first_reason.is_empty() else "no_eligible_worker"
	var wait_msg: String = "Aguardando trabalhador disponível." if wait_reason in ["busy", "not_idle", "personal_control_active", "no_worker_slot"] else ""
	_mark_task_waiting(task, wait_reason, wait_msg, eval_cache)


func _mark_task_waiting(
	task: WorkTask,
	reason: String,
	feedback_text: String,
	eval_cache: Dictionary = {}
) -> void:
	var changed: bool = task.state != WorkTask.State.PENDING_WORKERS or task.last_reason != reason
	task.state = WorkTask.State.PENDING_WORKERS
	task.last_reason = reason
	if changed:
		# Check connected listeners BEFORE emitting so reentrant connect/disconnect can never bypass invalidation.
		var had_listeners: bool = (
			not task_waiting.get_connections().is_empty()
			or (not feedback_text.is_empty() and not task_feedback.get_connections().is_empty())
		)
		task_waiting.emit(task, reason)
		if not feedback_text.is_empty():
			task_feedback.emit(feedback_text)
		if had_listeners:
			_invalidate_eval_cache(eval_cache)


func _mark_task_blocked_reauthorization(task: WorkTask, eval_cache: Dictionary = {}) -> void:
	_board.block_for_reauthorization(task)
	if task.is_blocked_reauthorization():
		task_blocked.emit(task, task.last_reason)
		task_feedback.emit("Tarefa aguardando nova autorização.")
	_invalidate_eval_cache(eval_cache)


func _collect_sorted_candidates(target_pos: Vector3, eval_cache: Dictionary = {}) -> Array[Unit]:
	var units: Array[Unit] = _get_active_scene_units_cached(eval_cache).duplicate()
	units.sort_custom(func(a: Unit, b: Unit) -> bool:
		var da: float = a.global_position.distance_squared_to(target_pos)
		var db: float = b.global_position.distance_squared_to(target_pos)
		if not is_equal_approx(da, db):
			return da < db
		var ida: String = String(a.get_character_id())
		var idb: String = String(b.get_character_id())
		if ida != idb:
			return ida < idb
		return a.get_instance_id() < b.get_instance_id()
	)
	return units


func _check_task_structural_eligibility(unit: Unit, task: WorkTask) -> String:
	if not UnitControlPermissions.can_participate_in_community_work(unit, task.kind):
		return UnitControlPermissions.REASON_AGE_RESTRICTED_TASK
	var carry_load: UnitCarryLoad = unit.get_carry_load()
	var def: ResourceDefinition = task.source.get_definition()
	if carry_load == null or def == null or not def.is_valid():
		return "invalid_carry_load"
	if carry_load.get_effective_capacity() < def.unit_weight:
		return "insufficient_carry_capacity"
	return ""


func _check_task_structural_eligibility_cached(
	unit: Unit,
	task: WorkTask,
	eval_cache: Dictionary
) -> String:
	if (
		eval_cache.is_empty()
		or unit == null
		or not is_instance_valid(unit)
		or task == null
		or task.source == null
		or not is_instance_valid(task.source)
	):
		return _check_task_structural_eligibility(unit, task)
	var def: ResourceDefinition = task.source.get_definition()
	if def == null or not def.is_valid():
		return _check_task_structural_eligibility(unit, task)
	var uid: int = unit.get_instance_id()
	var task_kind: int = int(task.kind)
	var unit_weight: int = def.unit_weight
	var by_uid: Dictionary = eval_cache["task_structural"] as Dictionary
	var by_kind: Dictionary
	if by_uid.has(uid):
		by_kind = by_uid[uid] as Dictionary
	else:
		by_kind = {}
		by_uid[uid] = by_kind
	var by_weight: Dictionary
	if by_kind.has(task_kind):
		by_weight = by_kind[task_kind] as Dictionary
		if by_weight.has(unit_weight):
			return String(by_weight[unit_weight])
	else:
		by_weight = {}
		by_kind[task_kind] = by_weight
	var reason: String = _check_task_structural_eligibility(unit, task)
	by_weight[unit_weight] = reason
	return reason


func _check_task_specific_eligibility(unit: Unit, task: WorkTask) -> String:
	var structural: String = _check_task_structural_eligibility(unit, task)
	if not structural.is_empty():
		return structural
	var uid: int = unit.get_instance_id()
	if task.excluded_unit_ids.has(uid):
		return "manually_overridden"
	if _has_pending_classification_for_task_unit(task, uid):
		return "pending_interruption_classification"
	var policy_reason: String = unit.get_community_task_policy_rejection(task)
	if not policy_reason.is_empty():
		return policy_reason
	if not task.source.has_worker_slot(unit):
		return "no_worker_slot"
	return ""


func _check_task_specific_eligibility_cached(
	unit: Unit,
	task: WorkTask,
	eval_cache: Dictionary
) -> String:
	var structural: String = _check_task_structural_eligibility_cached(unit, task, eval_cache)
	if not structural.is_empty():
		return structural
	var uid: int = unit.get_instance_id()
	if task.excluded_unit_ids.has(uid):
		return "manually_overridden"
	if _has_pending_classification_for_task_unit(task, uid):
		return "pending_interruption_classification"
	var policy_reason: String = unit.get_community_task_policy_rejection(task)
	if not policy_reason.is_empty():
		return policy_reason
	if not task.source.has_worker_slot(unit):
		return "no_worker_slot"
	return ""


func _check_pre_nav_eligibility(unit: Unit, task: WorkTask) -> String:
	# Strict 4-category precedence (R-03B B3 / D4-R2 A02-02):
	# 1. Structural unit + task incompatibility (never counts as temporary wait)
	# 2. Explicit manual exclusion (evaluated before busy/personal temporary wait)
	# 3. Temporary unavailability (personal control / wait / pending cause / busy / lock / recovery cargo / no slot)
	# 4. Eligible for navigation check
	var expected_world: World3D = task.source.get_world_3d() if task.source != null else null
	var unit_structural: String = _check_unit_structural_eligibility(unit, expected_world)
	if not unit_structural.is_empty():
		return unit_structural
	var task_structural: String = _check_task_structural_eligibility(unit, task)
	if not task_structural.is_empty():
		return task_structural
	var uid: int = unit.get_instance_id()
	if task.excluded_unit_ids.has(uid):
		return "manually_overridden"
	if _has_pending_classification_for_task_unit(task, uid):
		return "pending_interruption_classification"
	var unit_temporary: String = _check_unit_temporary_eligibility(unit)
	if not unit_temporary.is_empty():
		return unit_temporary
	var policy_reason: String = unit.get_community_task_policy_rejection(task)
	if not policy_reason.is_empty():
		return policy_reason
	if not task.source.has_worker_slot(unit):
		return "no_worker_slot"
	return ""


func _check_pre_nav_eligibility_cached(
	unit: Unit,
	task: WorkTask,
	eval_cache: Dictionary
) -> String:
	# Identical 4-category precedence using mutation-free ephemeral segment cache.
	var expected_world: World3D = task.source.get_world_3d() if task.source != null else null
	var unit_structural: String = _check_unit_structural_eligibility_cached(unit, expected_world, eval_cache)
	if not unit_structural.is_empty():
		return unit_structural
	var task_structural: String = _check_task_structural_eligibility_cached(unit, task, eval_cache)
	if not task_structural.is_empty():
		return task_structural
	var uid: int = unit.get_instance_id()
	if task.excluded_unit_ids.has(uid):
		return "manually_overridden"
	if _has_pending_classification_for_task_unit(task, uid):
		return "pending_interruption_classification"
	var unit_temporary: String = _check_unit_temporary_eligibility_cached(unit, eval_cache)
	if not unit_temporary.is_empty():
		return unit_temporary
	var policy_reason: String = unit.get_community_task_policy_rejection(task)
	if not policy_reason.is_empty():
		return policy_reason
	if not task.source.has_worker_slot(unit):
		return "no_worker_slot"
	return ""


func _is_economy_busy(source: ResourceSource) -> bool:
	if _use_provenance and not _economy_admission_reason.is_empty():
		return true
	if _inventory == null or _camp_zone == null or not is_instance_valid(_camp_zone) or not _camp_zone.is_valid():
		return true
	if _inventory.is_transaction_busy():
		return true
	if _board != null and is_instance_valid(_board) and not _board.is_source_in_region_domain(source):
		return true
	if _use_provenance:
		var world: World3D = source.get_world_3d()
		if world == null or _camp_zone.get_world_3d() != world:
			return true
		if ReservedWithdrawalCoordinator.is_region_transaction_active_readonly(world, _region_id):
			return true
	return false


func _is_economy_busy_cached(source: ResourceSource, eval_cache: Dictionary) -> bool:
	if eval_cache.is_empty() or source == null or not is_instance_valid(source):
		return _is_economy_busy(source)
	var sid: int = source.get_instance_id()
	var econ_cache: Dictionary = eval_cache["economy_busy"] as Dictionary
	if econ_cache.has(sid):
		return bool(econ_cache[sid])
	var busy: bool = false
	if _use_provenance and not _economy_admission_reason.is_empty():
		busy = true
	elif _inventory == null or _camp_zone == null or not is_instance_valid(_camp_zone) or not _camp_zone.is_valid():
		busy = true
	elif _inventory.is_transaction_busy():
		busy = true
	elif _board != null and is_instance_valid(_board) and not _board.is_source_in_region_domain(source):
		busy = true
	elif _use_provenance:
		var world: World3D = source.get_world_3d()
		if world == null or _camp_zone.get_world_3d() != world:
			busy = true
		else:
			var wid: int = world.get_instance_id()
			var tx_cache: Dictionary = eval_cache["region_tx_active"] as Dictionary
			var tx_active: bool
			if tx_cache.has(wid):
				tx_active = bool(tx_cache[wid])
			else:
				tx_active = ReservedWithdrawalCoordinator.is_region_transaction_active_readonly(world, _region_id)
				tx_cache[wid] = tx_active
			if tx_active:
				busy = true
	econ_cache[sid] = busy
	return busy


static func _has_non_free_provenance_lots(carry_load: UnitCarryLoad) -> bool:
	var snap: Dictionary = carry_load.provenance_snapshot()
	var ledger_dict: Dictionary = snap.get("ledger", {}) as Dictionary
	var lots: Dictionary = ledger_dict.get("lots", {}) as Dictionary
	for lot_var: Variant in lots.values():
		if not (lot_var is Dictionary):
			continue
		var lot: Dictionary = lot_var as Dictionary
		if int(lot.get("quantity", 0)) <= 0:
			continue
		if StringName(lot.get("origin", &"")) != CarryProvenanceLedger.FREE_GATHERED:
			return true
	return false


static func _dispatch_feedback(resource_id: StringName, unit_label: String) -> String:
	match resource_id:
		&"stone":
			return "%s indo extrair pedra." % unit_label
		&"food":
			return "%s indo colher frutos." % unit_label
		_:
			return "%s indo cortar madeira." % unit_label


static func _completed_feedback(resource_id: StringName) -> String:
	match resource_id:
		&"stone":
			return "Extração de pedra concluída."
		&"food":
			return "Colheita de frutos concluída."
		_:
			return "Corte de madeira concluído."


static func _unreachable_feedback(resource_id: StringName) -> String:
	match resource_id:
		&"stone":
			return "Rocha inacessível."
		&"food":
			return "Arbusto inacessível."
		_:
			return "Árvore inacessível."
