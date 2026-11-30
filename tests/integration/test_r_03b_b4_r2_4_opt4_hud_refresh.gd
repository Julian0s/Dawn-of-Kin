extends TestCase

const MAIN_SCENE := preload("res://src/main/main.tscn")
const TREE := preload("res://src/economy/sources/tree_source.tscn")
const ROCK := preload("res://src/economy/sources/rock_source.tscn")


class CountingBoard extends CommunityWorkBoard:
	var source_lookups: int = 0

	func get_active_task_for_source(source: ResourceSource) -> WorkTask:
		source_lookups += 1
		return super.get_active_task_for_source(source)


func test_opt4_t01_one_board_lookup_per_selected_source_in_a_batch() -> void:
	var board := add_test_child(CountingBoard.new()) as CountingBoard
	var hud := add_test_child(CommunitySelectionActionsHud.new()) as CommunitySelectionActionsHud
	var tree_a := add_test_child(TREE.instantiate()) as ResourceSource
	var tree_b := add_test_child(TREE.instantiate()) as ResourceSource
	var rock := add_test_child(ROCK.instantiate()) as ResourceSource
	var selection := SourceSelectionModel.new()
	selection.configure(board.is_source_in_region_domain)
	selection.add_sources([tree_a, tree_b, rock])
	hud.configure(selection, board)

	var previous: int = hud.get_refresh_invocation_count()
	hud.begin_batch_refresh()
	var task := board.register_gather_task(tree_a).get("task") as WorkTask
	board.block_for_reauthorization(task)
	board.register_gather_task(rock)
	board.source_lookups = 0
	hud.end_batch_refresh()

	assert_eq(board.source_lookups, 3, "One active-task lookup per selected source")
	assert_eq(hud.get_refresh_invocation_count() - previous, 1, "Existing synchronous batch refresh")
	assert_eq(hud.get_category_count_text(&"wood"), "2")
	assert_eq(hud.get_category_visual_state(&"wood"), CommunitySelectionActionsHud.STATE_PARTIAL)
	assert_eq(hud.get_category_cancel_text(&"wood"), "×1")
	assert_eq(hud.get_category_cancel_count(&"stone"), 1)


func test_opt4_t02_cancel_seals_still_use_board_scope_and_live_reauthorization() -> void:
	var board := add_test_child(CommunityWorkBoard.new()) as CommunityWorkBoard
	var hud := add_test_child(CommunitySelectionActionsHud.new()) as CommunitySelectionActionsHud
	var tree_a := add_test_child(TREE.instantiate()) as ResourceSource
	var tree_b := add_test_child(TREE.instantiate()) as ResourceSource
	var selection := SourceSelectionModel.new()
	selection.add_sources([tree_a, tree_b])
	hud.configure(selection, board)
	var task_a := board.register_gather_task(tree_a).get("task") as WorkTask
	var task_b := board.register_gather_task(tree_b).get("task") as WorkTask
	board.block_for_reauthorization(task_a)
	assert_eq(hud.get_category_visual_state(&"wood"), CommunitySelectionActionsHud.STATE_BLOCKED_REAUTH)
	assert_eq(hud.get_category_cancel_count(&"wood"), 2)
	assert_true(bool(board.reauthorize_gather_task(task_a).get("ok")))
	assert_eq(hud.get_category_visual_state(&"wood"), CommunitySelectionActionsHud.STATE_AUTHORIZED)

	task_a.region_id = &"foreign_task"
	tree_b.set_meta(&"region_id", &"foreign_source")
	board.notify_task_updated(task_b)
	assert_eq(hud.get_category_visual_state(&"wood"), CommunitySelectionActionsHud.STATE_AUTHORIZED)
	assert_eq(hud.get_category_count_text(&"wood"), "2")
	assert_eq(hud.get_category_cancel_count(&"wood"), 0)
	assert_false(hud.is_category_cancel_visible(&"wood"))

	task_a.region_id = board.get_region_id()
	board.notify_task_updated(task_a)
	assert_eq(hud.get_category_cancel_count(&"wood"), 1)
	assert_eq(hud.get_category_cancel_text(&"wood"), "×1")
	board.close_task(task_a, WorkTask.State.CANCELLED, WorkTask.REASON_PLAYER_CANCELLED)
	assert_eq(hud.get_category_visual_state(&"wood"), CommunitySelectionActionsHud.STATE_PARTIAL)
	assert_eq(hud.get_category_cancel_count(&"wood"), 0)


