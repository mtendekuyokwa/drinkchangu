import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/functions/app_services.dart';
import '../../common/widgets/avatar.dart';
import '../../common/widgets/circle_icon_button.dart';
import '../../common/widgets/ink_button.dart';
import '../../common/widgets/load_error.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../../feature_pools/functions/share_pool.dart';
import '../../feature_pools/models/pool_detail.dart';
import '../functions/crews_api.dart';
import '../models/crew.dart';

/// "Bring your crew": invite friends into a pool (they skip the deck), or
/// send the link to people who aren't on the app yet.
class BringCrewScreen extends StatefulWidget {
  const BringCrewScreen({super.key, required this.pool});

  final PoolDetail pool;

  static Future<void> open(BuildContext context, {required PoolDetail pool}) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => BringCrewScreen(pool: pool)),
      );

  @override
  State<BringCrewScreen> createState() => _BringCrewScreenState();
}

class _BringCrewScreenState extends State<BringCrewScreen> {
  late final CrewsApi _api = CrewsApi(context.read<AppServices>().api);
  List<Friend>? _friends;
  String? _error;
  final Set<String> _invited = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await _api.friends();
    if (!mounted) return;
    final inPool = {for (final m in widget.pool.members) m.person.id};
    setState(() {
      _friends = result.value
          ?.where((f) => !inPool.contains(f.person.id))
          .toList();
      _error = result.message;
    });
  }

  Future<void> _invite(Friend friend) async {
    final result = await _api.invite(widget.pool.card.id, [friend.person.id]);
    if (!mounted) return;
    if (result.ok) {
      setState(() => _invited.add(friend.person.id));
    } else {
      showSnack(context, result.message!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final friends = _friends;
    final card = widget.pool.card;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.gutter,
                AppSizes.section,
                AppSizes.gutter,
                0,
              ),
              child: Row(
                children: [
                  CircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: Strings.back,
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      card.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.gutter,
                  22,
                  AppSizes.gutter,
                  20,
                ),
                children: [
                  const Text.rich(
                    TextSpan(
                      style: TextStyle(
                        fontSize: 40,
                        height: 1.05,
                        letterSpacing: -1.5,
                        fontWeight: FontWeight.w300,
                        color: AppTheme.soft,
                      ),
                      children: [
                        TextSpan(text: '${Strings.bringYour} '),
                        TextSpan(
                          text: Strings.crew,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    Strings.bringCrewBody,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: AppTheme.muted,
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (friends == null)
                    _error != null
                        ? LoadError(message: _error!, onRetry: _load)
                        : const Center(
                            child: CircularProgressIndicator(
                              color: AppTheme.ink,
                            ),
                          )
                  else if (friends.isEmpty)
                    const Text(
                      Strings.noFriendsYet,
                      style: TextStyle(color: AppTheme.muted),
                    )
                  else
                    Material(
                      color: AppTheme.card,
                      borderRadius: BorderRadius.circular(26),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (final f in friends)
                            ListTile(
                              leading: Avatar(
                                name: f.person.name,
                                photoUrl: f.person.photoUrl,
                                size: 40,
                                ringWidth: 0,
                              ),
                              title: Text(
                                f.person.firstName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                Strings.drankTogether(f.poolsTogether),
                              ),
                              trailing: _invited.contains(f.person.id)
                                  ? const Text(
                                      Strings.invited,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.muted,
                                      ),
                                    )
                                  : FilledButton(
                                      onPressed: () => _invite(f),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppTheme.lime,
                                        foregroundColor: AppTheme.ink,
                                        shape: const StadiumBorder(),
                                      ),
                                      child: const Text(
                                        Strings.addFriend,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 18),
                  const Text(
                    Strings.sendLink,
                    style: TextStyle(fontSize: 13, color: AppTheme.muted),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.gutter,
                0,
                AppSizes.gutter,
                16,
              ),
              child: InkButton(
                label: Strings.shareLink,
                icon: Icons.ios_share_rounded,
                onPressed: () async {
                  final result = await sharePool(
                    context.read<AppServices>().api,
                    card.id,
                  );
                  if (context.mounted && !result.ok) {
                    showSnack(context, result.message!);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
