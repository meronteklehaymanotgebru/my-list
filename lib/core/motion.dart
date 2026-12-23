import 'package:flutter/widgets.dart';

/// How long an animation lasts. It is zero when the phone's "remove
/// animations" setting is on, so every animation in the app goes through here.
Duration motionDuration(BuildContext context, Duration normal) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : normal;

/// The length of the small animations (ticking a task, scrolling to the top).
const Duration shortMotion = Duration(milliseconds: 200);
