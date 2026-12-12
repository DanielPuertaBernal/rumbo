import 'task.dart';

/// A task together with its subtasks.
class TaskNode {
  TaskNode(this.task, [List<TaskNode>? children]) : children = children ?? [];

  final Task task;
  final List<TaskNode> children;

  bool get hasChildren => children.isNotEmpty;

  /// Leaf tasks below this node, or the node itself when it is a leaf.
  Iterable<Task> get leaves sync* {
    if (children.isEmpty) {
      yield task;
      return;
    }
    for (final child in children) {
      yield* child.leaves;
    }
  }

  int get leafCount => leaves.length;
  int get doneLeafCount => leaves.where((t) => t.isDone).length;

  /// Share of finished work, from 0 to 1. A finished parent counts as 1.
  double get progress {
    if (task.isDone) return 1;
    if (children.isEmpty) return 0;
    return doneLeafCount / leafCount;
  }

  /// The first pending subtask, in creation order: what to advance next.
  TaskNode? get nextStep {
    for (final child in children) {
      if (child.task.isDone) continue;
      return child.nextStep ?? child;
    }
    return null;
  }
}

/// Groups a flat list into root nodes, keeping creation order.
List<TaskNode> buildTree(List<Task> tasks) {
  final nodes = {for (final t in tasks) t.id: TaskNode(t)};
  final roots = <TaskNode>[];
  for (final task in tasks) {
    final node = nodes[task.id]!;
    final parent = task.parentId == null ? null : nodes[task.parentId];
    if (parent == null) {
      roots.add(node);
    } else {
      parent.children.add(node);
    }
  }
  return roots;
}
