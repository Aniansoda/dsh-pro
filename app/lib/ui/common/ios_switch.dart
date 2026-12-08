// iOS 开关:CupoidSwitch 的薄封装,让整个界面用系统那种"绿色/蓝色药丸"开关,
// 而不是 Material 的圆形滑块。
//
// 签名对齐 `Switch.adaptive` 的常用两参形式,所以调用点只需换名字:
//
//   IosSwitch(value: v, onChanged: f)   →   IosSwitch(value: v, onChanged: f)
//
// [activeColor] 不传时用主题的主色(默认主题是系统蓝);禁用态(In `onChanged`
// 为 null)自动降到 40% 不透明,和 iOS 一致。

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../common/ios_switch.dart';

class IosSwitch extends StatelessWidget {
  const IosSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
    this.trackColor,
    this.focusNode,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color? activeColor;
  final Color? trackColor;

  /// Kept for call sites that manage focus (plugin toggles).
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onChanged != null;
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: CupertinoSwitch(
        value: value,
        onChanged: onChanged,
        activeColor: activeColor ?? scheme.primary,
        trackColor: trackColor ?? scheme.outlineVariant,
        focusNode: focusNode,
      ),
    );
  }
}
