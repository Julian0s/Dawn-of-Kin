class_name CancellationRecoveryDispatcher
extends Node
## Event-driven regional dispatch. No per-frame scan, worker creation or RTS command.

var _inventory: SettlementInventory
var _camp: CampStorageZone
var _nav: WorldNavigation
var _region: StringName
var _entries: Dictionary = {}
var _pending: Array[Dictionary] = []
var _flush_queued: bool = false
var _assigning: bool = false
var _admitting_unit: Unit = null
var _admitting_order: RecoveryOrder = null
var _admitting_explicit: bool = false
var _admitting_recovery_continuation: bool = false


func is_admitting_recovery(unit: Unit, order: RecoveryOrder, explicit: bool) -> bool:
	return (
		_assigning
		and unit != null
		and order != null
		and _admitting_unit == unit
		and _admitting_order == order
		and _admitting_explicit == explicit
	)


func is_admitting_recovery_continuation(unit: Unit, order: RecoveryOrder) -> bool:
	return _assigning and _admitting_unit == unit and _admitting_order == order and _admitting_recovery_continuation


func configure(inventory: SettlementInventory, camp: CampStorageZone, nav: WorldNavigation, region: StringName) -> void:
	_inventory = inventory
	_camp = camp
	_nav = nav
	_region = region
	_inventory.inventory_changed.connect(_on_safe_event)
	_nav.navigation_ready.connect(_on_safe_event)
	set_process(false)
	set_physics_process(false)


func schedule_committed(cancel_id: StringName, cargo: Array) -> void:
	var record := _record(cancel_id)
	if record == null or not record.has_unsettled_custody():
		return
	for entry: Dictionary in cargo:
		var uid: StringName = entry.before.unit_id
		if not record.assigned_unit_ids.has(uid) and not record.transit_lots_by_unit.has(uid):
			continue
		var carrier: Unit = entry.unit as Unit
		var construction: ConstructOrder = null
		if is_instance_valid(carrier) and carrier.get_order_revision() == entry.order_revision:
			var current := carrier.get_current_order() as ConstructOrder
			if current != null and _matches_cancelled_site(current, record):
				construction = current
		# Its normal finish may win the race with the deferred flush. Preserve proof
		# of the exact order at cancellation, never just the presence of cargo.
		_pending.append({
			"cancel_id": cancel_id, "unit_id": uid, "revision": entry.order_revision,
			"construction": construction,
		})
	_queue_flush()


func assign(cancel_id: StringName, units: Array[Unit]) -> Dictionary:
	if _assigning or _busy():
		return {"ok": false, "reason": "busy", "assigned": 0}
	var count := 0
	var seen: Dictionary = {}
	for unit: Unit in units:
		if not is_instance_valid(unit) or seen.has(unit.get_instance_id()):
			continue
		seen[unit.get_instance_id()] = true
		if _assign(cancel_id, unit, unit.get_order_revision(), true):
			count += 1
	return {"ok": count > 0, "reason": "" if count > 0 else "no_eligible_worker", "assigned": count}


func _record(cancel_id: StringName) -> ReservedWithdrawalCoordinator.CancellationCustodyRecord:
	if not is_instance_valid(_camp) or not _camp.is_inside_tree():
		return null
	return CancellationRecoveryTransaction._record(_camp.get_world_3d(), _region, cancel_id)


## Intersect dispatch state with outstanding custody. An idle order waiting for a
## different carrier to unload is not making progress on its own.
func get_carrier_activity_readonly(cancel_id: StringName) -> Dictionary:
	var interrupted := PackedStringArray()
	var active := PackedStringArray()
	var record := _record(cancel_id)
	if record != null and record.has_unsettled_custody():
		var has_pickups := record.get_local_custody_total() > 0
		for uid: StringName in _entries:
			var entry: Dictionary = _entries[uid]
			if entry.cancel_id != cancel_id:
				continue
			var in_transit := record.transit_lots_by_unit.has(uid)
			var unit := entry.unit.get_ref() as Unit
			var label := String(uid)
			if is_instance_valid(unit) and unit.get_definition() != null:
				label = "%s (%s)" % [unit.get_definition().display_name, uid]
			if entry.manual and in_transit:
				interrupted.append(label)
			elif entry.order is RecoveryOrder and entry.order.is_active() and (in_transit or has_pickups):
				active.append(label)
	return {"interrupted": interrupted, "active": active}


