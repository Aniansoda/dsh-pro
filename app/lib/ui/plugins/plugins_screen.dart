import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../plugins/native/native_state.dart';
import '../../runtime/runtime_state.dart';
import '../../share_code/guest_fs.dart';
import '../../state/android_features.dart';
import '../../state/hosts_state.dart';
import '../../state/plugins/github_plugin_install.dart';
import '../../state/plugins/local_plugin_archive.dart';
import '../../state/plugins_state.dart';
import '../common/app_dialog.dart';
import '../common/ask_ai.dart';
import '../common/brief_notice.dart';
import '../common/segmented_pill.dart';
import '../features/feature_kit.dart';
import '../shell/page_frame.dart';
import '../theme/app_icons.dart';
import 'installed_tab.dart';
import 'market_disclaimer.dart';
import 'market_tab.dart';
import 'plugin_actions.dart';

enum PluginsTab { installed, market }

/// 插件: what is installed on the active host (switch, remove) and the
/// market (dshfind's format-1 index) to install from.
///
/// Installs go to the host picked in the host switcher, into the `web`
/// profile its `dsh web` runs with. Over the relay only switching works;
/// installs show the command to run on that computer.
class PluginsScreen extends ConsumerStatefulWidget {
  const PluginsScreen({super.key, this.initialTab = PluginsTab.installed});

  final PluginsTab initialTab;

  @override
  ConsumerState<PluginsScreen> createState() => _PluginsScreenState();
}

