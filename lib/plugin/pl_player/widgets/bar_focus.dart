import 'package:material_ui/material_ui.dart';

/// 底部控制条按钮的焦点注册表。
/// 移动时按屏幕横坐标排序（固定链表），方向键逐格步进、首尾循环，
/// 不依赖构建顺序，按钮重建也不会打乱次序。
class BarFocusRegistry {
  final List<FocusNode> nodes = <FocusNode>[];

  /// 控件在控制条上的固定位置（越小越靠左/越靠前）
  final Map<FocusNode, int> _order = <FocusNode, int>{};

  /// 控制条收起后，焦点交还给播放页外层节点
  FocusNode? returnNode;

  /// 控制条当前是否展开。收起时即使焦点残留在按钮上，按钮也不接管 OK 键，
  /// 保证“从剧集页返回全屏后按 OK 是继续播放，而不是又打开剧集页”。
  bool visible = true;

  bool release() {
    final primary = FocusManager.instance.primaryFocus;
    if (primary != null && nodes.contains(primary)) {
      final target = returnNode;
      if (target != null && target.canRequestFocus) {
        target.requestFocus();
      } else {
        primary.unfocus();
      }
      return true;
    }
    return false;
  }

  bool hasFocus() {
    final primary = FocusManager.instance.primaryFocus;
    return primary != null && nodes.contains(primary);
  }

  void register(FocusNode node, {int order = 0}) {
    if (!nodes.contains(node)) nodes.add(node);
    _order[node] = order;
  }

  void unregister(FocusNode node) {
    nodes.remove(node);
    _order.remove(node);
  }

  void clear() => nodes.clear();

  /// 当前真正渲染出来的可见按钮（隐藏的自动跳过），
  /// 按控件在控制条上的固定位置排序，不受 build 时机影响。
  List<FocusNode> ordered() {
    final list = <FocusNode>[];
    for (final node in nodes) {
      final ctx = node.context;
      if (ctx == null || !ctx.mounted) continue;
      final box = ctx.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      if (box.size.width <= 0 || box.size.height <= 0) continue;
      list.add(node);
    }
    final seq = {for (var i = 0; i < list.length; i++) list[i]: i};
    list.sort((a, b) {
      final c = (_order[a] ?? 0).compareTo(_order[b] ?? 0);
      return c != 0 ? c : seq[a]!.compareTo(seq[b]!);
    });
    return list;
  }

  FocusNode? get first {
    final list = ordered();
    return list.isEmpty ? null : list.first;
  }

  FocusNode? get last {
    final list = ordered();
    return list.isEmpty ? null : list.last;
  }

  bool contains(FocusNode? node) => node != null && nodes.contains(node);

  void focusFirst() {
    final node = first;
    if (node != null) node.requestFocus();
  }

  /// 向右移动一格，到末尾回到开头
  void moveNext(FocusNode? current) {
    final list = ordered();
    if (list.isEmpty) return;
    final i = current == null ? -1 : list.indexOf(current);
    if (i < 0) {
      list.first.requestFocus();
      return;
    }
    list[(i + 1) % list.length].requestFocus();
  }

  /// 向左移动一格，到开头回到末尾
  void movePrev(FocusNode? current) {
    final list = ordered();
    if (list.isEmpty) return;
    final i = current == null ? 0 : list.indexOf(current);
    if (i < 0) {
      list.last.requestFocus();
      return;
    }
    list[(i - 1 + list.length) % list.length].requestFocus();
  }
}

class BarFocusScope extends InheritedWidget {
  const BarFocusScope({
    super.key,
    required this.registry,
    required super.child,
  });

  final BarFocusRegistry registry;

  static BarFocusRegistry? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<BarFocusScope>()
        ?.registry;
  }

  @override
  bool updateShouldNotify(BarFocusScope oldWidget) =>
      registry != oldWidget.registry;
}

/// 给控制条上的每个按钮标注它在控制条上的固定位置
class BarOrderScope extends InheritedWidget {
  const BarOrderScope({
    super.key,
    required this.order,
    required super.child,
  });

  final int order;

  static int? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<BarOrderScope>()?.order;
  }

  @override
  bool updateShouldNotify(BarOrderScope oldWidget) =>
      order != oldWidget.order;
}
