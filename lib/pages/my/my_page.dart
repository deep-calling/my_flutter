import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';

class MyPage extends ConsumerWidget {
  const MyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userInfoProvider);
    final realname = (user['realname'] ?? user['username'] ?? '未登录').toString();
    final orgName = (user['orgCodeTxt'] ?? user['departIds'] ?? '').toString();
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      body: Stack(
        children: [
          Column(
            children: [
              Container(
                width: double.infinity,
                height: 230,
                color: primary,
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircleAvatar(
                      radius: 36,
                      backgroundColor: Colors.white,
                      child: Icon(Icons.person,
                          size: 44, color: Colors.blueGrey),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      realname,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (orgName.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        orgName,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          Positioned.fill(
            top: 210,
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFFF6F6F8),
              ),
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(15)),
                    ),
                    padding: const EdgeInsets.only(top: 20),
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.lock_outline),
                          title: const Text('密码修改'),
                          trailing: const Icon(Icons.chevron_right,
                              color: Color(0xFFBBBBBB)),
                          onTap: () => context.push('/my/change_password'),
                        ),
                        const Divider(
                            height: 1,
                            indent: 16,
                            endIndent: 16,
                            color: Color(0xFFF0F0F0)),
                        ListTile(
                          leading: const Icon(Icons.info_outline),
                          title: const Text('关于我们'),
                          trailing: const Icon(Icons.chevron_right,
                              color: Color(0xFFBBBBBB)),
                          onTap: () => context.push('/my/about'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    color: Colors.white,
                    child: InkWell(
                      onTap: () async {
                        await ref.read(appStateProvider).clearAuth();
                        if (!context.mounted) return;
                        context.go('/login');
                      },
                      child: Container(
                        height: 52,
                        alignment: Alignment.center,
                        child: const Text(
                          '退出登录',
                          style: TextStyle(
                            fontSize: 16,
                            color: Color(0xFF2979FF),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
