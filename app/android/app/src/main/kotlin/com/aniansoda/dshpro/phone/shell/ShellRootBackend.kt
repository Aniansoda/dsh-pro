package com.aniansoda.dshpro.phone.shell

import android.content.Context
import java.io.File
import java.util.concurrent.TimeUnit
import kotlin.concurrent.thread

/**
 * Root (`su`) backend: the same shell protocol as the self-ADB and Shizuku backends, but the
 * helper runs as uid 0 because `su` starts it.
 *
 * The point is parity, not privilege: a device that has root can use the same 提权 page, run the
 * same commands, and expects the same output. Nothing about the protocol changes — only who owns
 * the helper process:
 *
 * ```
 * /system/bin/sh -c "su -c 'CLASSPATH=… BOOTCLASSPATH=… exec /system/bin/app_process /system/bin \
 *   com.aniansoda.dshpro.phone.shell.AndroidShellMain'"
 * ```
 *
 * `CLASSPATH`/`BOOTCLASSPATH` are baked into the command instead of inherited: Magisk's `su`
 * resets the environment, and `app_process` without `BOOTCLASSPATH` tries to rebuild protected
 * dalvik caches and dies with `helperStartFailed`.
 *
 * Probing is deliberately cheap and cached: [status] is polled by the settings page, and a `su`
 * round trip can block on an authorization prompt. Only [connect] spends that.
 */
internal class ShellRootBackend(private val context: Context, private val onChanged: () -> Unit) {
    private val guard = Any()
    private var busy = false
    private var generation = 0L
    @Volatile private var channel: ShellLink? = null
    @Volatile private var probe: Pair<Long, String>? = null

    /** The `su` binary this device actually has, or null. Cached for [PROBE_TTL_MS]. */
    private fun suBinary(): String? {
        val now = System.currentTimeMillis()
        probe?.let { (at, binary) ->
            if (now - at < PROBE_TTL_MS) return binary.takeIf { it.isNotEmpty() }
        }
        val found = CANDIDATES.firstOrNull { File(it).canExecute() }
            ?: runCatching {
                // A manager can install su outside the standard paths (`/data/adb/...`).
                val process = ProcessBuilder("/system/bin/sh", "-c", "command -v su 2>/dev/null")
                    .redirectErrorStream(true).start()
                val path = process.inputStream.bufferedReader().readText().trim().lineSequence().firstOrNull().orEmpty()
                if (!process.waitFor(2, TimeUnit.SECONDS)) { process.destroy(); "" } else path
            }.getOrDefault("")
                .trim()
                .takeIf { it.startsWith('/') && File(it).canExecute() }
        probe = now to (found ?: "")
        return found
    }

    fun status(): Map<String, Any?> = mapOf(
        "available" to (suBinary() != null),
        "granted" to (channel?.alive() == true && channel?.uid == 0),
    )

    fun connect(wanted: () -> Boolean): ShellConnection {
        channel?.takeIf { it.alive() && wanted() }?.let { return ShellConnection(it) }
        val su = suBinary() ?: return ShellConnection(errorCode = "rootMissing")
        val ticket = begin() ?: return ShellConnection(errorCode = "busy")
        var candidate: ShellLink? = null
        var published = false
        return try {
            if (!wanted()) return ShellConnection(errorCode = "cancelled")
            val info = context.applicationInfo
            val classpath = (listOf(info.sourceDir) + info.splitSourceDirs.orEmpty()).joinToString(":")
            require(classpath.isNotBlank() && '\u0000' !in classpath)
            val env = shellHelperEnvironment(classpath)
            val assignments = buildString {
                for (key in listOf("CLASSPATH", "BOOTCLASSPATH", "DEX2OATBOOTCLASSPATH", "PATH", "HOME", "TMPDIR", "LANG")) {
                    env[key]?.takeIf { it.isNotBlank() }?.let { append("$key=${quote(it)} ") }
                }
            }
            val helper = assignments + "exec /system/bin/app_process /system/bin " + AndroidShellMain::class.java.name
            val process = ProcessBuilder("/system/bin/sh", "-c", "$su -c ${quote(helper)}").start()
            // su and the manager write their prompts here; drain so the pipe never fills.
            thread(isDaemon = true, name = "dsh-root-shell-stderr") {
                runCatching { val buffer = ByteArray(2048); while (process.errorStream.read(buffer) >= 0) { } }
            }
            candidate = ShellLink.process(process)
            if (!candidate.probe()) {
                candidate.close()
                return ShellConnection(errorCode = if (process.isAlive) "identityChanged" else "rootDenied")
            }
            synchronized(guard) {
                if (!valid(ticket) || !wanted()) return ShellConnection(errorCode = "cancelled")
                channel = candidate
                published = true
            }
            ShellConnection(candidate)
        } catch (_: Exception) {
            ShellConnection(errorCode = "connectFailed")
        } finally {
            if (!published) candidate?.close()
            finish(ticket)
            onChanged()
        }
    }

    fun disconnect() {
        synchronized(guard) { channel?.close(); channel = null; ++generation }
        onChanged()
    }

    private fun begin(): Long? = synchronized(guard) { if (busy) null else { busy = true; generation } }

    private fun valid(ticket: Long): Boolean = synchronized(guard) { generation == ticket }

    private fun finish(ticket: Long) {
        synchronized(guard) { if (generation == ticket) busy = false }
    }

    private fun quote(value: String): String = "'" + value.replace("'", "'\\''") + "'"

    private companion object {
        const val PROBE_TTL_MS = 10_000L
        val CANDIDATES = listOf(
            "/system/bin/su", "/system/xbin/su", "/sbin/su", "/su/bin/su",
            "/debug_ramdisk/su", "/system/sbin/su", "/vendor/bin/su",
        )
    }
}
