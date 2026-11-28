import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'server.dart';
import 'help_page.dart';

void main() => runApp(const Iperf3App());

class Iperf3App extends StatelessWidget {
  const Iperf3App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'iperf3 测速',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.blue, useMaterial3: true),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.blue,
        // 生成暗色
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _service = Iperf3Service();
  final _ctrl = TextEditingController(text: '-c 192.168.1.1');
  final _terminalCtrl = ScrollController();
  bool _busy = false;
  bool _stoppingByUser = false; // 主动停止标记：过滤杀进程产生的 error
  String _ip = '获取中...';
  String _mac = '获取中...';
  static const _prefKey = 'last_command';
  StreamSubscription<IperfEvent>? _sub;
  final List<String> _terminalLines = [];

  @override
  // 创建
  void initState() {
    super.initState();
    _loadDeviceInfo();
    _loadLastCommand();
    _sub = _service.stream.listen((e) {
      if (e.done) {
        if (mounted) setState(() => _busy = false);
        _stoppingByUser = false;
        return;
      }
      if (e.line == null) return;
      if (_stoppingByUser && e.line!.contains('error')) return;
      setState(() => _terminalLines.add(e.line!));
      _scrollToBottom();
    });
  }

  Future<void> _loadDeviceInfo() async {
    final info = await _service.getDeviceInfo();
    if (mounted) {
      setState(() {
        _ip = info['ip'] ?? '未知';
        _mac = info['mac'] ?? '未知';
      });
    }
  }

  /// 恢复时机:页面初始化时读取一次,填入输入框
  Future<void> _loadLastCommand() async {
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getString(_prefKey);
    if (last != null && last.isNotEmpty && mounted) {
      _ctrl.text = last;
      _ctrl.selection = TextSelection.fromPosition(
        TextPosition(offset: last.length), // 光标移到末尾
      );
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_terminalCtrl.hasClients) {
        _terminalCtrl.animateTo(
          _terminalCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _run() async {
    // ignore: avoid_print
    print('[IP3] _run called, busy=$_busy');
    if (_busy) return;

    final command = _ctrl.text.trim();

    // 空命令不保存也不启动,避免下次启动输入框空白
    if (command.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('请输入命令,如: -c 192.168.1.1')));
      return;
    }

    // 非空 → 覆盖式保存,只保留这一条
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, command);

    setState(() {
      _busy = true;
      _stoppingByUser = false;
      _terminalLines.clear();
      _terminalLines.add('\$ iperf3 ${_ctrl.text}');
    });
    try {
      await _service.startWithCommand(_ctrl.text);
      // 逐行输出和结束由 stream 回调处理
    } catch (e) {
      if (mounted) {
        setState(() {
          _terminalLines.add('iperf3: error: $e');
          _busy = false;
        });
        _scrollToBottom();
      }
    }
  }

  Future<void> _stop() async {
    // ignore: avoid_print
    print('[IP3] _stop called, busy=$_busy');
    _stoppingByUser = true; // 标记主动停止
    if (mounted) {
      setState(() {
        _busy = false;
        _terminalLines.add('正在请求停止...');
      });
      _scrollToBottom();
    }
    try {
      await _service.stop();
    } catch (_) {
      // 无进程等情况，静默处理
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('iperf3 测速'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            // 提示文字
            tooltip: '参数帮助',
            onPressed: () => Navigator.push(
              context,
              // push [context,新页面] builder 出 新页面
              MaterialPageRoute(builder: (_) => const HelpPage()),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          // 撑满
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ===== 命令输入框 =====
            TextField(
              controller: _ctrl,
              keyboardType: TextInputType.text,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 14),
              decoration: InputDecoration(
                // 悬浮在边框上的标签
                labelText: 'iperf3 Command',
                // 框内左侧
                prefix: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    'iperf3',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: cs.primary,
                    ),
                  ),
                ),
                filled: true,
                // 是否填充背景色
                fillColor: cs.surfaceContainerHighest.withAlpha(60),
                border: OutlineInputBorder(
                  // 四周一圈描边
                  borderRadius: BorderRadius.circular(12),
                ),
                hintText: '-c <ip>',
                // 提示文字
                hintStyle: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13,
                  color: Colors.grey.shade500,
                ),
              ),
              onSubmitted: (_) => _busy ? null : _run(),
            ),
            const SizedBox(height: 12),
            // ===== 操作按钮行：开始 / 停止 =====
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: cs.primary,
                        foregroundColor: cs.onPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _busy ? null : _run,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.play_arrow, size: 20),
                          SizedBox(width: 6),
                          Text('开始'),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _busy ? _stop : null,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.stop, size: 20),
                          SizedBox(width: 6),
                          Text('停止'),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // ===== IP / MAC 信息行 =====
            Padding(
              padding: const EdgeInsetsGeometry.symmetric(horizontal: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'IP: $_ip',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      color: cs.onSurface.withAlpha(150),
                    ),
                  ),
                  Text(
                    'MAC: $_mac',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      color: cs.onSurface.withAlpha(150),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // ===== 终端窗口 =====
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E1E),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cs.primary.withAlpha(60)),
                ),
                child: ListView.builder(
                  controller: _terminalCtrl,
                  padding: const EdgeInsets.all(10),
                  itemCount: _terminalLines.length,
                  itemBuilder: (_, i) {
                    final isCmd = _terminalLines[i].startsWith('\$ ');
                    return Text(
                      _terminalLines[i],
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        height: 1.4,
                        color: isCmd
                            ? Colors.greenAccent
                            : _terminalLines[i].contains('error')
                            ? Colors.redAccent
                            : Colors.white70,
                      ),
                    );
                  },
                ),
              ),
            ),
            // ===== 底部 GitHub 地址 =====
            Center(
              child: TextButton(
                onPressed: () async {
                  final url = Uri.parse(
                    'https://github.com/LiangNuoXuan/Iperf3-for-Android',
                  );
                  if (!await launchUrl(
                    url,
                    mode: LaunchMode.externalApplication,
                  )) {
                    // 打开失败时的兜底(可选)
                    ScaffoldMessenger.of(context)
                        .showSnackBar(const SnackBar(content: Text('无法打开浏览器')));
                  }
                },
                child: Text(
                  'GitHub',
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.primary.withAlpha(160),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  // 销毁
  void dispose() {
    _sub?.cancel();
    _terminalCtrl.dispose();
    _ctrl.dispose();
    super.dispose();
  }
}
