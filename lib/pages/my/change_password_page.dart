import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';
import '../../core/exceptions.dart';
import '../../services/auth_service.dart';

class ChangePasswordPage extends ConsumerStatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  ConsumerState<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends ConsumerState<ChangePasswordPage> {
  final _oldCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _submitting = false;

  static final _pwdRegex =
      RegExp(r'(?=.*[A-Z])(?=.*[a-z])(?=.*[0-9])(?=.*[~!@#\$%^&*_.]).{8,}');

  @override
  void dispose() {
    _oldCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final oldPwd = _oldCtrl.text;
    final newPwd = _newCtrl.text;
    final confirmPwd = _confirmCtrl.text;
    if (oldPwd.isEmpty) return _toast('原密码不能为空');
    if (newPwd.isEmpty) return _toast('修改密码不能为空');
    if (!_pwdRegex.hasMatch(newPwd)) {
      return _toast('密码由8位数字、大小写字母和特殊字符组成！');
    }
    if (newPwd != confirmPwd) return _toast('修改密码和确认密码不一致');

    setState(() => _submitting = true);
    try {
      final user = ref.read(userInfoProvider);
      final username = (user['username'] ?? '').toString();
      await ref.read(authServiceProvider).updatePassword(
            oldPassword: oldPwd,
            newPassword: newPwd,
            confirmPassword: confirmPwd,
            username: username,
          );
      if (!mounted) return;
      _toast('修改成功');
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      if (context.canPop()) context.pop();
    } on ApiException catch (e) {
      _toast('修改失败：${e.message}');
    } catch (e) {
      _toast('修改失败：$e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(title: const Text('修改密码')),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _PwdField(label: '原密码', hint: '请输入原密码', controller: _oldCtrl),
                const Divider(height: 1, color: Color(0xFFF0F0F0)),
                _PwdField(label: '修改密码', hint: '请输入修改密码', controller: _newCtrl),
                const Divider(height: 1, color: Color(0xFFF0F0F0)),
                _PwdField(
                    label: '确认密码', hint: '请输入确认密码', controller: _confirmCtrl),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6)),
                    ),
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('确认'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PwdField extends StatefulWidget {
  const _PwdField({
    required this.label,
    required this.hint,
    required this.controller,
  });
  final String label;
  final String hint;
  final TextEditingController controller;

  @override
  State<_PwdField> createState() => _PwdFieldState();
}

class _PwdFieldState extends State<_PwdField> {
  bool _obscure = true;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 88,
          child: Text(
            widget.label,
            style: const TextStyle(fontSize: 15, color: Color(0xFF333333)),
          ),
        ),
        Expanded(
          child: TextField(
            controller: widget.controller,
            obscureText: _obscure,
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: const TextStyle(color: Color(0xFFBBBBBB)),
              border: InputBorder.none,
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