class _PluginsScreenState extends ConsumerState<PluginsScreen> {
  PluginsTab _tab = PluginsTab.installed;
  bool _refreshing = false;
  bool _importing = false;
  bool _fromGitHub = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialTab == PluginsTab.market) {
      if (ref.read(marketDisclaimerProvider).value == true) {
        _tab = PluginsTab.market;
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_selectTab(PluginsTab.market));
        });
      }
    }
    // A list read earlier (the chat page keeps it) may miss what was added
    // since, in the terminal or by the agent: read it again, quietly.
    if (ref.read(installedPluginsProvider).hasValue) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        rereadNativeContributions(ref);
        unawaited(ref.read(installedPluginsProvider.notifier).refresh().catchError((Object _) {}));
      });
    }
  }

  Future<void> _selectTab(PluginsTab tab) async {
    if (tab == PluginsTab.market && ref.read(marketDisclaimerProvider).value != true) {
      if (!await ref.read(marketDisclaimerProvider.notifier).confirm(context)) return;
    }
    if (mounted && _tab != tab) setState(() => _tab = tab);
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    setState(() => _refreshing = true);
    try {
      // Installed entries use this catalogue for update and withdrawal notices.
      ref.invalidate(officialMarketProvider);
      if (_tab == PluginsTab.installed) {
        rereadNativeContributions(ref);
        await ref.read(installedPluginsProvider.notifier).refresh();
      } else {
        ref.invalidate(marketCatalogProvider);
        // The official sections show their own failure; a pull reports dshfind's.
        await ref.read(marketCatalogProvider.future);
      }
    } on Object catch (error) {
      final text = error is MarketFetchException ? error.message : describePluginError(error).message;
      messenger?.showSnackBar(SnackBar(content: Text(appL10n.pluginsRefreshFailure(text))));
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _importLocal(PluginHost host) async {
    if (_importing) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final mux = host.client.mux;
    final generation = mux.generation;
    final ready = mux.lastReadyGenerationNumber;
    final direct = ref.read(localRuntimeProvider).status.directEngineActive;
    bool currentHost() =>
        mounted &&
        identical(host, ref.read(pluginHostProvider)) &&
        mux.generation == generation &&
        mux.lastReadyGenerationNumber == ready &&
        ref.read(localRuntimeProvider).status.directEngineActive == direct;

    setState(() => _importing = true);
    LocalPluginArchive? archive;
    var keep = false;
    try {
      final file = (await FilePicker.pickFiles()).firstOrNull;
      if (file == null || !mounted) return;
      if (!currentHost()) {
        messenger?.showBriefNotice(l10n.pluginsOperationHostChanged);
        return;
      }
      final path = file.path;
      if (!file.name.toLowerCase().endsWith('.tgz')) throw LocalPluginArchiveProblem.invalid;
      final guest = await GuestFs.local();
      if (path == null || guest == null) throw const FileSystemException('Plugin archive unavailable');
      final staged = await LocalPluginArchive.stage(File(path), guest);
      archive = staged;
      if (!mounted) return;
      if (!currentHost()) {
        messenger?.showBriefNotice(l10n.pluginsOperationHostChanged);
        return;
      }
      final confirmed = await showAppDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(l10n.pluginsImportLocal),
          scrollable: true,
          content: Text(l10n.pluginsImportLocalConfirm(staged.name, staged.version)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(l10n.commonCancel)),
            FilledButton(onPressed: () => Navigator.pop(dialog, true), child: Text(l10n.commonInstall)),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      if (!currentHost()) {
        messenger?.showBriefNotice(l10n.pluginsOperationHostChanged);
        return;
      }
      final spec = staged.specFor(direct: direct);
      final job = await runPluginInstall(
        context,
        PluginInstallRequest(name: staged.name, spec: spec, localArchive: true),
      );
      keep =
          job.request.spec == spec &&
          (job.result?.succeeded == true ||
              job.result?.bundle != null ||
              job.failure?.canApproveBuilds == true ||
              job.failure?.kind == PluginFailureKind.resultUnknown);
    } on Object catch (error) {
      if (mounted) {
        messenger?.showBriefNotice(switch (error) {
          LocalPluginArchiveProblem.invalid => l10n.pluginsImportLocalInvalid,
          LocalPluginArchiveProblem.tooLarge => l10n.pluginsImportLocalTooLarge,
          _ => l10n.pluginsImportLocalReadFailed,
        });
      }
    } finally {
      try {
        if (!keep) await archive?.discard();
      } on FileSystemException {
        messenger?.showBriefNotice(l10n.pluginsImportLocalReadFailed);
      } finally {
        if (mounted) setState(() => _importing = false);
      }
    }
  }

  /// 从 GitHub 地址安装: download the repository, pack the one directory that
  /// declares a `dsh.bundle`, then run the ordinary local-archive install. The
  /// host never learns where the tarball came from, so there is exactly one
  /// install path to trust.
  Future<void> _installFromGitHub(PluginHost host) async {
    if (_fromGitHub) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final address = await showAppDialog<String>(
      context: context,
      builder: (dialog) {
        final controller = TextEditingController();
        return AlertDialog(
          title: Text(l10n.pluginsGithubTitle),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(labelText: l10n.pluginsGithubField, hintText: 'https://github.com/OWNER/REPO'),
                onSubmitted: (value) => Navigator.pop(dialog, value),
              ),
              const SizedBox(height: 12),
              Text(l10n.pluginsGithubHint, style: Theme.of(dialog).textTheme.bodySmall),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog), child: Text(l10n.commonCancel)),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, controller.text),
              child: Text(l10n.pluginsGithubInstallAction),
            ),
          ],
        );
      },
    );
    if (address == null || address.trim().isEmpty || !mounted) return;

    final parsed = parseGitHubPluginRef(address);
    if (parsed == null) {
      messenger?.showBriefNotice(l10n.pluginsGithubInvalidUrl);
      return;
    }

    final mux = host.client.mux;
    final generation = mux.generation;
    final ready = mux.lastReadyGenerationNumber;
    final direct = ref.read(localRuntimeProvider).status.directEngineActive;
    bool currentHost() =>
        mounted &&
        identical(host, ref.read(pluginHostProvider)) &&
        mux.generation == generation &&
        mux.lastReadyGenerationNumber == ready &&
        ref.read(localRuntimeProvider).status.directEngineActive == direct;

    setState(() => _fromGitHub = true);
    Directory? work;
    LocalPluginArchive? archive;
    var keep = false;
    try {
      final source = await downloadGitHubPlugin(parsed);
      work = source.parent;
      if (!mounted) return;
      final packed = File('${work.path}/package.tgz');
      final manifest = await packGitHubPlugin(source.path, packed.path, subPath: parsed.subPath);
      if (!mounted) return;
      if (!currentHost()) {
        messenger?.showBriefNotice(l10n.pluginsOperationHostChanged);
        return;
      }
      final guest = await GuestFs.local();
      if (guest == null) throw const GitHubPluginException(GitHubPluginProblem.readFailed);
      final staged = await LocalPluginArchive.stage(packed, guest);
      archive = staged;
      if (!mounted) return;
      final confirmed = await showAppDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(l10n.pluginsGithubTitle),
          scrollable: true,
          content: Text(l10n.pluginsImportLocalConfirm(staged.name, staged.version)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(l10n.commonCancel)),
            FilledButton(onPressed: () => Navigator.pop(dialog, true), child: Text(l10n.commonInstall)),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      if (!currentHost()) {
        messenger?.showBriefNotice(l10n.pluginsOperationHostChanged);
        return;
      }
      final spec = staged.specFor(direct: direct);
      final job = await runPluginInstall(
        context,
        PluginInstallRequest(name: staged.name, spec: spec, localArchive: true, title: manifest.name),
      );
      keep =
          job.request.spec == spec &&
          (job.result?.succeeded == true ||
              job.result?.bundle != null ||
              job.failure?.canApproveBuilds == true ||
              job.failure?.kind == PluginFailureKind.resultUnknown);
    } on GitHubPluginException catch (error) {
      if (mounted) {
        messenger?.showBriefNotice(switch (error.problem) {
          GitHubPluginProblem.invalidUrl => l10n.pluginsGithubInvalidUrl,
          GitHubPluginProblem.notFound => l10n.pluginsGithubNotFound,
          GitHubPluginProblem.network => l10n.pluginsGithubNetwork,
          GitHubPluginProblem.noPlugin => l10n.pluginsGithubNoPlugin,
          GitHubPluginProblem.tooLarge => l10n.pluginsGithubTooLarge,
          GitHubPluginProblem.readFailed => l10n.pluginsGithubReadFailed,
        });
      }
    } on Object catch (error) {
      if (mounted) {
        messenger?.showBriefNotice(switch (error) {
          LocalPluginArchiveProblem.invalid => l10n.pluginsImportLocalInvalid,
          LocalPluginArchiveProblem.tooLarge => l10n.pluginsImportLocalTooLarge,
          _ => l10n.pluginsImportLocalReadFailed,
        });
      }
    } finally {
      try {
        if (!keep) await archive?.discard();
      } on FileSystemException {
        messenger?.showBriefNotice(l10n.pluginsImportLocalReadFailed);
      } finally {
        if (work != null) {
          try {
            await work.delete(recursive: true);
          } on FileSystemException {
            // The OS clears the temp directory.
          }
        }
        if (mounted) setState(() => _fromGitHub = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final host = ref.watch(pluginHostProvider);
    // Engine plugins changed (contributions say so): the list follows.
    ref.listen(nativePluginsSyncProvider, (_, _) {});
    final scroll = ScrollConfiguration.of(context);
    // Pull down to read again, however short the list.
    return ScrollConfiguration(
      behavior: scroll.copyWith(physics: AlwaysScrollableScrollPhysics(parent: scroll.getScrollPhysics(context))),
      child: RefreshIndicator(
        onRefresh: _refresh,
        edgeOffset: MediaQuery.paddingOf(context).top + 56,
        child: _page(context, l10n, host),
      ),
    );
  }

  Widget _page(BuildContext context, L10n l10n, PluginHost? host) {
    final importHost =
        _tab == PluginsTab.installed &&
            ref.watch(operatingSystemProvider) == 'android' &&
            (host?.isLocal ?? false) &&
            (host?.canInstall ?? false)
        ? host
        : null;
    return AppPage(
      title: l10n.pluginsTitle,
      subtitle: Text(_subtitle(host)),
      actions: [
        const AskAiButton(AskAiTopic.plugins),
        GlassIconButton(
          icon: AppIcons.refresh,
          tooltip: l10n.pluginsRefresh,
          onPressed: _refreshing ? null : () => unawaited(_refresh()),
        ),
      ],
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SegmentedPill<PluginsTab>(
              segments: [
                PillSegment(PluginsTab.installed, l10n.commonInstalled),
                PillSegment(PluginsTab.market, l10n.pluginsMarketTitle),
              ],
              selected: _tab,
              onChanged: (t) => unawaited(_selectTab(t)),
            ),
          ),
        ),
        if (importHost != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 16, 8),
              child: Wrap(
                spacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: _importing || _fromGitHub ? null : () => unawaited(_importLocal(importHost)),
                    icon: const Icon(AppIcons.folderOpen, size: 18),
                    label: Text(_importing ? l10n.pluginsInstalling : l10n.pluginsImportLocal),
                  ),
                  TextButton.icon(
                    key: const ValueKey('plugins-install-from-github'),
                    onPressed: _importing || _fromGitHub ? null : () => unawaited(_installFromGitHub(importHost)),
                    icon: const Icon(AppIcons.download, size: 18),
                    label: Text(_fromGitHub ? l10n.pluginsGithubProgress : l10n.pluginsInstallFromGithub),
                  ),
                ],
              ),
            ),
          ),
        switch (_tab) {
          PluginsTab.installed when host == null && ref.watch(pluginListViewProvider).value == null =>
            const SliverToBoxAdapter(child: _NotConnected()),
          PluginsTab.installed => InstalledPluginsSliver(onBrowse: () => unawaited(_selectTab(PluginsTab.market))),
          PluginsTab.market => const MarketSliver(),
        },
      ],
    );
  }

  static String _subtitle(PluginHost? host) {
    if (host == null) return appL10n.pluginsConnectToManage;
    if (host.safeMode) return appL10n.pluginsSafeModeOperationsBlocked;
    if (host.installRefused) return appL10n.marketInstallRefused;
    if (!host.canInstall) return appL10n.pluginsRelayToggleOnly(host.label);
    return host.kind == HostKind.local ? appL10n.pluginsInstallThisPhone : appL10n.pluginsInstallHost(host.label);
  }
}

class _NotConnected extends StatelessWidget {
  const _NotConnected();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return EmptyView(
      icon: AppIcons.disconnected,
      title: l10n.commonEngineUnreachable,
      message: l10n.pluginsOfflineDescription,
      padding: EdgeInsets.fromLTRB(32, 24, 32, 8),
    );
  }
}

/// A failure with one retry, shared by both tabs.
class PluginsErrorCard extends StatelessWidget {
  const PluginsErrorCard({super.key, required this.title, required this.message, required this.onRetry});

  final String title;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return EmptyView(
      icon: AppIcons.error,
      title: title,
      message: message,
      actionLabel: l10n.commonRetry,
      onAction: onRetry,
      padding: const EdgeInsets.fromLTRB(32, 24, 32, 8),
    );
  }
}

/// Loading: a small quiet ring with one line.
class PluginsLoading extends StatelessWidget {
  const PluginsLoading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => QuietSpinner(label: text);
}
