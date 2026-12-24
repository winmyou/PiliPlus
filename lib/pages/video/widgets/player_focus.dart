import 'dart:async';
import 'dart:io' show exit, Platform;
import 'dart:math' as math;

import 'package:PiliPlus/pages/common/common_intro_controller.dart';
import 'package:PiliPlus/pages/video/controller.dart';
import 'package:PiliPlus/pages/video/introduction/ugc/controller.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:collection/collection.dart';
import 'package:flutter/services.dart'
    show KeyDownEvent, KeyUpEvent, LogicalKeyboardKey, HardwareKeyboard;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

/// 遥控器功能菜单状态（单播放页场景，文件级即可）
final RxInt _remoteMenuIndex = 0.obs;
final RxBool _remoteMenuOpen = false.obs;
Timer? _okTimer;
DateTime? _lastOkTime;
const List<String> _remoteMenuItems = ['倍速', '字幕', '全屏'];

/// 播放页外层按键焦点（控制条收起后交还给它）
final FocusNode _pageFocusNode = FocusNode(debugLabel: 'PlayerPage');

class PlayerFocus extends StatelessWidget {
  const PlayerFocus({
    super.key,
    required this.child,
    required this.plPlayerController,
    this.introController,
    this.videoDetailController,
    required this.onSendDanmaku,
    this.canPlay,
    this.onSkipSegment,
    this.onRefresh,
  });

  final Widget child;
  final PlPlayerController plPlayerController;
  final CommonIntroController? introController;
  final VideoDetailController? videoDetailController;
  final VoidCallback onSendDanmaku;
  final ValueGetter<bool>? canPlay;
  final ValueGetter<bool>? onSkipSegment;
  final VoidCallback? onRefresh;

  static bool _shouldHandle(LogicalKeyboardKey logicalKey) {
    return logicalKey == LogicalKeyboardKey.tab ||
        logicalKey == LogicalKeyboardKey.arrowLeft ||
        logicalKey == LogicalKeyboardKey.arrowRight ||
        logicalKey == LogicalKeyboardKey.arrowUp ||
        logicalKey == LogicalKeyboardKey.arrowDown;
  }