func _busy() -> bool:
	return not is_instance_valid(_camp) or not _camp.is_inside_tree() or ReservedWithdrawalCoordinator.is_region_transaction_active_readonly(_camp.get_world_3d(), _region) or _inventory.is_transaction_busy()


static func _matches_cancelled_site(
	order: ConstructOrder, record: ReservedWithdrawalCoordinator.CancellationCustodyRecord
) -> bool:
	return (
		is_instance_valid(order.site)
		and order.site.is_inside_tree()
		and order.site.get_world_3d().get_instance_id() == record.world_instance_id
		and order.site.site_id == record.site_id
		and order.site.get_generation() == record.generation
		and record.visual_site != null and record.visual_site.get_ref() == order.site
		and order.site.get_site_state() == ConstructionSite.SiteState.CANCELLED
	)


func _assign(
	cancel_id: StringName, unit: Unit, expected_revision: int, explicit: bool,
	construction: ConstructOrder = null
) -> bool:
	if _assigning or _busy() or not is_instance_valid(unit) or not unit.is_inside_tree() or unit.is_queued_for_deletion() or unit.get_order_revision() != expected_revision:
		return false
	if not UnitControlPermissions.can_perform_recovery_order(unit):
		return false
	var uid := unit.get_character_id()
	var had_prior: bool = _entries.has(uid)
	var prior: Dictionary = _entries.get(uid, {})
	if not explicit and prior.get("manual", false):
		return false
	var record := _record(cancel_id)
	if record == null or not record.has_unsettled_custody() or not ReservedWithdrawalCoordinator.validate_unit_identity_in_domain_readonly(_camp.get_world_3d(), _region, unit, unit.get_carry_load(), get_tree()).ok:
		return false
	var current := unit.get_current_order()
	if current is RecoveryOrder:
		return current.cancel_id == cancel_id and current.is_active()
	if current != null and current.is_active():
		if not current is ConstructOrder or not _matches_cancelled_site(current as ConstructOrder, record):
			return false
	var site_handoff: bool = (
		construction != null
		and construction._unit == unit
		and record.assigned_unit_ids.has(uid)
		and _matches_cancelled_site(construction, record)
		and (current == construction or (current == null and construction.is_finished()))
	)
	# A safe event can resume this same technically blocked order. Any intervening
	# personal order invalidates the recorded revision, even from an earlier listener.
	var technical_retry: bool = (
		not explicit and bool(prior.get("technical_retry", false))
		and prior.cancel_id == cancel_id and prior.revision == expected_revision
		and prior.unit.get_ref() == unit and record.recovery_unit_ids.has(uid)
	)
	if not prior.is_empty() and prior.get("unit") is WeakRef:
		var previous := prior.unit.get_ref() as Unit
		if is_instance_valid(previous) and previous.order_finished.is_connected(prior.callback):
			previous.order_finished.disconnect(prior.callback)
	var order := RecoveryOrder.new(cancel_id, _region, _camp, _inventory, self)
	var callback := _on_order_finished.bind(uid)
	_entries[uid] = {"unit": weakref(unit), "order": order, "callback": callback, "cancel_id": cancel_id, "revision": expected_revision + 1, "manual": false}
	if not unit.order_finished.is_connected(callback):
		unit.order_finished.connect(callback)
	_assigning = true
	_admitting_unit = unit
	_admitting_order = order
	_admitting_explicit = explicit
	_admitting_recovery_continuation = site_handoff or technical_retry
	var accepted: bool = unit.issue_recovery_order(order, expected_revision, explicit)
	_admitting_unit = null
	_admitting_order = null
	_admitting_explicit = false
	_admitting_recovery_continuation = false
	_assigning = false
	if not accepted and unit.get_order_revision() == expected_revision:
		if unit.order_finished.is_connected(callback):
			unit.order_finished.disconnect(callback)
		if had_prior:
			_entries[uid] = prior
			if prior.get("unit") is WeakRef:
				var restored_prev := prior.unit.get_ref() as Unit
				if is_instance_valid(restored_prev) and not restored_prev.order_finished.is_connected(prior.callback):
					restored_prev.order_finished.connect(prior.callback)
		else:
			_entries.erase(uid)
		return false
	if unit.get_current_order() != order:
		if not order.is_finished():
			order.mark_cancelled(UnitOrder.REASON_REPLACED)
		_entries[uid].manual = true
		_entries[uid].order = null
		_entries[uid].revision = unit.get_order_revision()
	if unit.get_current_order() == order and order.is_active() and not record.recovery_unit_ids.has(uid):
		record.recovery_unit_ids.append(uid)
		record.revision += 1
	return unit.get_current_order() == order and order.is_active()


