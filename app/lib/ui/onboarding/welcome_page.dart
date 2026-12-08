import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../state/app_info.dart';
import '../common/fade_in.dart';
import '../fx/glass_companion.dart';
import '../theme/theme.dart';
import 'onboarding_scaffold.dart';
import 'usage_notice_row.dart';

/// First screen on a fresh install, redrawn as a page of iOS: 阿念's glass
/// avatar, one 34pt sentence, a full-width system-blue button, the anonymous
/// statistics line right above it, and the slogan at the very bottom.
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key, required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = DshColors.of(context);
    // 逐页重画（iOS 原生版）：不是一张海报，而是一页 iOS 的首次启动——
    // 上方是「阿念」的玻璃头像，中间一行 34pt 的粗体短句，下方一个满宽、
    // 12 圆角、系统蓝的按钮，匿名统计紧贴按钮上方，标语退到最底下。
    return OnboardingScaffold(
      children: [
        const Spacer(flex: 4),
        FadeSlideIn(
          child: Center(
            child: AnimatedOpacity(
              opacity: 1,
              duration: AppMotion.of(context, AppMotion.slow),
              child: const GlassCompanionAvatar(size: 104, live: true),
            ),
          ),
        ),
        const SizedBox(height: 28),
        FadeSlideIn(
          delay: const Duration(milliseconds: 120),
          child: Text(
            AppInfo.wordmark,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: 15,
              letterSpacing: 3,
              fontWeight: FontWeight.w500,
              color: colors.textTertiary,
            ),
          ),
        ),
        const SizedBox(height: 12),
        FadeSlideIn(
          delay: const Duration(milliseconds: 180),
          child: Text(
            l10n.shellWelcomeMessage,
            textAlign: TextAlign.center,
            style: theme.textTheme.displaySmall?.copyWith(
              fontSize: 34,
              height: 1.18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
            ),
          ),
        ),
        const Spacer(flex: 5),
        const FadeSlideIn(delay: Duration(milliseconds: 240), child: UsageNoticeRow()),
        const SizedBox(height: 12),
        FadeSlideIn(
          delay: const Duration(milliseconds: 300),
          child: SizedBox(
            height: 50,
            child: FilledButton(
              key: const ValueKey('welcome-start'),
              style: FilledButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                textStyle: theme.textTheme.titleMedium?.copyWith(fontSize: 17, fontWeight: FontWeight.w600),
              ),
              onPressed: onStart,
              child: Text(l10n.shellGetStarted),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          AppInfo.slogan,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(color: colors.textTertiary),
        ),
      ],
    );
  }
}
