# dsh-pro 逐页重画清单

每一行是一个页面/弹层文件。`[x]` 表示已按 `design-language.md` 的 iOS 原生规范重画排版，
`[ ]` 表示仍是旧结构（可能已经自动套上 iOS 主题与发丝分割线，但排版没有重写）。

合计 246 个文件。

## access
- [ ] `access/access_pick_page.dart` — AccessPickPage
- [ ] `access/access_summary_page.dart` — AccessSummaryPage
- [ ] `access/phone_mode_sheet.dart` — PhoneModeSheet
- [ ] `access/system_access_route.dart` — AccessItemPage

## account
- [ ] `account/account_page.dart` — AccountPage

## agents
- [ ] `agents/lineage_sheet.dart` — LineageSheet
- [ ] `agents/team_page.dart` — TeamPage

## bots
- [ ] `bots/bot_chat_page.dart` — BotChatPage
- [ ] `bots/bot_details_page.dart` — BotDetailsPage, BotRecordPage
- [ ] `bots/bot_sheets.dart` — _BotPickerSheet, _TextEditSheet
- [ ] `bots/bots_page.dart` — BotsPage
- [ ] `bots/new_bot_page.dart` — NewBotPage
- [ ] `bots/new_room_sheet.dart` — NewRoomSheet
- [ ] `bots/room_chat_page.dart` — RoomChatPage
- [ ] `bots/room_details_page.dart` — RoomDetailsPage
- [ ] `bots/room_relay_limit_sheet.dart` — RoomRelayLimitSheet
- [ ] `bots/working_folder_sheet.dart` — WorkingFolderSheet

## chat
- [ ] `chat/artifact_preview.dart` — ArtifactPreviewPage, ImageViewerPage, _FramePage, _PdfPage
- [ ] `chat/chat_screen.dart` — ChatScreen
- [ ] `chat/diff_page.dart` — ChangeDiffPage
- [ ] `chat/header_schedule.dart` — HeaderScheduleSheet, ScheduleTaskSheetPage
- [ ] `chat/model_sheet.dart` — _ModelSheet
- [ ] `chat/new_chat_options.dart` — _ChoiceSheet
- [ ] `chat/output_page.dart` — OutputPage
- [ ] `chat/step_detail_page.dart` — StepDetailPage
- [ ] `chat/trajectory_sheet.dart` — TrajectorySheet
- [ ] `chat/usage_sheet.dart` — UsageSheet

## chat/dock
- [ ] `chat/dock/goal_sheet.dart` — GoalSheet

## chat/media
- [ ] `chat/media/generate_sheet.dart` — GenerateSheet, _ModelPage
- [ ] `chat/media/media_video_viewer.dart` — MediaVideoViewerPage
- [ ] `chat/media/media_viewer.dart` — MediaViewerPage, _PicturePage

## chat/render
- [ ] `chat/render/mermaid_preview.dart` — MermaidPreviewPage

## chat/widgets
- [ ] `chat/widgets/message_menu.dart` — MenuSheet, _SelectTextSheet
- [ ] `chat/widgets/plus_panel.dart` — SessionPermissionPage, _ConfirmModePage
- [ ] `chat/widgets/whale_tail.dart` — WhaleSheet

## common
- [ ] `common/app_sheet.dart` — _InAppSheet
- [ ] `common/risk_notice.dart` — RiskNoticeSheet

## community
- [ ] `community/community_page.dart` — CommunityPage
- [ ] `community/community_widgets.dart` — CommunityGroupSheet

## companion
- [ ] `companion/companion_appearance_sheet.dart` — _CompanionAppearanceSheet
- [ ] `companion/companion_memory_model_dialog.dart` — _MemoryModelDialog
- [ ] `companion/companion_memory_page.dart` — CompanionMemoryPage
- [ ] `companion/companion_notices_page.dart` — CompanionNoticesPage
- [ ] `companion/companion_page.dart` — CompanionPage, _AdaptSheet, _LabelDialog
- [ ] `companion/companion_persona_page.dart` — CompanionPersonaPage
- [ ] `companion/companion_session_bind_sheet.dart` — CompanionSessionBindSheet
- [ ] `companion/companion_tasks_page.dart` — CompanionTasksPage
- [ ] `companion/companion_voice_page.dart` — CompanionVoicePage

## cordis
- [ ] `cordis/cordis_page.dart` — CordisPage
- [ ] `cordis/cordis_plugin_sheet.dart` — CordisPluginSheet

