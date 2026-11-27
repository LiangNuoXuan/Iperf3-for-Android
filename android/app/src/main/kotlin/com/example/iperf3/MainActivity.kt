package com.example.iperf3

import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.net.Inet4Address
import java.net.NetworkInterface
import java.util.concurrent.atomic.AtomicReference

class MainActivity : FlutterActivity() {

    companion object {
        private const val METHOD_CHANNEL = "iperf3_channel"
        private const val EVENT_CHANNEL = "iperf3_output"
        private const val TAG = "Iperf3Bridge"
        private const val LIB_NAME = "libiperf3.22.so"
    }

    private var sink: EventChannel.EventSink? = null
    private val runningProcess = AtomicReference<Process?>(null)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        setupMethodChannel(messenger)
        setupEventChannel(messenger)
    }

    // ========== 方法通道：执行命令 / 停止 / 设备信息 ==========
    private fun setupMethodChannel(messenger: BinaryMessenger) {
        MethodChannel(messenger, METHOD_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                // 执行命令字符串，如 "-c 192.168.1.1 -t 10 -R"
                "runCommand" -> {
                    val cmdStr = call.arguments as? String
                    if (cmdStr.isNullOrBlank()) {
                        result.error("INVALID_ARGS", "命令不能为空", null)
                    } else {
                        runIperf(cmdStr.trim().split(Regex("\\s+")), result)
                    }
                }
                // 强制停止
                "stopTest" -> {
                    val p = runningProcess.getAndSet(null)
                    if (p != null) {
                        p.destroy()
                        p.destroyForcibly()
                        result.success(true)
                    } else {
                        result.success(false)
                    }
                }
                // 获取本机 IP / MAC
                "getDeviceInfo" -> {
                    result.success(getNetworkInfo())
                }
                else -> result.notImplemented()
            }
        }
    }

    // ========== 事件通道：逐行实时输出 ==========
    private fun setupEventChannel(messenger: BinaryMessenger) {
        EventChannel(messenger, EVENT_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(args: Any?, events: EventChannel.EventSink?) {
                    sink = events
                }
                override fun onCancel(args: Any?) {
                    sink = null
                }
            }
        )
    }

    private fun emit(map: Map<String, Any?>) = runOnUiThread { sink?.success(map) }

    // ========== 执行 iperf3 ==========
    private fun runIperf(tokens: List<String>, result: MethodChannel.Result) {
        Thread {
            var process: Process? = null
            try {
                val bin = File(applicationInfo.nativeLibraryDir, LIB_NAME)
                if (!bin.exists()) {
                    postError(result, "找不到二进制: ${bin.absolutePath}")
                    return@Thread
                }

                val cmd = mutableListOf(bin.absolutePath)
                cmd.addAll(tokens)

                // ★ 非终端环境 iperf3 会块缓冲导致不实时，强制每个 interval 刷出
                if (!cmd.contains("--forceflush")) {
                    cmd.add("--forceflush")
                }

                Log.d(TAG, "执行: ${cmd.joinToString(" ")}")

                process = ProcessBuilder(cmd).redirectErrorStream(true).start()
                if (!runningProcess.compareAndSet(null, process)) {
                    process.destroyForcibly()
                    postError(result, "已有测试在运行，请先停止")
                    return@Thread
                }

                // 逐行实时回传（iperf3 文本模式原生输出）
                val reader = process.inputStream.bufferedReader()
                var line: String? = null
                while (runningProcess.get() === process &&
                    reader.readLine().also { line = it } != null
                ) {
                    line?.let { emit(mapOf("type" to "line", "data" to it)) }
                }


                val exitCode = process.waitFor()
                runningProcess.compareAndSet(process, null)
                emit(mapOf("type" to "done", "exitCode" to exitCode))

                runOnUiThread {
                    if (exitCode == 0) {
                        result.success(true)
                    } else {
                        result.error("TEST_FAILED", "退出码 $exitCode", null)
                    }
                }
            } catch (e: Exception) {
                process?.destroyForcibly()
                runningProcess.compareAndSet(process, null)
                postError(result, e.message ?: "未知异常: ${e.javaClass.simpleName}")
            }
        }.start()
    }

    // ========== 获取本机 IP 和 MAC ==========
    private fun getNetworkInfo(): Map<String, String> {
        var ip = "未知"
        var mac = "未知"

        try {
            val interfaces = NetworkInterface.getNetworkInterfaces()
            while (interfaces.hasMoreElements()) {
                val ni = interfaces.nextElement()

                // 优先 wlan0（Wi-Fi），其次 eth0（以太网/热点）
                if (ni.isUp && !ni.isLoopback && !ni.isVirtual &&
                    (ni.name.startsWith("wlan") || ni.name.startsWith("eth"))
                ) {
                    // MAC 地址
                    val hw = ni.hardwareAddress
                    if (hw != null && hw.size == 6) {
                        mac = hw.joinToString(":") { String.format("%02X", it) }
                    }
                    // IPv4 地址
                    for (addr in ni.inetAddresses) {
                        if (!addr.isLoopbackAddress && addr is Inet4Address) {
                            ip = addr.hostAddress ?: "未知"
                            break
                        }
                    }
                    if (ip != "未知" && mac != "未知") break
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "获取网络信息失败: ${e.message}")
        }

        return mapOf("ip" to ip, "mac" to mac)
    }

    private fun postError(result: MethodChannel.Result, msg: String) {
        Log.e(TAG, msg)
        runOnUiThread { result.error("TEST_FAILED", msg, null) }
    }
}