func test_opt4_t06_reentrant_updates_and_unbind_inside_batch() -> void:
	var board := add_test_child(CommunityWorkBoard.new()) as CommunityWorkBoard
	var hud := add_test_child(CommunitySelectionActionsHud.new()) as CommunitySelectionActionsHud
	var tree := add_test_child(TREE.instantiate()) as ResourceSource
	var selection := SourceSelectionModel.new()
	selection.add_sources([tree])
	hud.configure(selection, board)
	board.task_registered.connect(func(task: WorkTask) -> void:
		board.block_for_reauthorization(task)
	, CONNECT_ONE_SHOT)

	hud.begin_batch_refresh()
	var task := board.register_gather_task(tree).get("task") as WorkTask
	hud.end_batch_refresh()
	assert_eq(hud.get_category_visual_state(&"wood"), CommunitySelectionActionsHud.STATE_BLOCKED_REAUTH)
	assert_eq(hud.get_category_cancel_count(&"wood"), 1)

	board.task_updated.connect(func(_task: WorkTask) -> void: hud.unbind(), CONNECT_ONE_SHOT)
	hud.begin_batch_refresh()
	board.reauthorize_gather_task(task)
	var count_on_unbind := hud.get_refresh_invocation_count()
	hud.end_batch_refresh()
	assert_eq(hud.get_refresh_invocation_count(), count_on_unbind)
	assert_false(hud.is_panel_visible())
	hud.configure(selection, board)
	assert_eq(hud.get_category_visual_state(&"wood"), CommunitySelectionActionsHud.STATE_AUTHORIZED)
	assert_eq(hud.get_category_cancel_count(&"wood"), 1)


func test_opt4_t17_d2_p01_without_and_with_closed_history() -> void:
	for history: int in [0, 1024]:
		await _verify_d2_p01(history)


func _verify_d2_p01(history: int) -> void:
	var main := add_test_child(MAIN_SCENE.instantiate()) as MainScene
	for founder: Unit in main.get_units():
		founder.set_automatic_work_return(true)
	var nav := main.get_test_map().get_navigation()
	for _i: int in range(180):
		if nav.is_navigation_ready():
			break
		await wait_physics_frames()
	if not assert_true(nav.is_navigation_ready(), "Navigation synchronized"):
		return
	var board := main.get_community_work_board()
	var disp := main.get_community_task_dispatcher()
	var hud := main.get_community_selection_actions_hud()
	var selection := main.get_source_selection_model()
	var input := main.get_input_controller() as AutonomousGatherInput
	var sources := main.get_test_map().get_all_region_resource_sources()
	for _i: int in range(history):
		var closed := board.register_gather_task(sources[0]).get("task") as WorkTask
		board.close_task(closed, WorkTask.State.CANCELLED, WorkTask.REASON_PLAYER_CANCELLED)
	await wait_process_frames(2)
	selection.add_sources(sources)
	for category: StringName in [&"wood", &"stone", &"food"]:
		input.authorize_selected_category(category)
	await wait_process_frames(4)

	var assigned := [0]
	disp.task_assigned.connect(func(_t: WorkTask, _u: Unit, _o: GatherResourceOrder) -> void: assigned[0] += 1)
	var flushes_before := disp.get_flush_execution_count()
	var refreshes_before := hud.get_refresh_invocation_count()
	var feedback := main.get_autonomous_gather_feedback()
	var result := input.cancel_selected_category(&"wood")
	assert_eq(int(result.get("cancelled_count", 0)), 6)
	assert_eq(hud.get_category_visual_state(&"wood"), CommunitySelectionActionsHud.STATE_AVAILABLE)
	assert_eq(hud.get_category_cancel_count(&"wood"), 0)
	assert_eq(hud.get_category_cancel_count(&"stone"), 4)
	assert_eq(hud.get_category_cancel_count(&"food"), 4)
	assert_eq(feedback.last_message, "Corte de madeira cancelado (6 árvores).")
	assert_eq(selection.get_selected_count(), 14)
	assert_eq(hud.get_refresh_invocation_count() - refreshes_before, 1)
	await wait_process_frames(4)
	assert_eq(disp.get_flush_execution_count() - flushes_before, 1)
	assert_eq(assigned[0], 2)
	assert_eq(hud.get_refresh_invocation_count() - refreshes_before, 2)
	assert_eq(board.get_active_tasks().size(), 8)
	assert_eq(board.get_all_tasks().size(), history + 14)
	main.queue_free()
	await wait_process_frames(3)