## engine
- [ ] `engine/engine_screen.dart` — EngineScreen, _ResetDialog

## engine_settings
- [ ] `engine_settings/bitset_field.dart` — BitsetFieldSheet
- [ ] `engine_settings/engine_settings_hub.dart` — EngineSettingsHubPage
- [ ] `engine_settings/engine_settings_page.dart` — EngineSettingsPage
- [ ] `engine_settings/field_sheets.dart` — DictFieldSheet, ListFieldSheet, NumberFieldSheet, SecretFieldSheet, TextFieldSheet, _ObjectItemPage, _ObjectListPage
- [ ] `engine_settings/general_settings_page.dart` — GeneralSettingsPage
- [ ] `engine_settings/runtime_settings_pages.dart` — AgentLoopSettingsPage, ShellSettingsPage
- [ ] `engine_settings/schema_documentation.dart` — SchemaDocumentationSheet
- [ ] `engine_settings/sequence_field.dart` — SequenceFieldSheet
- [ ] `engine_settings/subagent_settings_page.dart` — SubagentSettingsPage
- [ ] `engine_settings/web_search_page.dart` — WebSearchSettingsPage

## features
- [ ] `features/agent_presets_page.dart` — AgentPresetsPage, _PresetDocumentPage
- [ ] `features/all_features_page.dart` — AllFeaturesPage
- [ ] `features/jobs_page.dart` — JobOutputPage, JobsPage
- [ ] `features/permission_page.dart` — PermissionPage
- [ ] `features/phone_skill_use.dart` — PhoneSkillReplayDialog
- [ ] `features/schedules_page.dart` — ScheduleDetailPage, SchedulesPage
- [ ] `features/session_export_page.dart` — SessionExportPage
- [ ] `features/skills_page.dart` — SkillsPage

## features/preset_editor
- [ ] `features/preset_editor/preset_editor_page.dart` — PresetEditorPage

## features/schedule_editor
- [ ] `features/schedule_editor/schedule_editor_page.dart` — ScheduleEditorPage
- [ ] `features/schedule_editor/schedule_pickers.dart` — _ZoneSheet

## files
- [ ] `files/files_page.dart` — WorkspaceFilesPage

## forum
- [ ] `forum/forum_account_sheet.dart` — ForumAccountSheet, ForumSettingsSheet
- [ ] `forum/forum_composer_sheet.dart` — ForumComposerSheet
- [ ] `forum/forum_home_page.dart` — ForumHomePage
- [ ] `forum/forum_notifications_page.dart` — ForumNotificationsPage
- [ ] `forum/forum_search_page.dart` — ForumSearchPage
- [ ] `forum/forum_topic_page.dart` — ForumTopicPage

## launch
- [ ] `launch/launch_editor_page.dart` — LaunchEditorPage
- [ ] `launch/launch_preview_page.dart` — LaunchPreviewPage

## modes
- [ ] `modes/mode_switch.dart` — ModeSheet

## onboarding
- [ ] `onboarding/access_step.dart` — AccessStepPage
- [ ] `onboarding/api_key_page.dart` — ApiKeyPage
- [ ] `onboarding/appearance_step.dart` — AppearanceStepPage
- [ ] `onboarding/connect_page.dart` — ConnectPage
- [ ] `onboarding/local_install.dart` — LocalInstallPage
- [ ] `onboarding/runtime_setup_page.dart` — RuntimeSetupPage
- [ ] `onboarding/setup_progress.dart` — _SetupStatusSheet
- [ ] `onboarding/welcome_page.dart` — WelcomePage

## pets
- [ ] `pets/pet_settings_page.dart` — PetSettingsPage

