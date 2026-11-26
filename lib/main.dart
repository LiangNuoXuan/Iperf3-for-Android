import 'dart:async';
import 'package:flutter/material.dart';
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
          brightness: Brightness.dark,
          useMaterial3: true),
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
  String _ip = '获取中...';
  String _mac = '获取中...';
  StreamSubscription<IperfEvent>? _sub;

  final List<String> _terminalLines = [];

  @override
  void initState() {
    super.initState();
    _loadDeviceInfo();

    _sub = _service.stream.listen((e) {
      if (e.done) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      if (e.line == null) return;
      setState(() => _terminalLines.add(e.line!)); // 原样显示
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
    if (_busy) return;
    setState(() {
      _busy = true;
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
    await _service.stop();
    if (mounted) {
      setState(() {
        _busy = false;
        _terminalLines.add('^C  已停止');
      });
      _scrollToBottom();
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
            tooltip: '参数帮助',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const HelpPage())),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ===== 命令输入框：右侧按钮既是开始也是停止 =====
            TextField(
              controller: _ctrl,
              enabled: !_busy,
              keyboardType: TextInputType.text,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 14),
              decoration: InputDecoration(
                prefix: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text('iperf3',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: cs.primary,
                      )),
                ),
                suffixIcon: IconButton(
                  icon: Icon(
                    _busy ? Icons.stop : Icons.play_arrow,
                    color: _busy ? Colors.redAccent : cs.primary,
                  ),
                  tooltip: _busy ? '停止' : '运行',
                  onPressed: _busy ? _stop : _run,
                ),
                filled: true,
                fillColor: cs.surfaceContainerHighest.withAlpha(60),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
                hintText: '-c <ip>',
                hintStyle: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13,
                    color: Colors.grey.shade500),
              ),
              onSubmitted: (_) => _busy ? null : _run(),
            ),
            const SizedBox(height: 8),

            // ===== IP / MAC 信息行 =====
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('IP: $_ip',
                    style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        color: cs.onSurface.withAlpha(150))),
                Text('MAC: $_mac',
                    style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        color: cs.onSurface.withAlpha(150))),
              ],
            ),
            const SizedBox(height: 12),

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

            const SizedBox(height: 8),

            // ===== 底部 GitHub 地址 =====
            Center(
              child: Text(
                'github.com/davidBar-On/android-iperf3',
                style: TextStyle(
                  fontSize: 12,
                  color: cs.primary.withAlpha(160),
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    _terminalCtrl.dispose();
    _ctrl.dispose();
    super.dispose();
  }
}
