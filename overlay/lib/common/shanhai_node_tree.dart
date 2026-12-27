/// Traverses selectable members reachable from the main selector.
///
/// Nested Selector groups are traversed recursively. Non-Selector groups
/// (URL-test, fallback, load-balance, etc.) are exposed as a single selectable
/// candidate; their internal members are never returned as direct targets.
/// Names, rather than endpoints, identify candidates so distinct configs that
/// share a server address remain distinct.
List<String> collectSelectableNodeNames({
  required String root,
  required Map<String, List<String>> groupMembers,
  required Set<String> selectorGroups,
  Set<String> excluded = const {'DIRECT', 'REJECT'},
}) {
  final result = <String>{};
  final visited = <String>{};

  void visit(String groupName) {
    if (!visited.add(groupName)) return;
    for (final member in groupMembers[groupName] ?? const <String>[]) {
      if (selectorGroups.contains(member)) {
        visit(member);
      } else if (excluded.contains(member)) {
        continue;
      } else if (groupMembers.containsKey(member)) {
        // Keep non-selector groups selectable as a whole. Do not descend into
        // URL-test internals, because the core owns their active-node choice.
        result.add(member);
      } else {
        result.add(member);
      }
    }
  }

  visit(root);
  return result.toList();
}

/// Returns the selector chain from [root] to [node].
///
/// The caller selects the candidate in the innermost containing Selector,
/// then walks outward. A non-Selector group is treated as a leaf candidate.
List<String>? selectorPathForNode({
  required String root,
  required String node,
  required Map<String, List<String>> groupMembers,
  required Set<String> selectorGroups,
}) {
  final visiting = <String>{};

  List<String>? visit(String groupName) {
    if (!visiting.add(groupName)) return null;
    for (final member in groupMembers[groupName] ?? const <String>[]) {
      if (selectorGroups.contains(member)) {
        final nested = visit(member);
        if (nested != null) return [groupName, ...nested];
      } else if (member == node) {
        // Includes ordinary proxies and non-Selector groups as whole targets.
        return [groupName];
      }
    }
    visiting.remove(groupName);
    return null;
  }

  return visit(root);
}

/// Whether an automatic selector should replace the currently selected node.
/// A missing/failed current probe or a node outside the candidate pool is an
/// immediate failover; otherwise require a strict improvement greater than
/// [minimumImprovementMs] to avoid flapping.
bool shouldSwitchAutoNode({
  required int? currentDelay,
  required int bestDelay,
  required bool currentIsCandidate,
  bool force = false,
  int minimumImprovementMs = 100,
}) {
  if (force || !currentIsCandidate || currentDelay == null || currentDelay <= 0) {
    return true;
  }
  return currentDelay - bestDelay > minimumImprovementMs;
}