## phone
- [ ] `phone/a11y_restore_sheet.dart` — A11yRestoreSheet
- [ ] `phone/action_log_page.dart` — PhoneActionLogPage
- [ ] `phone/always_allow_page.dart` — PhoneAlwaysAllowPage, _AddAppDialog
- [ ] `phone/android_shell_page.dart` — AndroidShellPage, _AdbInputDialog
- [ ] `phone/app_rules_page.dart` — PhoneAppRulesPage, _AddAppDialog
- [ ] `phone/background_preview.dart` — PhoneBackgroundPreviewDialog
- [ ] `phone/dnd_mode_page.dart` — PhoneDndPage, _ConnectDialog, _PairDialog
- [ ] `phone/phone_control_screen.dart` — PhoneControlScreen
- [ ] `phone/phone_disclosure_sheet.dart` — PhoneDisclosureSheet
- [ ] `phone/phone_self_check_panel.dart` — PhoneSelfCheckPage
- [ ] `phone/phone_skill_detail_page.dart` — PhoneSkillDetailPage, PhoneSkillEditPage
- [ ] `phone/phone_skill_script_page.dart` — PhoneSkillScriptPage
- [ ] `phone/phone_skills_page.dart` — PhoneSkillsPage
- [ ] `phone/phone_unlock_page.dart` — PhoneUnlockConfirmPage, PhoneUnlockPage
- [ ] `phone/restricted_settings_guide.dart` — RestrictedSettingsGuidePage
- [ ] `phone/screen_text_sheet.dart` — ScreenTextSheet
- [ ] `phone/system_actions_host.dart` — HandoffSheet
- [ ] `phone/system_actions_page.dart` — SystemActionsLogPage, SystemActionsPage

## phone/trace
- [ ] `phone/trace/phone_trace_page.dart` — PhoneTracePage

## plugins
- [ ] `plugins/plugin_detail_sheet.dart` — BundleSheet, MarketPluginSheet
- [ ] `plugins/plugin_inventory_page.dart` — InventorySheet, PluginInventoryPage
- [ ] `plugins/plugins_screen.dart` — PluginsScreen
- [ ] `plugins/voice_scribe_settings_page.dart` — VoiceScribeSettingsPage

## plugins/config
- [ ] `plugins/config/plugin_config_page.dart` — PluginConfigPage

## plugins/native
- [ ] `plugins/native/chat_plugins_sheet.dart` — ChatPluginsSheet
- [ ] `plugins/native/native_panel.dart` — NativePanelPage
- [ ] `plugins/native/native_plugin_section.dart` — NativePluginIssuesPage

## plugins/seats
- [ ] `plugins/seats/plugin_seat_page.dart` — PluginSeatPage

## providers
- [ ] `providers/model_context_page.dart` — ModelContextPage
- [ ] `providers/provider_detail_page.dart` — ProviderDetailPage
- [ ] `providers/provider_form_page.dart` — ModelPickerSheet, ProviderFormPage, _ManualModelDialog
- [ ] `providers/provider_model_page.dart` — ProviderModelPage
- [ ] `providers/providers_page.dart` — ProvidersPage
- [ ] `providers/subscription_page.dart` — SubscriptionPage
- [ ] `providers/subscription_sheet.dart` — SubscriptionLoginSheet

## remote
- [ ] `remote/host_key_dialog.dart` — HostKeyDialog, RelayTrustDialog
- [ ] `remote/host_switcher.dart` — HostSheet
- [ ] `remote/network_details_sheet.dart` — RemoteNetworkDetailsSheet
- [ ] `remote/pairing_page.dart` — RemotePairingPage
- [ ] `remote/relay_login_sheet.dart` — SelfHostedLoginSheet
- [ ] `remote/remote_screen.dart` — RemoteScreen
- [ ] `remote/session_backup_page.dart` — SessionBackupPage
- [ ] `remote/ssh_host_form.dart` — SshHostFormPage

## remote/remote_web
- [ ] `remote/remote_web/remote_web_page.dart` — RemoteWebPage

## replay
- [ ] `replay/replay_page.dart` — ReplayPage

## session
- [ ] `session/pull_request_panel.dart` — PullRequestSheet
- [ ] `session/session_artifacts.dart` — SessionArtifactsPage
- [ ] `session/session_detail_page.dart` — SessionDetailPage
- [ ] `session/workspace_files.dart` — FilePreviewPage

## settings
- [ ] `settings/about_page.dart` — AboutPage
- [ ] `settings/background_guide_page.dart` — BackgroundGuidePage, _SuspendedPage
- [ ] `settings/diagnostics_page.dart` — DiagnosticsPage
- [ ] `settings/easter_egg_sheet.dart` — EasterEggCabinetSheet, EasterEggTicketDialog
- [ ] `settings/interface_page.dart` — InterfacePage
- [ ] `settings/linux_environment_page.dart` — LinuxEnvironmentPage
- [ ] `settings/media_settings_page.dart` — MediaSettingsPage
- [ ] `settings/notification_settings.dart` — NotificationSettingsPage
- [ ] `settings/performance_page.dart` — PerformancePage
- [ ] `settings/personalization_page.dart` — PersonalizationPage
- [x] `settings/privacy_page.dart` — PrivacyPage
- [ ] `settings/quick_panel_items_sheet.dart` — QuickPanelItemsSheet
- [ ] `settings/reply_prefs_page.dart` — ReplyPrefsPage
- [ ] `settings/settings_screen.dart` — SettingsScreen
- [ ] `settings/system_access_page.dart` — SystemAccessPage
- [ ] `settings/voice_settings_page.dart` — VoiceSettingsPage

