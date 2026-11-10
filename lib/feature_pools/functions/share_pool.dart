import 'package:share_plus/share_plus.dart';

import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../../constants/endpoints.dart';

/// Members share a pool (to WhatsApp, mostly): the server hands back a short
/// link and a ready-made message.
Future<ApiResult<void>> sharePool(ApiClient api, String poolId) async {
  final response = await api.get('${Endpoints.pool(poolId)}/share');
  final result = response.parse((d) => (d! as Map)['message'] as String);
  if (!result.ok) return ApiResult.failed(result.message!, result.code);
  await SharePlus.instance.share(ShareParams(text: result.value));
  return const ApiResult.ok(null);
}
