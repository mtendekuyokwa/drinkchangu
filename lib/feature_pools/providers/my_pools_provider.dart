import 'package:flutter/foundation.dart';

import '../../common/functions/api_client.dart';
import '../../feature_crews/functions/crews_api.dart';
import '../../feature_crews/models/crew.dart';
import '../functions/pools_api.dart';
import '../models/my_pools.dart';

class MyPoolsProvider extends ChangeNotifier {
  MyPoolsProvider({required ApiClient api})
    : _api = PoolsApi(api),
      _crews = CrewsApi(api);

  final PoolsApi _api;
  final CrewsApi _crews;

  Future<void> decline(Invite invite) async {
    await _crews.declineInvite(invite.card.id);
    await load();
  }

  MyPools? _pools;
  List<Invite> _invites = const [];
  bool _loading = false;
  String? _error;

  MyPools? get pools => _pools;

  /// Pools friends invited you to, still open to join.
  List<Invite> get invites => _invites;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    final (result, invites) = await (_api.mine(), _crews.invites()).wait;
    _invites = invites.value ?? const [];
    _loading = false;
    if (result.ok) {
      _pools = result.value;
    } else {
      _error = result.message;
    }
    notifyListeners();
  }
}
