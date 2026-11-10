import 'package:flutter/foundation.dart';

import '../../common/functions/api_client.dart';
import '../functions/pools_api.dart';
import '../models/my_pools.dart';

class MyPoolsProvider extends ChangeNotifier {
  MyPoolsProvider({required ApiClient api}) : _api = PoolsApi(api);

  final PoolsApi _api;
  MyPools? _pools;
  bool _loading = false;
  String? _error;

  MyPools? get pools => _pools;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    final result = await _api.mine();
    _loading = false;
    if (result.ok) {
      _pools = result.value;
    } else {
      _error = result.message;
    }
    notifyListeners();
  }
}
