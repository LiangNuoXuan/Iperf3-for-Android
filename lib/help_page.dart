import 'package:flutter/material.dart';

/// iperf3 参数帮助页面（相当于 -help）
class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  static const _items = <(String, String, String)>[
    ('-c <ip>', '连接服务器（必填）', '-c 192.168.1.1'),
    ('-p <port>', '服务器端口，默认 5201', '-p 5201'),
    ('-t <秒>', '测试时长，默认 10 秒', '-t 30'),
    ('-R', '反向模式：测下载', '-R'),
    ('-u', 'UDP 模式（可测丢包/抖动）', '-u'),
    ('-b <速率>', '目标带宽，UDP 常用', '-b 300M'),
    ('-P <n>', '并行流数', '-P 4'),
    ('-O <秒>', '忽略前 N 秒热身', '-O 1'),
    ('-n <量>', '固定传输量替代时长', '-n 500M'),
    ('-l <字节>', '缓冲区大小', '-l 1400'),
    ('-C <算法>', '拥塞控制算法', '-C bbr'),
    ('-N', '禁用 Nagle（TCP_NODELAY）', '-N'),
    ('-Z', 'zerocopy 模式', '-Z'),
    ('-6', '使用 IPv6', '-6'),
    ('--connect-timeout <ms>', '连接超时（毫秒）', '--connect-timeout 3000'),
    ('--bind <ip>', '绑定本机 IP/网卡', '--bind 192.168.1.100'),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('iperf3 参数帮助')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          // 参数表(数据结构影响)
          ..._items.map(
            (e) => ListTile(
              dense: true,
              title: Text(
                e.$1,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w600,
                  color: cs.primary,
                ),
              ),
              subtitle: Text(e.$2, style: const TextStyle(fontSize: 13)),
              trailing: Text(
                e.$3,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  color: Colors.grey.shade500,
                ),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              '提示：命令中含空格的值用引号包裹，\n'
              '如 --bind "192.168.1.100"',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }
}
