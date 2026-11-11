import 'package:flutter/foundation.dart';

import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../functions/pools_api.dart';
import '../models/pool_detail.dart';

/// One pool on the details screen, and what you can do to it.
class PoolProvider extends ChangeNotifier {
  PoolProvider({
    required ApiClient api,
    required this.poolId,
    PoolDetail? initial,
    this.shareCode,
  }) : _api = PoolsApi(api),
       _pool = initial;

  final PoolsApi _api;
  final String poolId;

  /// Set when the pool was opened from a share link; the join says so.
  final String? shareCode;

  PoolDetail? _pool;
  bool _loading = false;
  bool _busy = false;
  String? _error;

  PoolDetail? get pool => _pool;
  bool get loading => _loading;

  /// A join, pledge change, leave or stop is in flight.
  bool get busy => _busy;
  String? get error => _error;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    final result = await _api.detail(poolId);
    _loading = false;
    if (result.ok) {
      _pool = result.value;
    } else {
      _error = result.message;
    }
    notifyListeners();
  }

  Future<ApiResult<PoolDetail>> join(int pledgeMwk) =>
      _act(() => _api.join(poolId, pledgeMwk, shareCode: shareCode));

  Future<ApiResult<PoolDetail>> changePledge(int pledgeMwk) =>
      _act(() => _api.changePledge(poolId, pledgeMwk));

  Future<ApiResult<PoolDetail>> stop(String? reason) =>
      _act(() => _api.stop(poolId, reason: reason));

  Future<ApiResult<void>> leave() async {
    _busy = true;
    notifyListeners();
    final result = await _api.leave(poolId);
    _busy = false;
    notifyListeners();
    if (result.ok) await load();
    return result;
  }

  Future<ApiResult<PoolDetail>> _act(
    Future<ApiResult<PoolDetail>> Function() call,
  ) async {
    _busy = true;
    notifyListeners();
    final result = await call();
    _busy = false;
    if (result.ok) _pool = result.value;
    notifyListeners();
    return result;
  }
}
