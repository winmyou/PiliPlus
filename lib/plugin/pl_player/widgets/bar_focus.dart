import 'package:material_ui/material_ui.dart';

/// 底部控制条按钮的焦点注册表。
/// 移动时按屏幕横坐标排序（固定链表），方向键逐格步进、首尾循环，
/// 不依赖构建顺序，按钮重建也不会打乱次序。
class BarFocusRegistry {
  final List<FocusNode> nodes = <FocusNode>[];

  /// 控制条收起后，焦点交还给播放页外层节点
  FocusNode? returnNode;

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

  void register(FocusNode node) {
    if (!nodes.contains(node)) nodes.add(node);
  }

  void unregister(FocusNode node) {
    nodes.remove(node);
  }

  void clear() => nodes.clear();

  /// 按屏幕横坐标排序后的固定链表
  List<FocusNode> ordered() {
    final list = <FocusNode>[];
    for (final node in nodes) {
      if (node.context == null) continue;
      final box = node.context!.findRenderObject();
      if (box is RenderBox && box.hasSize) list.add(node);
    }
    list.sort((a, b) {
      final ra = a.context?.findRenderObject();
      final rb = b.context?.findRenderObject();
      if (ra is! RenderBox || rb is! RenderBox) return 0;
      return ra
          .localToGlobal(Offset.zero)
          .dx
          .compareTo(rb.localToGlobal(Offset.zero).dx);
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