/// Every user-facing sentence, in one place.
class Strings {
  static const String appName = 'Drinkchangu';

  // Errors
  static const String somethingWentWrong = 'Something went wrong. Try again.';
  static const String unexpectedResponse =
      'The app needs an update to talk to the server.';
  static const String tryAgain = 'Try again';
  static const String notInDemo = "That isn't in the demo yet.";
  static const String demoBadge = 'Demo data';

  // Sign-in
  static const String welcomeLight = 'Pool it.';
  static const String welcomeBold = 'Pour it.';
  static const String welcomeBody =
      'Find people nearby who want the same bottle, chip in together, and drink it together.';
  static const String welcomeStickerPools = 'Pools tonight';
  static const String welcomeStickerChipIn = 'You chip in';
  static const String welcomeStickerDrinks = 'Everyone drinks';
  static const String adultsOnly = '18+';
  static const String continueWithGoogle = 'Continue with Google';
  static const String adultsOnlyNote =
      'For adults 18+ only. Drink responsibly and never drive after.';
  static const String googleUnavailable =
      "Google sign-in isn't available on this device.";
  static const String signInFailed = "Couldn't sign you in. Try again.";
  static const String signOut = 'Sign out';

  // Onboarding
  static const String back = 'Back';
  static const String continueLabel = 'Continue';
  static String stepOf(int step, int total) => '$step of $total';
  static const String birthdayLight = "When's your";
  static const String birthdayBold = 'birthday?';
  static const String birthdayBody =
      'Drinkchangu is for adults only. Your age shows on your profile, but your birthday never does.';
  static const String day = 'Day';
  static const String month = 'Month';
  static const String year = 'Year';
  static String ageWelcome(int age) => "You're $age. Welcome in.";
  static const String underAge = 'Drinkchangu is for 18 and over.';
  static const String notADate = "That date doesn't exist.";
  static const String termsConsent =
      "I confirm I'm 18 or older and agree to the terms. If I verify, my ID will be checked against this date.";
  static const String drinksLight = 'What do you';
  static const String drinksBold = 'drink?';
  static const String drinksBody =
      "We'll ping you when someone nearby starts a pool for one of these.";
  static const String brandsPrompt = 'Any favourite brands? ';
  static const String optional = 'Optional';
  static const String otherBrand = '+ Other';
  static const String brandHint = 'Brand name';
  static const String add = 'Add';
  static String drinksSummary(int drinks, int brands) =>
      '$drinks ${drinks == 1 ? 'drink' : 'drinks'} · $brands ${brands == 1 ? 'brand' : 'brands'}';
  static const String pickADrink = 'Pick at least one';
  static const List<String> suggestedBrands = [
    "Gordon's",
    'Carlsberg',
    'Malawi Gin',
    'Jameson',
    'Kuche Kuche',
    'Castle',
  ];
  static const String shareLight = 'Your usual';
  static const String shareBold = 'share';
  static const String shareBody =
      'Roughly what you put in per round. Pools in your range show up first.';
  static String radiusAround(int km) => '$km km around you';
  static const String locationPrivacy =
      'Location finds pools near you. Other people never see where you are, only the venue.';
  static const String allowLocationAndStart = 'Allow location & start';
  static const String locationNeeded =
      'Drinkchangu needs your location to find pools near you. Allow it in Settings.';
  static const String locationOff = 'Turn on location to find pools near you.';
  static const String pickABudget = 'Pick your usual share';

  // Shell
  static const String navDiscover = 'Discover';
  static const String navPools = 'My pools';
  static const String navMood = 'Mood';
  static const String navAlerts = 'Alerts';
  static const String navProfile = 'Profile';
}
