class_name StoryGraph
extends RefCounted
## Graph inspection utilities for reachability and automatic-node cycle detection.


static func get_outgoing_targets(node: Dictionary, calls: Dictionary = {}, puzzles: Dictionary = {}) -> Array[String]:
	var targets: Array[String] = []
	var n_type := str(node.get("type", ""))
	match n_type:
		"message_sequence":
			var next_id := str(node.get("next_node", ""))
			if not next_id.is_empty():
				targets.append(next_id)
			for ev in node.get("events", []):
				if typeof(ev) == TYPE_DICTIONARY:
					for eff in ev.get("effects", []):
						if typeof(eff) == TYPE_DICTIONARY and str(eff.get("op", "")) == "goto_node":
							targets.append(str(eff.get("node_id", "")))
		"choice_prompt":
			for ch in node.get("choices", []):
				if typeof(ch) == TYPE_DICTIONARY:
					var dest := str(ch.get("next_node", ""))
					if not dest.is_empty():
						targets.append(dest)
		"call_event":
			var cid := str(node.get("call_id", ""))
			var call_obj: Dictionary = calls.get(cid, {})
			for k in ["on_accept_node", "on_decline_node", "on_complete_node", "on_max_decline_node"]:
				var d := str(call_obj.get(k, ""))
				if not d.is_empty():
					targets.append(d)
			var fallback := str(node.get("next_node", ""))
			if not fallback.is_empty():
				targets.append(fallback)
		"puzzle_gate":
			var pid := str(node.get("puzzle_id", ""))
			var puzzle_obj: Dictionary = puzzles.get(pid, {})
			for k in ["on_solve_node", "on_fail_node"]:
				var d := str(puzzle_obj.get(k, ""))
				if not d.is_empty():
					targets.append(d)
		"branch":
			for br in node.get("branches", []):
				if typeof(br) == TYPE_DICTIONARY:
					var dest := str(br.get("next_node", ""))
					if not dest.is_empty():
						targets.append(dest)
			var fb := str(node.get("fallback_node", ""))
			if not fb.is_empty():
				targets.append(fb)
	return targets


static func find_unreachable_nodes(start_node: String, nodes: Dictionary, calls: Dictionary = {}, puzzles: Dictionary = {}) -> Array[String]:
	var unreachable: Array[String] = []
	if not nodes.has(start_node):
		for k in nodes.keys():
			unreachable.append(str(k))
		return unreachable

	var visited: Dictionary = {}
	var queue: Array[String] = [start_node]
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		if visited.has(cur) or not nodes.has(cur):
			continue
		visited[cur] = true
		var targets := get_outgoing_targets(nodes[cur], calls, puzzles)
		for t in targets:
			if not visited.has(t):
				queue.append(t)

	for node_id in nodes.keys():
		if not visited.has(str(node_id)):
			unreachable.append(str(node_id))
	return unreachable


static func find_automatic_cycles(nodes: Dictionary) -> Array[Array]:
	## Detects cycles that contain ONLY automatic (non-blocking) nodes.
	var auto_adj: Dictionary = {}
	for node_id_var in nodes.keys():
		var node_id := str(node_id_var)
		var node: Variant = nodes[node_id_var]
		if typeof(node) != TYPE_DICTIONARY:
			continue
		var n_type := str(node.get("type", ""))
		if EpisodeSchema.BLOCKING_NODE_TYPES.has(n_type):
			continue
		var edges: Array[String] = []
		if n_type == "message_sequence":
			var nxt := str(node.get("next_node", ""))
			if not nxt.is_empty() and nodes.has(nxt):
				edges.append(nxt)
		elif n_type == "branch":
			for br in node.get("branches", []):
				if typeof(br) == TYPE_DICTIONARY:
					var dst := str(br.get("next_node", ""))
					if not dst.is_empty() and nodes.has(dst):
						edges.append(dst)
			var fb := str(node.get("fallback_node", ""))
			if not fb.is_empty() and nodes.has(fb):
				edges.append(fb)
		auto_adj[node_id] = edges

	var cycles: Array[Array] = []
	var state: Dictionary = {} # 0/missing = unvisited, 1 = visiting, 2 = done
	var stack: Array[String] = []

	for nid in auto_adj.keys():
		if not state.has(nid):
			_dfs_cycle(nid, auto_adj, state, stack, cycles)
	return cycles


static func _dfs_cycle(u: String, adj: Dictionary, state: Dictionary, stack: Array[String], cycles: Array[Array]) -> void:
	state[u] = 1
	stack.append(u)
	for v in adj.get(u, []):
		if not adj.has(v):
			continue
		var st: int = state.get(v, 0)
		if st == 0:
			_dfs_cycle(v, adj, state, stack, cycles)
		elif st == 1:
			var idx := stack.find(v)
			if idx >= 0:
				var cycle := stack.slice(idx)
				cycle.append(v)
				cycles.append(cycle)
	stack.pop_back()
	state[u] = 2