func _on_order_finished(order: UnitOrder, uid: StringName) -> void:
	var entry: Dictionary = _entries.get(uid, {})
	if entry.is_empty() or entry.order != order:
		return
	entry.order = null
	entry.manual = order is RecoveryOrder and order.manual_interruption
	var unit := entry.unit.get_ref() as Unit
	entry.technical_retry = (
		order is RecoveryOrder and order.status == UnitOrder.Status.FAILED and not entry.manual
		and is_instance_valid(unit) and entry.revision == unit.get_order_revision()
	)
	# Keep the revision recorded when this order was admitted, even if a listener already installed a successor.
	notify_progress(entry.cancel_id)


func notify_progress(cancel_id: StringName) -> void:
	for entry: Dictionary in _entries.values():
		if entry.cancel_id == cancel_id and entry.order is RecoveryOrder:
			entry.order.wake_up()


func _on_safe_event() -> void:
	# Only previously assigned technical failures are eligible. Manual overrides persist.
	for uid: StringName in _entries:
		var entry: Dictionary = _entries[uid]
		if entry.order is RecoveryOrder:
			entry.order.wake_up()
		elif entry.get("technical_retry", false) and not entry.manual:
			_pending.append({"cancel_id": entry.cancel_id, "unit_id": uid, "revision": entry.revision})
	_queue_flush()


func _queue_flush() -> void:
	if not _flush_queued and is_inside_tree():
		_flush_queued = true
		call_deferred("_flush")


func _flush() -> void:
	_flush_queued = false
	if not is_inside_tree():
		return
	var pending := _pending
	_pending = []
	for request: Dictionary in pending:
		for node: Node in get_tree().get_nodes_in_group(Unit.GROUP_SELECTABLE_UNITS):
			var unit := node as Unit
			if is_instance_valid(unit) and unit.is_inside_tree() and unit.get_character_id() == request.unit_id and unit.get_world_3d() == _camp.get_world_3d():
				_assign(request.cancel_id, unit, request.revision, false, request.get("construction") as ConstructOrder)


func _exit_tree() -> void:
	if _inventory != null and _inventory.inventory_changed.is_connected(_on_safe_event):
		_inventory.inventory_changed.disconnect(_on_safe_event)
	if is_instance_valid(_nav) and _nav.navigation_ready.is_connected(_on_safe_event):
		_nav.navigation_ready.disconnect(_on_safe_event)
	for entry: Dictionary in _entries.values():
		var unit := entry.unit.get_ref() as Unit
		if is_instance_valid(unit) and unit.order_finished.is_connected(entry.callback):
			unit.order_finished.disconnect(entry.callback)
	_entries.clear()
	_pending.clear()
