import '../../common/models/budget.dart';
import '../../common/models/drink_category.dart';

/// What the user has answered so far.
class OnboardingDraft {
  DateTime? dateOfBirth;
  bool acceptedTerms = false;
  final Set<DrinkCategory> categories = {};
  final List<String> brands = [];
  Budget? budget;

  Map<String, dynamic> toJson() {
    final dob = dateOfBirth!;
    String two(int n) => n.toString().padLeft(2, '0');
    return {
      'dateOfBirth': '${dob.year}-${two(dob.month)}-${two(dob.day)}',
      'acceptedTerms': acceptedTerms,
      'favouriteCategories': [for (final c in categories) c.wire],
      'favouriteBrands': brands,
      'budget': budget!.wire,
    };
  }
}
