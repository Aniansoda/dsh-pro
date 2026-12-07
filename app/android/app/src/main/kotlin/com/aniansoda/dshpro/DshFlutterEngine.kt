package com.aniansoda.dshpro

import android.content.Context
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import com.aniansoda.dshpro.files.FilesPlugin
import com.aniansoda.dshpro.links.LinksPlugin
import com.aniansoda.dshpro.notify.NotifyPlugin
import com.aniansoda.dshpro.phone.PhonePlugin
import com.aniansoda.dshpro.remote.RemoteBackgroundService
import com.aniansoda.dshpro.runtime.RuntimePlugin
import com.aniansoda.dshpro.share.SharePlugin
import com.aniansoda.dshpro.shortcuts.ShortcutsPlugin
import com.aniansoda.dshpro.update.UpdatePlugin
import com.aniansoda.dshpro.voice.VoicePlugin

/** Activity and the companion service own leases on this same process engine. */
object DshFlutterEngine {
    const val ENGINE_ID = "dsh-main"

    @Synchronized
    fun getOrCreate(context: Context): FlutterEngine {
        val cache = FlutterEngineCache.getInstance()
        cache.get(ENGINE_ID)?.let { return it }
        val appContext = context.applicationContext
        return FlutterEngine(appContext).also { engine ->
            val runtime = RuntimePlugin()
            engine.plugins.add(runtime)
            engine.plugins.add(PhonePlugin())
            engine.plugins.add(NotifyPlugin())
            engine.plugins.add(FilesPlugin())
            engine.plugins.add(LinksPlugin())
            engine.plugins.add(UpdatePlugin())
            engine.plugins.add(VoicePlugin())
            engine.plugins.add(SharePlugin())
            engine.plugins.add(ShortcutsPlugin())
            engine.plugins.add(com.aniansoda.dshpro.diagnostics.DiagnosticsPlugin())
            engine.plugins.add(com.aniansoda.dshpro.media.MediaPlugin())
            engine.plugins.add(com.aniansoda.dshpro.media.MediaVideoPlugin())
            engine.plugins.add(com.aniansoda.dshpro.icons.LauncherIconPlugin())
            engine.plugins.add(com.aniansoda.dshpro.theme.DynamicColorPlugin())
            engine.plugins.add(com.aniansoda.dshpro.feel.FeelPlugin())
            engine.plugins.add(com.aniansoda.dshpro.performance.PerformancePlugin())
            engine.plugins.add(com.aniansoda.dshpro.pet.PetOverlayPlugin())
            engine.plugins.add(com.aniansoda.dshpro.islands.IslandsPlugin())
            engine.plugins.add(com.aniansoda.dshpro.nativemedia.NativeMediaPlugin())
            engine.plugins.add(com.aniansoda.dshpro.nativefiles.NativeFilesPlugin())
            engine.plugins.add(com.aniansoda.dshpro.web.WebFilesPlugin())
            engine.plugins.add(com.aniansoda.dshpro.launch.LaunchPlugin())
            engine.plugins.add(com.aniansoda.dshpro.launch.LaunchClipPlugin())
            engine.plugins.add(com.aniansoda.dshpro.icons.PictureShortcutPlugin())
            engine.plugins.add(com.aniansoda.dshpro.usage.UsagePlugin())
            engine.plugins.add(com.aniansoda.dshpro.companion.CompanionVoicePlugin())
            engine.plugins.add(com.aniansoda.dshpro.speech.SpeechPlugin())
            engine.plugins.add(com.aniansoda.dshpro.companion.CompanionWidgetPlugin())
            engine.plugins.add(com.aniansoda.dshpro.companion.CompanionReminderPlugin())
            engine.plugins.add(com.aniansoda.dshpro.companion.CompanionMapPlugin())
            engine.plugins.add(com.aniansoda.dshpro.companion.CompanionEmbeddingPlugin())
            engine.plugins.add(com.aniansoda.dshpro.companion.CompanionNoticesPlugin())
            engine.plugins.add(com.aniansoda.dshpro.companion.CompanionAlwaysOnPlugin())
            // A disconnect can arrive after MainActivity has detached from this cached engine.
            MethodChannel(
                engine.dartExecutor.binaryMessenger, "com.aniansoda.dshpro/remote_background",
            ).setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestRemoteLocation" -> runtime.requestRemoteLocation(result)
                    "setRemoteActive", "setRemoteAudio", "setRemoteLocation" -> {
                        val enabled = call.arguments as? Boolean
                        if (enabled == null) {
                            result.error("bad_args", "Expected a boolean", null)
                        } else {
                            when (call.method) {
                                "setRemoteActive" -> RemoteBackgroundService.setRemoteActive(appContext, enabled)
                                "setRemoteAudio" -> RemoteBackgroundService.setRemoteAudio(enabled)
                                "setRemoteLocation" -> RemoteBackgroundService.setRemoteLocation(enabled)
                            }
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
            engine.dartExecutor.executeDartEntrypoint(DartExecutor.DartEntrypoint.createDefault())
            cache.put(ENGINE_ID, engine)
        }
    }

}
