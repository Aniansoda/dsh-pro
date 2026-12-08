// 隐私与分享 —— 逐页重画（iOS 原生版）。
//
// 这一页回答一个问题：**有什么东西会离开这台手机**。所以排版照 iOS 的
// 分组列表来：每一组先一句"这一组会出去什么"，组内是具体开关，组下是一句
// 脚注说明代价；不需要解释的项不出现在这里。

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../state/credential_recovery.dart';
import '../../state/engine_settings_state.dart';
import '../engine_settings/namespace_copy.dart';
import '../engine_settings/schema_form.dart';
import '../phone/phone_control_screen.dart';
import '../share_code/profile_share_sheet.dart';
import '../share_hosted/hosted_links_tile.dart';
import '../shell/page_frame.dart';
import 'credential_recovery_dialog.dart';
import 'settings_widgets.dart';
import 'usage_stats_section.dart';

class PrivacyPage extends ConsumerWidget {
  const PrivacyPage({super.key});

  static const logNamespace = 'session-log-deepseek';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final engine = ref.watch(engineSettingsProvider).value;
    final credentialsUnreadable = ref.watch(credentialsUnreadableProvider).value ?? false;
    final hasLog = engine != null && engine.served(logNamespace);
    return AppPage.list(
      title: l10n.hubPrivacy,
      subtitle: Text(
        Localizations.localeOf(context).languageCode == 'zh'
            ? '这一页只讲一件事：有什么会离开这台手机。'
            : 'One question only: what leaves this phone.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      children: [
        // 1. 主动分享出去的东西：链接、配置。都在你按下"分享"之前不会动。
        SettingsSection(
          title: l10n.hubPrivacySharing,
          footer: Text(
            Localizations.localeOf(context).languageCode == 'zh'
                ? '分享链接与分享配置都由你主动按下"分享"才会创建，可以在这里随时删掉。'
                : 'Share links and shared profiles exist only once you press Share, and can be removed here at any time.',
          ),
          children: [
            const HostedLinksSettingsTile(icon: false),
            SettingsTile(
              icon: Icons.ios_share,
              spot: Spots.shareConfig,
              onTap: () => unawaited(showShareProfileSheet(context)),
            ),
          ],
        ),
        // 2. 匿名统计：只有功能计数，没有对话内容。
        const UsageStatsSection(),
        // 3. 本机识别：图片文字识别跑在手机上，不上传原图。
        SettingsSection(
          title: l10n.phoneLocalOcrTitle,
          footer: Text('${l10n.phoneLocalOcrDisclosure}\n\n${l10n.phoneLocalOcrDetails}'),
          children: [
            SettingsTile(
              icon: Icons.document_scanner_outlined,
              title: l10n.phoneLocalOcrTitle,
              onTap: () => unawaited(
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(builder: (_) => const PhoneControlScreen()),
                ),
              ),
            ),
          ],
        ),
        // 4. 引擎侧：对话日志上传到 DeepSeek（宿主支持时才出现）。
        if (hasLog)
          ...schemaFormGroups([
            SchemaFormSection(
              title: l10n.engineGeneralData,
              fields: [
                SchemaFieldSpec(logNamespace, const ['enabled'], copy: copyOf(logNamespace, const ['enabled'])),
              ],
            ),
          ], settings: engine),
        // 5. 鸿蒙上读不到已保存的凭据时，给一条清除的出路（不占日常位置）。
        if (credentialsUnreadable)
          SettingsSection(
            title: l10n.harmonyCredentialsSection,
            footer: Text(l10n.harmonyCredentialsUnreadable),
            children: [
              SettingsTile(
                icon: Icons.key_off_outlined,
                title: l10n.harmonyCredentialsClear,
                danger: true,
                onTap: () => unawaited(confirmCredentialRecovery(context, ref)),
              ),
            ],
          ),
      ],
    );
  }
}
