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

  // Discover
  static const String goodMorning = 'Good morning';
  static const String goodAfternoon = 'Good afternoon';
  static const String goodEvening = 'Good evening';
  static String withinKm(int km) => 'Pools within $km km';
  static const String findYour = 'Find your';
  static const String round = 'round';
  static const String swipe = 'Swipe';
  static const String toJoin = 'to join';
  static const String tonightTag = 'Tonight';
  static const String liveParty = 'Live party';
  static String liveRound(int round) => 'Live party · round $round';
  static String percentFull(int pct) => '$pct% full';
  static const String verifiedOnly = 'Verified only';
  static const String stampIn = "I'M IN";
  static const String stampNext = 'NEXT';
  static const String mwkPledgedHint = 'MWK pledged · chip in any amount';
  static String goingOf(int count, int max) => '$count of $max going';
  static String crewStars(String average) => 'crew ★ $average';
  static const String privatePlace = 'a private place';
  static const String skipPool = 'Skip, swipe left';
  static const String joinPool = 'Join, swipe right';
  static String positionDetails(int position, int total) =>
      '$position of $total · details';
  static const String filters = 'Filters';
  static const String refresh = 'Refresh';
  static const String deckEmptyLight = 'Nothing pouring';
  static const String deckEmptyBold = 'nearby yet';
  static const String deckEmptyBody =
      'Start a pool and people nearby will see it first.';
  static const String startAPool = 'Start a pool';
  static const String moodAll = 'Everything';

  // Join
  static const String chipIn = 'Chip in';
  static const String howMuch = 'how much?';
  static String stillNeeded(String amount) => '$amount MWK still needed';
  static const String fillTheGlass = 'Fill the glass';
  static const String evenShare = 'Even share';
  static const String lowerPledge = 'Lower pledge';
  static const String raisePledge = 'Raise pledge';
  static const String imIn = "I'm in";
  static String freeToBackOut(String time) =>
      'You can back out for free until $time.';
  static String youreIn(String drink) => "You're in. $drink is on.";
  static String joiningPool(String drink, String when) =>
      "You're joining $drink · $when";
  static const String joinAs = 'Join as';
  static const String verifiedQ = 'verified?';
  static const String verifiedOnlyLight = 'Verified';
  static const String verifiedOnlyBold = 'people only';
  static String verifiedInPool(int verified, int count) =>
      '$verified of $count people in this pool are verified. Hosts trust verified people more.';
  static const String perkFirst = 'Show up first in decks and get alerts first';
  static const String perkVerifiedPools = 'Join verified-only pools';
  static const String perkQuick = 'Takes about 2 minutes: any ID and a selfie';
  static const String verifyThenJoin = 'Verify, then join';
  static const String spotHeld = 'Then come back to this pool';
  static const String joinAnyway = 'Join anyway, unverified';
  static const String lockedBody =
      'The host only takes verified people for this one.';

  static const String verificationSoon =
      'Verification opens from your profile badge.';

  // Pool details
  static const String poolChat = 'Pool chat';
  static const String share = 'Share';
  static String ofTotalMwk(String total) => 'of $total MWK';
  static String spotsLeft(int n) => n == 1 ? '1 spot left' : '$n spots left';
  static const String noSpotsLeft = 'No spots left';
  static String toFill(String amount) => '$amount to fill the glass';
  static const String glassFull = 'Glass is full';
  static const String meetAndPay = 'Meet up and pay together';
  static String drinksAt(String distance) => 'Drinks · $distance';
  static const String drinksHere = 'Drinks right here';
  static const String privateAddressHidden = 'A private place';
  static const String privateAddressHint = 'The address shows once you join';
  static const String the = 'The';
  static const String crew = 'crew';
  static String crewCount(int count, int max, int verified) =>
      '$count of $max · $verified verified';
  static const String you = 'You';
  static const String host = 'Host';
  static const String cohost = 'Co-host';
  static const String yourPledge = 'Your pledge';
  static const String change = 'Change';
  static const String changePledge = 'Change pledge';
  static const String save = 'Save';
  static const String openChat = 'Open the chat';
  static const String leavePool = 'Leave pool';
  static String leaveLate(String time) =>
      'Leaving now counts as a late leave (free until $time).';
  static const String leaveConfirm = 'Leave this pool?';
  static const String leaveBody =
      'Your pledge is dropped and the crew gets a notification.';
  static const String leave = 'Leave';
  static const String stay = 'Stay';
  static const String leftPool = "You've left the pool.";
  static const String stopPool = 'Stop pool';
  static const String youreHosting = "You're hosting";
  static const String stopThis = 'Stop this';
  static const String poolQ = 'pool?';
  static String stopBody(int people) =>
      "All $people ${people == 1 ? 'person gets' : 'people get'} a notification straight away. No money has changed hands, so there's nothing to refund.";
  static const String stopReasonPrompt = 'Reason (optional, shown to the crew)';
  static const Map<String, String> stopReasons = {
    'PLANS_CHANGED': 'Plans changed',
    'NOT_ENOUGH_PEOPLE': 'Not enough people',
    'VENUE_CLOSED': 'Venue closed',
    'SOMETHING_CAME_UP': 'Something came up',
  };
  static const String stopNow = 'Stop pool now';
  static const String keepGoing = 'Keep it going';
  static const String poolStopped = 'This pool was stopped';
  static const String poolEnded = 'This pool has ended';
  static String shareMessage(String drink, String when, String url) =>
      "I'm pooling for $drink, $when. Chip in: $url";

  // Funded
  static const String funded = 'FUNDED';
  static const String glass = 'Glass';
  static const String fullBang = 'full!';
  static String fundedBody(String amount, int people, String drink) =>
      '$amount MWK pledged by $people of you.\n$drink is happening.';
  static String meetAt(String place) => 'Meet at $place';
  static const String payAtTill = 'Pay at the till together';
  static String payThenOn(String place) => 'Pay at the till, then on to $place';
  static const String close = 'Close';

  // My pools
  static const String my = 'My';
  static const String pools = 'pools';
  static String comingUp(int n) => 'Coming up · $n';
  static String hosting(int n) => 'Hosting · $n';
  static const String past = 'Past';
  static const String liveNow = 'Live now';
  static String roundSummary(int round, String drink, int pct) =>
      'Round $round · $drink · $pct% full';
  static String poolProgress(int pct, int count, int max) =>
      '$pct% full · $count of $max going';
  static String showedUp(int showed, int total) =>
      "You've shown up to $showed of $total";
  static const String nothingComingUp =
      'Nothing coming up. Swipe right on a pool, or start your own.';
  static const String notHosting =
      "You're not hosting anything. Tap Mood to start a pool.";
  static const String noPast = 'Pools you finish show up here.';

  // Mood
  static const String clearMood = 'Show everything';
  static const String whatsThe = "What's the";
  static const String mood = 'mood';
  static const String tonightQ = 'tonight?';
  static String picked(int n) => '$n picked';
  static String poolsCount(int n) =>
      n == 0 ? 'None yet' : (n == 1 ? '1 pool' : '$n pools');
  static const String when = 'When';
  static const String myShare = 'My share';
  static String showPools(int n) => n == 0
      ? 'Nothing matches yet'
      : (n == 1 ? 'Show me 1 pool' : 'Show me $n pools');
  static const String showPoolsHint = 'Swipe right on the ones you like';
  static const String orStartMyOwn = 'or ';
  static const String startMyOwnPool = 'start my own pool';

  // Start a pool
  static String inTheMoodFor(String drink) =>
      'In the mood for ${drink.toLowerCase()}';
  static const String startA = 'Start a';
  static const String pool = 'pool';
  static const String priceConfirmed = 'Price confirmed';
  static const String priceUnconfirmed = 'Price not confirmed yet';
  static const String buyAt = 'Buy at';
  static const String drinkAt = 'Drink at';
  static const String samePlace = 'Same place';
  static const String aVenue = 'A venue';
  static const String privatePlaceOption = 'Private';
  static const String pickVenue = 'Pick a venue';
  static const String addressHint = 'Address, e.g. House 12, Area 47 Sector 3';
  static const String privateNeedsVerified =
      'Private places are for verified people only.';
  static const String inOneHour = 'In 1 hr';
  static String tonightAt(String time) => 'Tonight $time';
  static const String pickTime = 'Pick time';
  static const String maxPeople = 'Max people';
  static const String fewer = 'Fewer';
  static const String more = 'More';
  static const String youChipIn = 'You chip in';
  static const String youChipInMwk = 'You chip in (MWK)';
  static const String verifiedPeopleOnly = 'Verified people only';
  static const String lockedForUnverified = 'Unverified people see it locked';
  static const String postPool = 'Post pool';
  static const String pickDrink = 'Pick a drink';
  static const String noVenuesNearby = 'No prices listed near you yet.';
  static const String meetupTooSoon =
      'Pick a time at least 15 minutes from now.';
  static const String meetupTooFar = 'Pools can be planned up to 3 days ahead.';
  static const String needAddress =
      'Add the address (people see it once they join).';
  static const String needVenue = 'Pick where you will drink.';
  static const String pledgeTooHigh =
      'Chip in something, but not more than the drink costs.';
  static const String poolPosted =
      'Pool posted. People nearby can swipe on it now.';
  static const String everything = 'Everything';

  // Verification
  static const String unverified = 'Unverified';
  static const String pendingReview = 'Being checked';
  static const String verified = 'Verified';
  static const String getVerifiedLink = 'Unverified · get verified →';
  static const String pendingLink = 'Being checked · usually within a day';
  static const String rejectedLink = 'Not verified · try again →';
  static const String get = 'Get';
  static const String verifiedComma = 'verified,';
  static const String getBetter = 'get better';
  static const String matches = 'matches';
  static const String perkDeckFirst = 'Your pools show up first in decks';
  static const String perkJoinVerified = 'Join verified-only pools';
  static const String perkAlertsFirst = 'Get drink alerts before everyone else';
  static const String step1 = 'Step 1';
  static const String step2 = 'Step 2';
  static const String anyId = 'Any ID';
  static const String uploadOrPhoto = 'Upload or take a photo';
  static const String liveSelfie = 'Live selfie';
  static const String cameraOnly = 'Camera only, no gallery';
  static const String reviewNote =
      "A real person checks it, usually within a day. We delete your photos once they've been checked and keep only the result.";
  static const String addMyId = 'Add my ID';
  static const String takeMySelfie = 'Take my selfie';
  static const String sendForReview = 'Send for review';
  static const String notNow = 'Not now';
  static const String idAdded = 'ID added';
  static const String takePhoto = 'Take a photo';
  static const String chooseFromGallery = 'Choose from gallery';
  static const String selfieLight = 'Look straight';
  static const String selfieBold = 'at the camera';
  static const String selfieBody =
      "Selfies have to be taken live, so you can't pick one from your gallery. Good light helps.";
  static const String takeSelfie = 'Take selfie';
  static const String uploadFailed =
      "Couldn't upload the photo. Check your connection and try again.";
  static const String checkingLight = "We're";
  static const String checkingBold = 'checking';
  static const String checkingBody =
      "A real person is comparing your ID and selfie. You'll get a notification when it's done, usually within a day.";
  static const String verifiedLight = "You're";
  static const String verifiedBold = 'verified';
  static const String verifiedBody =
      'Your pools show up first, verified-only pools are open to you, and your photos have been deleted.';
  static const String done = 'Done';
  static const Map<String, String> rejectReasons = {
    'ID_UNREADABLE':
        "We couldn't read your ID. Try a sharper photo in good light.",
    'FACE_MISMATCH': "Your selfie didn't match the ID photo.",
    'DOB_MISMATCH': "The birthday on your ID didn't match your profile.",
    'UNDER_AGE': 'Drinkchangu is for 18 and over.',
    'NOT_LIVE':
        'The selfie has to be taken live, not a photo of a photo or screen.',
    'OTHER': "We couldn't verify you this time.",
  };

  // Profile
  static const String edit = 'Edit';
  static const String showedUpStat = 'showed up';
  static const String poolsJoined = 'pools joined';
  static String fromRatings(int n) =>
      n == 1 ? 'from 1 rating' : 'from $n ratings';
  static const String noRatingsYet = 'no ratings yet';
  static const String drinks = 'Drinks';
  static const String drinkAlerts = 'Drink alerts';
  static const String upToThreeADay = 'Up to 3 a day';
  static const String distance = 'Distance';
  static String km(num km) => '${km.round()} km';
  static const String usualShare = 'Usual share';
  static const String blockedPeople = 'Blocked people';
  static const String unblock = 'Unblock';
  static const String nobodyBlocked = "You haven't blocked anyone.";
  static const String logOut = 'Log out';
  static const String deleteAccount = 'Delete my account';
  static const String deleteTitle = 'Delete your account?';
  static const String deleteBody =
      'Your profile is wiped, pools you host are stopped and you are signed out. This cannot be undone. Type DELETE to confirm.';
  static const String deleteWord = 'DELETE';
  static const String delete = 'Delete';
  static const String cancel = 'Cancel';
  static const String name = 'Name';
  static const String bio = 'About you';
  static const String bioHint =
      'Gin and good playlists. Usually around Area 47 after work.';
  static const String saved = 'Saved';

  // Notifications
  static const String whats = "What's";
  static const String pouring = 'pouring';
  static const String markAllRead = 'Mark all read';
  static const String now = 'Now';
  static const String earlierToday = 'Earlier today';
  static const String older = 'Older';
  static String drinkAlertsToday(int today, int limit) =>
      'Drink alerts: $today of $limit today';
  static const String nothingYet =
      "Nothing yet. When someone nearby starts a pool for your drinks, it shows up here.";
  static String ago(Duration d) => d.inMinutes < 1
      ? 'now'
      : d.inMinutes < 60
      ? '${d.inMinutes}m'
      : d.inHours < 24
      ? '${d.inHours}h'
      : '${d.inDays}d';

  // At the till
  static const String atThe = 'At the';
  static const String till = 'till';
  static const String atTheTill = 'At the till';
  static String hereOf(int here, int total) => '$here of $total here';
  static const String imHere = "I'm here";
  static const String youreHere = "You're here";
  static const String priceCheck = 'Price check';
  static String tillSays(String till, String listed) =>
      'Till says $till, not $listed';
  static String tillDiff(String diff, String each, int people) =>
      "That's $diff more, or +$each each for $people people.";
  static const String tillPriceQ = 'What does the till say?';
  static const String tillPriceHint = 'The price on the till, in MWK';
  static const String setTillPrice = 'Enter till price';
  static const String totalAtTill = 'Total at the till';
  static const String somebodyMissing = 'Someone not coming? Sort it out →';
  static String isntHere(String name) => "$name isn't here yet";
  static String peopleArentHere(int n) => "$n people aren't here yet";
  static String short(String amount) => "We're $amount short";
  static const String hostDecides =
      'The host decides. Everyone sees the choice straight away.';
  static const String optSplit = 'Split it';
  static const String optSplitSub = 'The people here cover the missing share';
  static const String optWait = 'Wait 10 minutes';
  static const String optWaitSub = 'Give them a little longer';
  static const String optStop = 'Stop the pool';
  static const String optStopSub = 'Nobody pays, nothing happens';
  static const String goWithThis = 'Go with this';
  static const String wevePaid = "We've paid";
  static const String wevePaidSub = 'Logs what each person paid';
  static const String waitingForEveryone =
      "Waiting for everyone to tap I'm here";
  static const String paidDone = 'Paid. Enjoy it.';
  static String waitingUntil(String time) => 'Waiting until $time';
  static const String noShow = 'No-show';
  static const String here = 'Here';
  static const String onTheWay = 'On the way';

  // Party
  static const String startTheParty = 'Start the party';
  static const String goToParty = 'Go to the party';
  static const String partyAt = 'Party at';
  static String liveYourRole(String role) => 'Live · $role';
  static const String youreTheHost = "you're the host";
  static const String youreCohost = "you're co-host";
  static const String youreHere2 = "you're here";
  static const String hoursIn = 'hours in';
  static const String hereNow = 'here now';
  static const String roundLabel = 'round';
  static const String openToJoin = 'Open to join';
  static const String openToJoinSub = 'Shows up in decks as a live party';
  static const String coHostCanPost = 'Co-host, can post rounds';
  static const String rounds = 'rounds';
  static String soFar(int n) => '$n so far';
  static String roundAt(int n, String time) => 'Round $n · $time';
  static String roundSuggestedBy(int n) => 'Round $n · suggested';
  static const String finished = 'Finished';
  static const String nextRound = 'NEXT ROUND';
  static const String confirmRound = 'Confirm round';
  static const String suggestRound = 'Suggest a round';
  static const String postRound = 'Post a round';
  static const String endNow = 'End now';
  static const String endPartyQ = 'End the party?';
  static const String endPartyBody =
      'Every round ends and the chat closes. Everyone gets asked how it went.';
  static const String leaveParty = 'Leave the party';
  static const String roundPosted = 'Round posted.';
  static const String roundSuggested = 'Suggested. The host decides.';
  static const String partyOver = 'This party is over.';

  // Check-in
  static const String howWas = 'How was';
  static const String theCrewQ = 'crew?';
  static const String checkinBody =
      'Mark who came and rate them. Ratings are anonymous and show as an average on each profile.';
  static const String came = 'Came';
  static const String rateStars = 'stars';
  static const String sendRatings = 'Send ratings';
  static const String ratingsSent = 'Thanks. Ratings saved.';
  static const String howWasTheCrew = 'How was the crew?';
  static const List<String> starWords = [
    'Not great',
    'Okay',
    'Good',
    'Great',
    'Legends',
  ];

  static const String theLower = 'the';

  // Crews
  static const String yourCrews = 'Your crews';
  static const String your = 'Your';
  static const String crews = 'crews';
  static const String newCrew = '+ New crew';
  static const String lastNight = 'Last night';
  static const String drinkAgainWith = 'Drink again with this crew?';
  static const String allRated4 = 'You all rated each other 4+';
  static const String saveAsCrew = 'Save as a crew';
  static const String crewName = 'Crew name';
  static const String crewNameHint = 'Friday Gin Crew';
  static String crewMeta(int people, String? stars, String? out) =>
      ['$people people', if (stars != null) '★ $stars', ?out].join(' · ');
  static String outAgo(String ago) => 'out $ago ago';
  static const String round2 = 'Round';
  static const String crewPingedFirst =
      'When you start a pool, your crew gets pinged before anyone else nearby.';
  static const String noCrewsYet =
      'No crews yet. Drink with people, rate each other 4+, and save them as a crew.';
  static const String pickFriends = 'Pick friends';
  static const String noFriendsYet =
      "People you've been in a pool with show up here.";
  static String drankTogether(int n) =>
      n == 1 ? 'Drank together once' : 'Drank together $n times';
  static const String createCrew = 'Create crew';
  static const String crewSaved = 'Crew saved.';
  static const String leaveCrew = 'Leave crew';
  static const String deleteCrew = 'Delete crew';
  static const String bringYour = 'Bring your';
  static const String bringCrewBody =
      'Your friends join first. Only the spots left over go out to people nearby.';
  static const String invited = 'Invited';
  static const String addFriend = '+ Add';
  static const String inviteSent = 'Invite sent.';
  static const String sendLink =
      "Friends not on Drinkchangu yet? Send them the link.";
  static const String shareLink = 'Share the link';
  static const String bringCrew = 'Bring your crew';
  static const String invites = 'Invites';
  static String invitedYou(String name) => '$name invited you';
  static const String decline = 'Decline';
  static const String join = 'Join';

  static String withCrew(String name) => 'With $name';

  // Chat
  static const String messageHint = 'Message the crew';
  static const String send = 'Send';
  static const String sendCheers = 'Send cheers';
  static const String cheers = 'Cheers! 🥂';
  static String chatPeople(int n, String when) => '$n people · $when';
  static const String chatEmpty = 'Say hi. Agree where to meet at the till.';
  static const String chatClosed = 'This chat is closed.';
  static const String chatFailed = "Couldn't send. Check your connection.";

  // Safety
  static String showedOf(int showed, int total) =>
      'Showed up $showed of $total';
  static const String report = 'Report';
  static const String block = 'Block';
  static const String reportWhy = "What's wrong?";
  static const Map<String, String> reportReasons = {
    'HARASSMENT': 'Harassment',
    'UNSAFE': 'Made me feel unsafe',
    'NO_SHOW': "Didn't show up",
    'FAKE_PROFILE': 'Fake profile',
    'UNDERAGE': 'Looks under 18',
    'SPAM': 'Spam or scam',
    'OTHER': 'Something else',
  };
  static const String reportNoteHint = 'Anything we should know? (optional)';
  static const String alsoBlock = 'Also block them';
  static const String alsoBlockSub =
      "You won't see each other's pools, invites or alerts.";
  static const String sendReport = 'Send report';
  static const String reportSent = 'Thanks. A person will look at it.';
  static String blockQ(String name) => 'Block $name?';
  static const String blockBody =
      "You won't see each other's pools, invites or alerts. You can unblock from your profile.";
  static const String blocked = 'Blocked.';

  // Add a spot / price
  static const String cantFindIt = "Can't find it? Add a spot";
  static const String addA = 'Add a';
  static const String spot = 'spot';
  static const String venueName = 'Name';
  static const String venueNameHint = 'Kambiri Bar';
  static const String areaHint = 'Area, e.g. Area 18';
  static const String usesWhereYouAre = 'Pinned where you are standing now';
  static const String pricesYouSaw = 'Prices you saw';
  static const String addDrink = '+ Add a drink';
  static const String addPrice = '+ Add a price';
  static const String shownUnverified =
      'Shows as unverified until someone else confirms the price.';
  static const String addSpot = 'Add spot';
  static const String spotAdded = 'Added. Thanks for helping people nearby.';
  static const String drinkNameLabel = 'Drink';
  static const String drinkNameHint = 'Carlsberg, crate of 12';
  static const String sizeMl = 'Size (ml)';
  static const String priceMwk = 'Price (MWK)';
  static const String priceAdded = 'Price added.';
  static const String confirmPrice = 'Confirm';
  static const String confirmPriceHint = 'Seen this price too? Confirm it';
  static const String priceConfirmedThanks = 'Confirmed. Thanks.';
  static const String needVenueName = 'Give the place a name';
  static const Map<String, String> venueTypes = {
    'BAR': 'Bar',
    'SHOP': 'Shop',
    'LODGE': 'Lodge',
  };

  static const String changePhoto = 'Change photo';
  static const String photoUpdated = 'Photo updated.';
  static const String photoFailed = "Couldn't upload the photo. Try again.";
}
