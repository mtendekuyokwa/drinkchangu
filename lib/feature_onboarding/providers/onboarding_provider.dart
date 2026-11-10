import 'package:flutter/foundation.dart';

import '../../common/functions/api_client.dart';
import '../../common/models/budget.dart';
import '../../common/models/drink_category.dart';
import '../../common/models/me.dart';
import '../../constants/app_sizes.dart';
import '../functions/current_location.dart';
import '../functions/onboarding_api.dart';
import '../models/onboarding_draft.dart';

/// The three onboarding steps: birthday, drinks, usual share + location.
class OnboardingProvider extends ChangeNotifier {
  OnboardingProvider({required ApiClient api, required this.locate})
    : _api = OnboardingApi(api);

  static const int steps = 3;

  final OnboardingApi _api;
  final Future<LocationResult> Function() locate;
  final OnboardingDraft draft = OnboardingDraft();

  int _step = 1;
  bool _busy = false;

  int get step => _step;
  bool get busy => _busy;

  void next() {
    if (_step < steps) {
      _step++;
      notifyListeners();
    }
  }

  /// False when already on the first step.
  bool back() {
    if (_step == 1) return false;
    _step--;
    notifyListeners();
    return true;
  }

  void setBirthday(DateTime? date) {
    draft.dateOfBirth = date;
    notifyListeners();
  }

  void setAcceptedTerms(bool value) {
    draft.acceptedTerms = value;
    notifyListeners();
  }

  void toggleCategory(DrinkCategory category) {
    if (!draft.categories.remove(category)) draft.categories.add(category);
    notifyListeners();
  }

  void toggleBrand(String brand) {
    final name = brand.trim();
    if (name.isEmpty) return;
    if (!draft.brands.remove(name) &&
        draft.brands.length < AppSizes.maxFavouriteBrands) {
      draft.brands.add(name);
    }
    notifyListeners();
  }

  void setBudget(Budget budget) {
    draft.budget = budget;
    notifyListeners();
  }

  /// Reads the location and saves everything. Answers the updated account,
  /// or an error sentence.
  Future<({Me? me, String? error})> finish() async {
    _busy = true;
    notifyListeners();
    try {
      final location = await locate();
      final at = location.at;
      if (at == null) return (me: null, error: location.error);
      final result = await _api.finish(draft, at);
      return (me: result.value, error: result.message);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}
