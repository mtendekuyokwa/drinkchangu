import 'package:flutter/foundation.dart';

import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../functions/till_api.dart';
import '../models/till.dart';

class TillProvider extends ChangeNotifier {
  TillProvider({required ApiClient api, required this.poolId})
    : _api = TillApi(api);

  final TillApi _api;
  final String poolId;
  Till? _till;
  bool _busy = false;
  String? _error;

  Till? get till => _till;
  bool get busy => _busy;
  String? get error => _error;

  Future<void> load() async {
    final result = await _api.get(poolId);
    if (result.ok) {
      _till = result.value;
      _error = null;
    } else {
      _error = result.message;
    }
    notifyListeners();
  }

  Future<ApiResult<Till>> arrive() => _act(() => _api.arrive(poolId));
  Future<ApiResult<Till>> setPrice(int mwk) =>
      _act(() => _api.setPrice(poolId, mwk));
  Future<ApiResult<Till>> resolve(TillOption option) =>
      _act(() => _api.resolve(poolId, option));
  Future<ApiResult<Till>> paid() => _act(() => _api.paid(poolId));

  Future<ApiResult<Till>> _act(Future<ApiResult<Till>> Function() call) async {
    _busy = true;
    notifyListeners();
    final result = await call();
    _busy = false;
    if (result.ok) _till = result.value;
    notifyListeners();
    return result;
  }
}
