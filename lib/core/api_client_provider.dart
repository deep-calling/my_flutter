import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';
import 'app_state.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(
    getToken: () => ref.read(tokenProvider),
    onAuthClear: () {
      ref.read(appStateProvider).clearAuth();
    },
  );
  return client;
});
