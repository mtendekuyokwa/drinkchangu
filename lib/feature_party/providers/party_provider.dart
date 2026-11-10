import 'package:flutter/foundation.dart';

import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../functions/party_api.dart';
import '../models/party.dart';

class PartyProvider extends ChangeNotifier {
  PartyProvider({required ApiClient api, required this.partyId})
    : _api = PartyApi(api);

  final PartyApi _api;
  final String partyId;
  Party? _party;
  bool _busy = false;
  String? _error;

  Party? get party => _party;
  bool get busy => _busy;
  String? get error => _error;

  Future<void> load() async {
    final result = await _api.detail(partyId);
    if (result.ok) {
      _party = result.value;
      _error = null;
    } else {
      _error = result.message;
    }
    notifyListeners();
  }

  Future<ApiResult<void>> setOpenToJoin(bool open) =>
      _act(() => _api.setOpenToJoin(partyId, open));
  Future<ApiResult<void>> round({
    required String venuePriceId,
    required int pledgeMwk,
  }) => _act(
    () => _api.round(partyId, venuePriceId: venuePriceId, pledgeMwk: pledgeMwk),
  );
  Future<ApiResult<void>> confirm(String poolId) =>
      _act(() => _api.confirm(partyId, poolId));
  Future<ApiResult<void>> decline(String poolId) =>
      _act(() => _api.decline(partyId, poolId));
  Future<ApiResult<void>> end() => _act(() => _api.end(partyId));
  Future<ApiResult<void>> leave() => _act(() => _api.leave(partyId));

  /// Runs [call], then reloads the party so every change shows.
  Future<ApiResult<void>> _act(
    Future<ApiResult<Object?>> Function() call,
  ) async {
    _busy = true;
    notifyListeners();
    final result = await call();
    if (result.ok) await load();
    _busy = false;
    notifyListeners();
    return result.ok
        ? const ApiResult.ok(null)
        : ApiResult.failed(result.message!, result.code);
  }
}
