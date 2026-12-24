import 'package:material_ui/material_ui.dart';

/// 底部控制条按钮的焦点注册表。
/// 按构建顺序（即屏幕从左到右）登记 FocusNode，方向键移动时首尾循环。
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

  FocusNode? get first => nodes.isEmpty ? null : nodes.first;
  FocusNode? get last => nodes.isEmpty ? null : nodes.last;

  bool contains(FocusNode? node) => node != null && nodes.contains(node);

  void focusFirst() {
    if (nodes.isEmpty) return;
    nodes.first.requestFocus();
  }

  /// 向右移动，到末尾回到开头
  void moveNext(FocusNode? current) {
    if (nodes.isEmpty) return;
    final i = current == null ? -1 : nodes.indexOf(current);
    if (i < 0) {
      nodes.first.requestFocus();
      return;
    }
    nodes[(i + 1) % nodes.length].requestFocus();
  }

  /// 向左移动，到开头回到末尾
  void movePrev(FocusNode? current) {
    if (nodes.isEmpty) return;
    final i = current == null ? 0 : nodes.indexOf(current);
    if (i < 0) {
      nodes.last.requestFocus();
      return;
    }
    nodes[(i - 1 + nodes.length) % nodes.length].requestFocus();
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