## settings/appearance
- [ ] `settings/appearance/appearance_page.dart` — AppearancePage
- [ ] `settings/appearance/icon_shortcut_sheet.dart` — IconShortcutSheet
- [ ] `settings/appearance/launch_screen_section.dart` — _Screen
- [ ] `settings/appearance/theme_studio_colors.dart` — ThemeStudioColorsSheet
- [ ] `settings/appearance/theme_studio_json.dart` — ThemeStudioJsonSheet
- [ ] `settings/appearance/theme_studio_sheet.dart` — ThemeStudioSheet
- [ ] `settings/appearance/wallpaper_section.dart` — _Screen

## settings/media
- [ ] `settings/media/media_service_detail_page.dart` — MediaServiceDetailPage
- [ ] `settings/media/media_settings_home.dart` — MediaSettingsHomePage, _MediaLimitsPage
- [ ] `settings/media/media_url_sheet.dart` — MediaUrlSheet

## settings/search
- [ ] `settings/search/settings_search_page.dart` — SettingsSearchPage

## share
- [ ] `share/share_image_page.dart` — ShareImagePage
- [ ] `share/share_panel_pages.dart` — ShareFilePage, ShareLinkPage

## share_code
- [ ] `share_code/import_sheet.dart` — ShareImportSheet
- [ ] `share_code/plugin_share_sheet.dart` — PluginShareSheet
- [ ] `share_code/profile_share_sheet.dart` — ProfileShareSheet
- [ ] `share_code/share_code_panel.dart` — ShareQrPage

## share_hosted
- [ ] `share_hosted/hosted_links_page.dart` — HostedLinksPage

## shell
- [ ] `shell/page_frame.dart` — AppPage
- [ ] `shell/session_search_page.dart` — SessionSearchPage

## shell/adaptive
- [ ] `shell/adaptive/detail_sheet.dart` — _DetailSheet

## shell/drawer
- [ ] `shell/drawer/folder_sheets.dart` — DrawerViewSheet, FolderEditorSheet, ManageFoldersSheet

## speech
- [ ] `speech/voice_call_page.dart` — VoiceCallPage

## star
- [ ] `star/star_prompt_dialog.dart` — StarPromptDialog

