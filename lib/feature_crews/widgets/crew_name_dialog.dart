import 'package:flutter/material.dart';

import '../../common/widgets/text_prompt.dart';
import '../../constants/strings.dart';

Future<String?> askCrewName(BuildContext context) => showTextPrompt(
  context,
  title: Strings.crewName,
  hint: Strings.crewNameHint,
  maxLength: 40,
  capitalization: TextCapitalization.words,
);