  @override
  Widget build(BuildContext context) {
    plPlayerController.barFocus.returnNode = _pageFocusNode;
    return Focus(
      focusNode: _pageFocusNode,
      autofocus: true,
      onKeyEvent: (node, event) {
        final handled = _handleKey(context, event);
        if (handled || _shouldHandle(event.logicalKey)) {
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          child,
          Obx(() {
            if (!_remoteMenuOpen.value) {
              return const SizedBox.shrink();
            }
            return Positioned(
              right: 24,
              top: 56,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF3D7BFF)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(_remoteMenuItems.length, (i) {
                    final selected = _remoteMenuIndex.value == i;
                    return Container(
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0x993D7BFF)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        _remoteMenuItems[i],
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: selected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    );
                  }),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  bool get isFullScreen => plPlayerController.isFullScreen.value;
  bool get hasPlayer => plPlayerController.videoPlayerController != null;

  void _setVolume({required bool isIncrease}) {
    final volume = isIncrease
        ? math.min(
            plPlayerController.maxVolume,
            plPlayerController.volume.value + 0.05,
          )
        : math.max(0.0, plPlayerController.volume.value - 0.05);
    plPlayerController.setVolume(volume);
  }

  /// 非 1 倍速时按一次回到 1 倍；已在 1 倍时升一档
  void _cyclePlaybackSpeed() {
    final speed = plPlayerController.playbackSpeed;
    final list = plPlayerController.speedList;
    final double next;
    if ((speed - 1.0).abs() > 0.001) {
      next = 1.0;
    } else {
      next = list.firstWhere((e) => e > 1.001, orElse: () => 1.0);
    }
    if ((next - speed).abs() < 0.001) {
      return;
    }
    plPlayerController.setPlaybackSpeed(next);
    SmartDialog.showToast('${next}x播放');
  }

  void _execRemoteMenu() {
    switch (_remoteMenuIndex.value) {
      case 0:
        _cyclePlaybackSpeed();
        break;
      case 1:
        _toggleSubtitle();
        break;
      case 2:
        plPlayerController.triggerFullScreen(
          status: !plPlayerController.isFullScreen.value,
        );
        break;
    }
    _remoteMenuOpen.value = false;
  }

  void _toggleSubtitle() {
    final c = videoDetailController;
    if (c == null) {
      return;
    }
    final list = c.subtitles;
    if (list.isEmpty) {
      SmartDialog.showToast('本视频无字幕');
      return;
    }
    final cur = c.vttSubtitlesIndex.value;
    final next = cur < 1
        ? 1
        : (cur >= list.length ? 0 : cur + 1);
    c.setSubtitle(next);
    SmartDialog.showToast(
      next == 0 ? '字幕已关闭' : '字幕：${list[next - 1].lan}',
    );
  }

  void _stepPlaybackSpeed({required bool isIncrease}) {
    final speed = plPlayerController.playbackSpeed;
    final speedList = plPlayerController.speedList;
    final newSpeed = isIncrease
        ? speedList.where((e) => e > speed).minOrNull
        : speedList.where((e) => e < speed).maxOrNull;
    if (newSpeed != null) {
      plPlayerController.setPlaybackSpeed(newSpeed);
    }
    SmartDialog.showToast('${newSpeed ?? speed}x播放');
  }

  void _updateVolume(KeyEvent event, {required bool isIncrease}) {
    if (event is KeyDownEvent) {
      if (hasPlayer) {
        _setVolume(isIncrease: isIncrease);
        plPlayerController
          ..longPressTimer?.cancel()
          ..longPressTimer = Timer.periodic(
            const Duration(milliseconds: 150),
            (_) => _setVolume(isIncrease: isIncrease),
          );
      }
    } else if (event is KeyUpEvent) {
      plPlayerController.cancelLongPressTimer();
    }
  }

  bool _handleKey(BuildContext context, KeyEvent event) {
    final key = event.logicalKey;

    // 遥控器播放/暂停键：切换播放状态
    if (key == LogicalKeyboardKey.mediaPlayPause ||
        key == LogicalKeyboardKey.mediaPlay ||
        key == LogicalKeyboardKey.mediaPause) {
      if (event is KeyDownEvent && hasPlayer) {
        plPlayerController.onDoubleTapCenter();
      }
      return true;
    }

    // 遥控功能菜单已打开：上下选择、OK 执行、左键关闭
    if (_remoteMenuOpen.value) {
      if (event is KeyDownEvent) {
        if (key == LogicalKeyboardKey.arrowUp) {
          _remoteMenuIndex.value =
              (_remoteMenuIndex.value - 1 + _remoteMenuItems.length) %
              _remoteMenuItems.length;
        } else if (key == LogicalKeyboardKey.arrowDown) {
          _remoteMenuIndex.value =
              (_remoteMenuIndex.value + 1) % _remoteMenuItems.length;
        } else if (key == LogicalKeyboardKey.arrowLeft ||
            key == LogicalKeyboardKey.escape) {
          _remoteMenuOpen.value = false;
        } else if (key == LogicalKeyboardKey.select ||
            key == LogicalKeyboardKey.enter) {
          _execRemoteMenu();
        }
      }
      return true;
    }

    // 遥控器 OK 键：单击唤出控制条并选中第一个按钮；双击打开遥控菜单
    if (key == LogicalKeyboardKey.select || key == LogicalKeyboardKey.enter) {
      if (event is KeyDownEvent) {
        final now = DateTime.now();
        final isDouble =
            _lastOkTime != null &&
            now.difference(_lastOkTime!).inMilliseconds < 350;
        _lastOkTime = now;
        if (isDouble) {
          _okTimer?.cancel();
          _okTimer = null;
          // 菜单接管按键，先收起控制条并把焦点交还外层
          plPlayerController.controls = false;
          plPlayerController.barFocus.release();
          _remoteMenuIndex.value = 0;
          _remoteMenuOpen.value = true;
          return true;
        }
        // 单击：暂停/继续播放，同时唤出控制条，焦点落到第一个按钮（播放/暂停）
        if (hasPlayer) {
          plPlayerController.onDoubleTapCenter();
        }
        plPlayerController.controls = true;
        plPlayerController.barFocus.focusFirst();
      } else if (event is KeyUpEvent) {
        _okTimer?.cancel();
        _okTimer = null;
      }
      return true;
    }

    // 控制条展开时：音量上 / 返回键收起控制条，左右键在按钮间移动
    if (plPlayerController.showControls.value) {
      if (key == LogicalKeyboardKey.arrowUp ||
          key == LogicalKeyboardKey.escape ||
          key == LogicalKeyboardKey.goBack) {
        if (event is KeyDownEvent) {
          plPlayerController.controls = false;
          plPlayerController.barFocus.release();
        }
        return true;
      }
      if (key == LogicalKeyboardKey.arrowLeft ||
          key == LogicalKeyboardKey.arrowRight) {
        if (event is KeyDownEvent) {
          if (key == LogicalKeyboardKey.arrowLeft) {
            plPlayerController.barFocus.movePrev(
              FocusManager.instance.primaryFocus,
            );
          } else {
            plPlayerController.barFocus.moveNext(
              FocusManager.instance.primaryFocus,
            );
          }
        }
        return true;
      }
    }

    final isKeyQ = key == LogicalKeyboardKey.keyQ;
    if (isKeyQ || key == LogicalKeyboardKey.keyR) {
      if (HardwareKeyboard.instance.isMetaPressed) {
        if (isKeyQ && Platform.isMacOS) {
          exit(0);
        }
        return true;
      }
      if (event is KeyDownEvent) {
        if (plPlayerController.isLive) {
          onRefresh?.call();
        } else {
          introController!.onStartTriple();
        }
      } else if (event is KeyUpEvent && !plPlayerController.isLive) {
        introController!.onCancelTriple(isKeyQ);
      }
      return true;
    } else if (event is KeyDownEvent) {
      if (introController?.isTripling ?? false) {
        introController!.onCancelTriple();
      }
    }

    final isArrowUp = key == LogicalKeyboardKey.arrowUp;
    if (isArrowUp || key == LogicalKeyboardKey.arrowDown) {
      _updateVolume(event, isIncrease: isArrowUp);
      return true;
    }

    if (key == .arrowLeft) {
      if (!plPlayerController.isLive) {
        if (event is KeyDownEvent) {
          if (hasPlayer) {
            plPlayerController
              ..hidePreviewIfNeeded()
              ..seekPosition.value = plPlayerController.position.value
              ..longPressTimer?.cancel()
              ..longPressTimer = Timer.periodic(
                const Duration(milliseconds: 200),
                plPlayerController.multiBackwardStart,
              );
          }
        } else if (event is KeyUpEvent) {
          plPlayerController.cancelLongPressTimer();
          if (hasPlayer) {
            plPlayerController.multiBackwardEnd();
          }
        }
      }
      return true;
    }

    if (key == LogicalKeyboardKey.arrowRight) {
      if (!plPlayerController.isLive) {
        if (event is KeyDownEvent) {
          if (hasPlayer && !plPlayerController.longPressStatus.value) {
            plPlayerController
              ..longPressTimer?.cancel()
              ..longPressTimer = Timer(
                const Duration(milliseconds: 200),
                () => plPlayerController
                  ..cancelLongPressTimer()
                  ..setLongPressStatus(true),
              );
          }
        } else if (event is KeyUpEvent) {
          plPlayerController.cancelLongPressTimer();
          if (hasPlayer) {
            if (plPlayerController.longPressStatus.value) {
              plPlayerController.setLongPressStatus(false);
            } else {
              plPlayerController.onForward(
                plPlayerController.fastForBackwardDuration,
              );
            }
          }
        }
      }
      return true;
    }

    if (event is KeyDownEvent) {
      switch (key) {
        case LogicalKeyboardKey.space:
          if (plPlayerController.isLive || canPlay!()) {
            if (hasPlayer) {
              plPlayerController.onDoubleTapCenter();
            }
          }
          return true;

        case LogicalKeyboardKey.keyF:
          final isFullScreen = this.isFullScreen;
          if (isFullScreen && plPlayerController.controlsLock.value) {
            plPlayerController
              ..controlsLock.value = false
              ..showControls.value = false;
          }
          plPlayerController.triggerFullScreen(
            status: !isFullScreen,
            inAppFullScreen: HardwareKeyboard.instance.isShiftPressed,
          );
          return true;

        case LogicalKeyboardKey.keyD:
          final newVal = !plPlayerController.enableShowDanmakuAdaptive.value;
          plPlayerController.enableShowDanmakuAdaptive.value = newVal;
          if (!plPlayerController.tempPlayerConf) {
            GStorage.setting.put(
              plPlayerController.isLive
                  ? SettingBoxKey.enableShowLiveDanmaku
                  : SettingBoxKey.enableShowDanmaku,
              newVal,
            );
          }
          return true;

        case LogicalKeyboardKey.keyP:
          if (PlatformUtils.isDesktop && hasPlayer && !isFullScreen) {
            plPlayerController
              ..toggleDesktopPip()
              ..controlsLock.value = false
              ..showControls.value = false;
          }
          return true;

        case LogicalKeyboardKey.keyM:
          if (hasPlayer) {
            final isMuted = !plPlayerController.isMuted;
            plPlayerController.setVolumeCapped(
              plPlayerController.videoPlayerController,
              isMuted ? 0 : plPlayerController.volume.value,
            );
            plPlayerController.isMuted = isMuted;
            SmartDialog.showToast('${isMuted ? '' : '取消'}静音');
          }
          return true;

        case LogicalKeyboardKey.keyS:
          if (hasPlayer && (isFullScreen || plPlayerController.isDesktopPip)) {
            plPlayerController.takeScreenshot();
          }
          return true;

        case LogicalKeyboardKey.keyL:
          if (isFullScreen || plPlayerController.isDesktopPip) {
            plPlayerController.onLockControl(
              !plPlayerController.controlsLock.value,
            );
          }
          return true;

        case LogicalKeyboardKey.enter:
          if (onSkipSegment?.call() ?? false) {
            return true;
          }
          onSendDanmaku();
          return true;
      }

      if (!plPlayerController.isLive) {
        final isDigit1 = key == LogicalKeyboardKey.digit1;
        if (isDigit1 || key == LogicalKeyboardKey.digit2) {
          if (HardwareKeyboard.instance.isShiftPressed && hasPlayer) {
            final speed = isDigit1 ? 1.0 : 2.0;
            if (speed != plPlayerController.playbackSpeed) {
              plPlayerController.setPlaybackSpeed(speed);
            }
            SmartDialog.showToast('${speed}x播放');
          }
          return true;
        }

        switch (key) {
          case LogicalKeyboardKey.keyW:
            if (HardwareKeyboard.instance.isMetaPressed) {
              return true;
            }
            introController?.actionCoinVideo();
            return true;

          case LogicalKeyboardKey.keyE:
            introController?.actionFavVideo(isQuick: true);
            return true;

          case LogicalKeyboardKey.keyT || LogicalKeyboardKey.keyV:
            introController?.viewLater();
            return true;

          case LogicalKeyboardKey.keyG:
            if (introController case final UgcIntroController ugcCtr) {
              ugcCtr.actionRelationMod(context);
            }
            return true;

          case LogicalKeyboardKey.bracketLeft:
            if (introController case final introController?) {
              if (!introController.prevPlay()) {
                SmartDialog.showToast('已经是第一集了');
              }
            }
            return true;

          case LogicalKeyboardKey.bracketRight:
            if (introController case final introController?) {
              if (!introController.nextPlay()) {
                SmartDialog.showToast('已经是最后一集了');
              }
            }
            return true;

          case LogicalKeyboardKey.comma || LogicalKeyboardKey.period:
            if (hasPlayer && !plPlayerController.longPressStatus.value) {
              _stepPlaybackSpeed(isIncrease: key == LogicalKeyboardKey.period);
            }
            return true;
        }
      }
    }

    return false;
  }
}