## tavern
- [ ] `tavern/tavern_bookmarks_page.dart` — TavernBookmarksPage
- [ ] `tavern/tavern_branches_page.dart` — TavernBranchesPage
- [ ] `tavern/tavern_channels_page.dart` — TavernChannelEditPage, TavernChannelsPage
- [ ] `tavern/tavern_character_edit_page.dart` — TavernCharacterEditPage
- [ ] `tavern/tavern_character_page.dart` — TavernCharacterPage
- [ ] `tavern/tavern_chat_page.dart` — TavernChatPage
- [ ] `tavern/tavern_deepseek_import.dart` — _DeepSeekSheet
- [ ] `tavern/tavern_dice_sheet.dart` — TavernDiceSheet
- [ ] `tavern/tavern_draft_history_page.dart` — TavernDraftHistoryPage
- [ ] `tavern/tavern_draft_page.dart` — TavernDraftPage
- [ ] `tavern/tavern_draft_prompt_page.dart` — TavernDraftPromptPage
- [ ] `tavern/tavern_draft_trial_page.dart` — TavernDraftTrialPage
- [ ] `tavern/tavern_drafts_page.dart` — TavernDraftsPage
- [ ] `tavern/tavern_group_new_page.dart` — TavernGroupNewPage
- [ ] `tavern/tavern_group_page.dart` — TavernGroupPage
- [ ] `tavern/tavern_home_page.dart` — TavernHomePage
- [ ] `tavern/tavern_inspector_page.dart` — TavernInspectorPage
- [ ] `tavern/tavern_interact_view.dart` — _ButtonsDialog, _InputDialog, _PopupDialog
- [ ] `tavern/tavern_island.dart` — _IslandPage
- [ ] `tavern/tavern_library_book_page.dart` — TavernLibraryBookPage
- [ ] `tavern/tavern_lorebook_page.dart` — TavernLorebookEntryPage, TavernLorebookPage
- [ ] `tavern/tavern_lorebook_test_page.dart` — TavernLorebookTestPage
- [ ] `tavern/tavern_lorebooks_page.dart` — TavernLorebooksPage
- [ ] `tavern/tavern_message_edit_page.dart` — TavernMessageEditPage
- [ ] `tavern/tavern_pack_bindings_page.dart` — TavernPackBindingsPage
- [ ] `tavern/tavern_pack_export_page.dart` — TavernPackCardExportPage, TavernPackDraftExportPage
- [ ] `tavern/tavern_pack_page.dart` — TavernPackPage
- [ ] `tavern/tavern_pack_preview_page.dart` — TavernPackPreviewPage
- [ ] `tavern/tavern_packs_page.dart` — TavernPacksPage
- [ ] `tavern/tavern_personas.dart` — TavernPersonaEditPage, TavernPersonasPage
- [ ] `tavern/tavern_preset_page.dart` — TavernPresetPage, _PresetOrderSheet, _PromptSheet
- [ ] `tavern/tavern_presets_page.dart` — TavernPresetsPage
- [ ] `tavern/tavern_quick_replies_page.dart` — TavernQuickRepliesPage, _ReplyDialog
- [ ] `tavern/tavern_regex_edit_page.dart` — TavernRegexEditPage
- [ ] `tavern/tavern_regex_page.dart` — TavernRegexPage
- [ ] `tavern/tavern_regex_test_page.dart` — TavernRegexTestPage
- [ ] `tavern/tavern_report_page.dart` — TavernImportReportPage
- [ ] `tavern/tavern_runs_page.dart` — TavernRunsPage
- [ ] `tavern/tavern_scripts_page.dart` — TavernScriptsPage, _OrderSheet
- [ ] `tavern/tavern_search_page.dart` — TavernSearchPage
- [ ] `tavern/tavern_settings_page.dart` — TavernSettingsPage
- [ ] `tavern/tavern_storybook_page.dart` — TavernStorybookPage
- [ ] `tavern/tavern_usage_page.dart` — TavernUsagePage
- [ ] `tavern/tavern_vn_view.dart` — TavernPage
- [ ] `tavern/tavern_widgets.dart` — _LinkDialog

## terminal
- [ ] `terminal/terminal_page.dart` — TerminalPage
- [ ] `terminal/terminal_screen.dart` — TerminalScreen

## theme
- [ ] `theme/sheet_recede.dart` — SheetRecedePage, SheetRecedeSheet

## update
- [ ] `update/update_sheet.dart` — UpdateSheet

## wallpaper
- [ ] `wallpaper/wallpaper_editor_page.dart` — WallpaperEditorPage
- [ ] `wallpaper/wallpaper_preview_page.dart` — WallpaperPreviewPage

## web
- [ ] `web/local_web_screen.dart` — LocalWebScreen
- [ ] `web/web_handle.dart` — _HandleSheet
- [ ] `web/web_view_page.dart` — WebViewPage

## whale_island
- [ ] `whale_island/whale_island_poster.dart` — WhaleIslandPosterSheet
- [ ] `whale_island/whale_island_stage_sheet.dart` — WhaleIslandStageSheet

## workshop
- [ ] `workshop/workshop_installed_sheet.dart` — WorkshopInstalledSheet
- [ ] `workshop/workshop_item_sheet.dart` — WorkshopItemSheet
- [ ] `workshop/workshop_mine_sheet.dart` — WorkshopSubmissionSheet
- [ ] `workshop/workshop_publish_page.dart` — WorkshopPublishPage
- [ ] `workshop/workshop_report_sheet.dart` — WorkshopReportSheet
- [ ] `workshop/workshop_screen.dart` — WorkshopScreen
- [ ] `workshop/workshop_sign_in.dart` — _SignInSheet

## workspace
- [ ] `workspace/directory_picker.dart` — DirectoryBrowserPage, DirectoryLocationsSheet
- [ ] `workspace/workspace_switcher.dart` — WorkspaceSheet
- [ ] `workspace/workspaces_page.dart` — WorkspacesPage
