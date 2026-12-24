import 'package:PiliPlus/plugin/pl_player/widgets/bar_focus.dart';
import 'package:PiliPlus/utils/feed_back.dart';
import 'package:flutter/services.dart'
    show KeyDownEvent, KeyUpEvent, LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

class ComBtn extends StatefulWidget {
  final Widget icon;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onSecondaryTap;
  final double width;
  final double height;
  final String? tooltip;

  const ComBtn({
    super.key,
    required this.icon,
    this.onTap,
    this.onLongPress,
    this.onSecondaryTap,
    this.width = 34,
    this.height = 34,
    this.tooltip,
  });

  @override
  State<ComBtn> createState() => _ComBtnState();
}

class _ComBtnState extends State<ComBtn> {
  late final FocusNode _node = FocusNode(debugLabel: 'ComBtn');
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
    // 不在控制条场景（无注册表）时不影响其它页面的按键行为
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
        widget.onTap?.call();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    // 每帧按当前渲染顺序刷新焦点链表，隐藏的按钮会在读取时被过滤掉
    _registry?.register(_node);
    Widget child = SizedBox(
      width: widget.width,
      height: widget.height,
      child: GestureDetector(
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        onSecondaryTap: widget.onSecondaryTap,
        behavior: HitTestBehavior.opaque,
        child: widget.icon,
      ),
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