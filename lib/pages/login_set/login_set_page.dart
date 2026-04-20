import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';

class LoginSetPage extends ConsumerStatefulWidget {
  const LoginSetPage({super.key});

  @override
  ConsumerState<LoginSetPage> createState() => _LoginSetPageState();
}

class _LoginSetPageState extends ConsumerState<LoginSetPage> {
  final _ipCtrl = TextEditingController();
  final _portCtrl = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final (ip, port) = await ref.read(appStateProvider).readIpPort();
    if (!mounted) return;
    setState(() {
      _ipCtrl.text = ip;
      _portCtrl.text = port;
    });
  }

  @override
  void dispose() {
    _ipCtrl.dispose();
    _portCtrl.dispose();
    super.dispose();
  }

  Future<void> _onSave() async {
    final ip = _ipCtrl.text.trim().replaceAll(RegExp(r'/+$'), '');
    if (ip.isEmpty) {
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('ip不能为空')));
      return;
    }
    setState(() => _saving = true);
    await ref
        .read(appStateProvider)
        .setIpPort(ip, _portCtrl.text.trim());
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('设置成功')));
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    setState(() => _saving = false);
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('登录配置')),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          children: [
            TextField(
              controller: _ipCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'IP',
                hintText: '请输入ip',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _portCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: '端口',
                hintText: '默认80端口',
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
                onPressed: _saving ? null : _onSave,
                child: const Text('确认'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
