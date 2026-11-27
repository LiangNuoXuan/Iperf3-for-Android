import 'dart:async';
import 'package:flutter/services.dart';

/// 一行输出事件
class IperfEvent {
  final String? line; // 逐行输出
  final bool done;    // 进程结束
  final int? exitCode;

  IperfEvent({this.line, this.done = false, this.exitCode});
}

class Iperf3Service {
  static const _method = MethodChannel('iperf3_channel');
  static const _events = EventChannel('iperf3_output');

  /// 逐行输出流
  Stream<IperfEvent> get stream => _events.receiveBroadcastStream().map((e) {
    final map = e as Map;
    if (map['type'] == 'line') {
      return IperfEvent(line: map['data'] as String);
    }
    return IperfEvent(done: true, exitCode: map['exitCode'] as int?);
  });

  /// ★ 直接执行命令字符串，如 "-c 192.168.1.1 -t 10 -R"
  /// 文本模式 + forceflush，逐行实时输出，结束由 stream 的 done 事件收尾
  Future<void> startWithCommand(String command) async {
    await _method.invokeMethod('runCommand', command);
  }

  /// 强制停止当前测试
  Future<bool> stop() async {
    try {
      return await _method.invokeMethod('stopTest') as bool;
    } on PlatformException {
      return false;
    }
  }

  /// 获取本机 IP 和 MAC
  Future<Map<String, String>> getDeviceInfo() async {
    try {
      final r = await _method.invokeMethod('getDeviceInfo');
      return Map<String, String>.from(r as Map);
    } on PlatformException {
      return {'ip': '未知', 'mac': '未知'};
    }
  }
}
