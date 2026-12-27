import 'package:flutter_test/flutter_test.dart';
import 'package:fl_clash/common/shanhai_node_tree.dart';

void main() {
  // The five Asia nodes below represent distinct UUID/port configs that share
  // the same TLS servername (8586ai.com).
  const groups = {
    'GLOBAL': ['USA A', 'USA B', 'Other C', 'Japan', 'Singapore', 'Hong Kong', 'Auto'],
    'Japan': ['Japan A', 'Japan B'],
    'Singapore': ['Singapore A', 'Singapore B'],
    'Hong Kong': ['Hong Kong A'],
    'Auto': ['Japan A', 'Singapore A'],
  };
  const selectors = {'GLOBAL', 'Japan', 'Singapore', 'Hong Kong'};

  test('keeps all eight nodes, including five nodes sharing one endpoint', () {
    final nodes = collectSelectableNodeNames(
      root: 'GLOBAL',
      groupMembers: groups,
      selectorGroups: selectors,
    );
    expect(nodes, hasLength(9));
    expect(
      nodes,
      containsAll([
        'USA A',
        'USA B',
        'Other C',
        'Japan A',
        'Japan B',
        'Singapore A',
        'Singapore B',
        'Hong Kong A',
        'Auto',
      ]),
    );
  });


  test('keeps all sixteen nodes instead of truncating the visible list', () {
    const manyGroups = {
      'GLOBAL': ['Region A', 'Region B', 'Region C', 'Region D'],
      'Region A': ['A1', 'A2', 'A3', 'A4'],
      'Region B': ['B1', 'B2', 'B3', 'B4'],
      'Region C': ['C1', 'C2', 'C3', 'C4'],
      'Region D': ['D1', 'D2', 'D3', 'D4'],
    };
    expect(
      collectSelectableNodeNames(
        root: 'GLOBAL',
        groupMembers: manyGroups,
        selectorGroups: const {'GLOBAL', 'Region A', 'Region B', 'Region C', 'Region D'},
      ),
      hasLength(16),
    );
  });

  test('returns the full selector path for nested node switching', () {
    expect(
      selectorPathForNode(
        root: 'GLOBAL',
        node: 'Singapore B',
        groupMembers: groups,
        selectorGroups: selectors,
      ),
      ['GLOBAL', 'Singapore'],
    );
  });

  test('keeps URL-test groups selectable as a whole, without exposing internals', () {
    const nestedGroups = {
      'GLOBAL': ['Auto'],
      'Auto': ['Internal A', 'Internal B'],
    };
    final candidates = collectSelectableNodeNames(
      root: 'GLOBAL',
      groupMembers: nestedGroups,
      selectorGroups: const {'GLOBAL'},
    );
    expect(candidates, ['Auto']);
    expect(candidates, isNot(contains('Internal A')));
    expect(
      selectorPathForNode(
        root: 'GLOBAL',
        node: 'Auto',
        groupMembers: nestedGroups,
        selectorGroups: const {'GLOBAL'},
      ),
      ['GLOBAL'],
    );
  });

  test('auto selection only switches for a >100ms improvement or failure', () {
    expect(shouldSwitchAutoNode(currentDelay: 200, bestDelay: 100, currentIsCandidate: true), isFalse);
    expect(shouldSwitchAutoNode(currentDelay: 201, bestDelay: 100, currentIsCandidate: true), isTrue);
    expect(shouldSwitchAutoNode(currentDelay: null, bestDelay: 80, currentIsCandidate: true), isTrue);
    expect(shouldSwitchAutoNode(currentDelay: 250, bestDelay: 90, currentIsCandidate: false), isTrue);
    expect(shouldSwitchAutoNode(currentDelay: 80, bestDelay: 80, currentIsCandidate: true, force: true), isTrue);
  });

  test('guards against selector cycles', () {
    expect(
      collectSelectableNodeNames(
        root: 'A',
        groupMembers: const {'A': ['B'], 'B': ['A', 'Node']},
        selectorGroups: const {'A', 'B'},
      ),
      ['Node'],
    );
  });
}
