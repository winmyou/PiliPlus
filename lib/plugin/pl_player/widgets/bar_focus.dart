import 'package:material_ui/material_ui.dart';

/// 底部控制条按钮的焦点注册表。
/// 移动时按屏幕横坐标排序（固定链表），方向键逐格步进、首尾循环，
/// 不依赖构建顺序，按钮重建也不会打乱次序。
class BarFocusRegistry {
  final List<FocusNode> nodes = <FocusNode>[];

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

  /// 每帧按实际构建顺序登记：已存在的先移除再追加，
  /// 这样链表顺序始终等于控制条当前的渲染顺序（按钮显隐、顺序调整都会跟随）。
  void register(FocusNode node) {
    nodes.remove(node);
    nodes.add(node);
  }

  void unregister(FocusNode node) {
    nodes.remove(node);
  }

  void clear() => nodes.clear();

  /// 当前真正渲染出来的可见按钮，按渲染顺序排列（隐藏的自动跳过）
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