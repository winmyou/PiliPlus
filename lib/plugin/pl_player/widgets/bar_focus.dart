import 'package:material_ui/material_ui.dart';

/// 底部控制条按钮的焦点注册表。
/// 移动时按屏幕横坐标排序（固定链表），方向键逐格步进、首尾循环，
/// 不依赖构建顺序，按钮重建也不会打乱次序。
class BarFocusRegistry {
  final List<FocusNode> nodes = <FocusNode>[];

  /// 控件在控制条上的固定位置（越小越靠左/越靠前）
  final Map<FocusNode, int> _order = <FocusNode, int>{};

  /// 当前选中项在“可见按钮数组”里的下标，-1 表示不在控制条上。
  /// 自己维护下标，不靠反查 primaryFocus，避免焦点漂移时跳首尾。
  int _index = -1;

  /// 控制条收起后，焦点交还给播放页外层节点
  FocusNode? returnNode;

  /// 控制条当前是否展开。收起时即使焦点残留在按钮上，按钮也不接管 OK 键，
  /// 保证“从剧集页返回全屏后按 OK 是继续播放，而不是又打开剧集页”。
  bool visible = true;

  bool release() {
    final primary = FocusManager.instance.primaryFocus;
    _index = -1;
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

  /// 控制条展开且焦点在按钮上（真正该由按钮处理方向键的状态）
  bool get active => visible && hasFocus();

  void register(FocusNode node, {int order = 0}) {
    if (!nodes.contains(node)) nodes.add(node);
    _order[node] = order;
  }

  void unregister(FocusNode node) {
    nodes.remove(node);
    _order.remove(node);
  }

  void clear() {
    nodes.clear();
    _order.clear();
    _index = -1;
  }

  /// 当前真正渲染出来的可见按钮（隐藏的自动跳过），
  /// 按控件在控制条上的固定位置排序，不受 build 时机影响。
  List<FocusNode> ordered() {
    final list = <FocusNode>[];
    for (final node in nodes) {
      final ctx = node.context;
      // 只排除真正不在树上的节点；能 build 出来的按钮就算可见，
      // 条件渲染隐藏的按钮本来就不会注册，不需要再按尺寸猜
      if (ctx == null || !ctx.mounted) continue;
      final box = ctx.findRenderObject();
      if (box is! RenderBox || !box.attached) continue;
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

  /// 算出“当前停在第几个”：优先按真实焦点，其次用内部下标，
  /// 两者都不成立才返回 -1（由调用方决定从头还是从尾开始）。
  int _resolveIndex(List<FocusNode> list) {
    final primary = FocusManager.instance.primaryFocus;
    final i = primary == null ? -1 : list.indexOf(primary);
    if (i >= 0) {
      _index = i;
      return i;
    }
    if (_index >= 0 && _index < list.length) return _index;
    return -1;
  }

  /// 把下标同步到真实焦点所在的按钮（鼠标点击、别的逻辑改焦点时用），
  /// 焦点不在链表里就保留原下标。
  void syncIndex() {
    final primary = FocusManager.instance.primaryFocus;
    if (primary == null) return;
    final i = ordered().indexOf(primary);
    if (i >= 0) _index = i;
  }

  /// 聚焦第 [i] 个可见按钮（越界自动钳制）
  void focusAt(int i) {
    final list = ordered();
    if (list.isEmpty) {
      _index = -1;
      return;
    }
    _index = i < 0 ? 0 : (i >= list.length ? list.length - 1 : i);
    list[_index].requestFocus();
  }

  /// 唤起控制条时聚焦第一个可见按钮
  void focusFirst() => focusAt(0);

  /// 向右移动一格，到末尾回到开头
  void moveNext() {
    final list = ordered();
    if (list.isEmpty) {
      _index = -1;
      return;
    }
    final i = _resolveIndex(list);
    if (i < 0) {
      focusAt(0);
      return;
    }
    focusAt((i + 1) % list.length);
  }

  /// 向左移动一格，到开头回到末尾
  void movePrev() {
    final list = ordered();
    if (list.isEmpty) {
      _index = -1;
      return;
    }
    final i = _resolveIndex(list);
    if (i < 0) {
      focusAt(list.length - 1);
      return;
    }
    focusAt((i - 1 + list.length) % list.length);
  }

  /// 当前是否停在控制条按钮上
  bool get hasIndex => _index >= 0;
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
