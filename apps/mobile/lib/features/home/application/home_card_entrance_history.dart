import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../couple/application/couple_controller.dart';
import '../../profile/application/profile_controller.dart';

final homeCardEntranceHistoryProvider = Provider<HomeCardEntranceHistory>((
  ref,
) {
  ref.watch(profileControllerProvider.select((state) => state.value?.id));
  ref.watch(coupleControllerProvider.select((state) => state.value?.id));
  return HomeCardEntranceHistory();
});

class HomeCardEntranceHistory {
  final _presented = <String>{};

  bool hasPresented(String identity) => _presented.contains(identity);

  void markPresented(String identity) {
    _presented.add(identity);
    if (_presented.length > 256) _presented.remove(_presented.first);
  }
}
