import 'dart:async';

import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/plugin/pl_player/widgets/bar_focus.dart';
import 'package:flutter/services.dart'
    show KeyDownEvent, KeyUpEvent, LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

class PlayOrPauseButton extends StatefulWidget {
  final PlPlayerController plPlayerController;

  const PlayOrPauseButton({
    super.key,
    required this.plPlayerController,
  });

  @override
  PlayOrPauseButtonState createState() => PlayOrPauseButtonState();
}

class PlayOrPauseButtonState extends State<PlayOrPauseButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller;
  late final StreamSubscription<bool> subscription;
  late Player player;

  @override
  void initState() {
    super.initState();
    player = widget.plPlayerController.videoPlayerController!;
    controller = AnimationController(
      vsync: this,
      value: player.state.playing ? 1 : 0,
      duration: const Duration(milliseconds: 200),
    );
    subscription = player.stream.playing.listen((playing) {
      if (playing) {
        controller.forward();
      } else {
        controller.reverse();
      }
    });
  }

  final FocusNode _node = FocusNode(debugLabel: 'PlayOrPause');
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
    subscription.cancel();
    controller.dispose();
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
      if (event is KeyDownEvent) {
        widget.plPlayerController.onDoubleTapCenter();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    // 每帧按当前渲染顺序刷新焦点链表，隐藏的按钮会在读取时被过滤掉
    _registry?.register(_node);
    return Focus(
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
        child: SizedBox(
          width: 42,
          height: 34,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.plPlayerController.onDoubleTapCenter,
            child: Center(
              child: AnimatedIcon(
                semanticLabel: player.state.playing ? '暂停' : '播放',
                progress: controller,
                icon: AnimatedIcons.play_pause,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
