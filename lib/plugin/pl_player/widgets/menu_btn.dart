import 'package:PiliPlus/plugin/pl_player/widgets/bar_focus.dart';
import 'package:PiliPlus/utils/feed_back.dart';
import 'package:flutter/services.dart'
    show KeyDownEvent, KeyUpEvent, LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

/// 可被遥控器聚焦的弹出菜单按钮。
///
/// 原来的 PopupMenuButton 在 TV/投影仪上无法获得焦点，方向键选不到。
/// 这里把它换成 Focus + showMenu，左右键走控制条焦点链，OK 键弹出菜单。
class MenuBtn<T> extends StatefulWidget {
  final Widget child;
  final String? tooltip;
  final T? initialValue;
  final List<PopupMenuEntry<T>> Function(BuildContext context) itemBuilder;
  final ValueChanged<T>? onSelected;
  final VoidCallback? onCanceled;

  const MenuBtn({
    super.key,
    required this.child,
    required this.itemBuilder,
    this.tooltip,
    this.initialValue,
    this.onSelected,
    this.onCanceled,
  });

  @override
  State<MenuBtn<T>> createState() => _MenuBtnState<T>();
}

class _MenuBtnState<T> extends State<MenuBtn<T>> {
  late final FocusNode _node = FocusNode(debugLabel: 'MenuBtn');
  BarFocusRegistry? _registry;
  bool _focused = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final registry = BarFocusScope.maybeOf(context);
    if (registry != null && registry != _registry) {
      _registry?.unregister(_node);
      _registry = registry;
      registry.register(_node);
    }
  }

  @override
  void dispose() {
    _registry?.unregister(_node);
    _node.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (_registry == null) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft) {
      if (event is KeyDownEvent) _registry?.movePrev(_node);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      if (event is KeyDownEvent) _registry?.moveNext(_node);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.gameButtonA) {
      // 控制条已收起：把 OK 交还原播放页（继续播放/暂停）
      if (_registry?.visible == false) return KeyEventResult.ignored;
      if (event is KeyDownEvent) {
        feedBack();
        _open();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _open() async {
    final box = context.findRenderObject() as RenderBox?;
    final overlay =
        Navigator.of(context, rootNavigator: true).overlay?.context
                .findRenderObject()
            as RenderBox?;
    if (box == null || overlay == null) return;
    final offset = box.localToGlobal(Offset.zero, ancestor: overlay);
    final selected = await showMenu<T>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(offset.dx, offset.dy, box.size.width, box.size.height),
        Offset.zero & overlay.size,
      ),
      color: Colors.black.withValues(alpha: 0.8),
      initialValue: widget.initialValue,
      items: widget.itemBuilder(context),
    );
    if (selected != null) {
      widget.onSelected?.call(selected);
    } else {
      widget.onCanceled?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    // 每帧按当前渲染顺序刷新焦点链表，隐藏的按钮会在读取时被过滤掉
    _registry?.register(_node);
    Widget child = GestureDetector(
      onTap: _open,
      behavior: HitTestBehavior.opaque,
      child: widget.child,
    );

    child = Focus(
      focusNode: _node,
      onKeyEvent: _onKey,
      onFocusChange: (value) {
        if (_focused != value) {
          setState(() => _focused = value);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        decoration: BoxDecoration(
          color: _focused ? const Color(0x993D7BFF) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: child,
      ),
    );

    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: child);
    }
    return child;
  }
}