/// "Good morning" until noon, "Good afternoon" until 5 pm, then "Good evening".
String greetingFor(DateTime now) {
  if (now.hour >= 5 && now.hour < 12) return 'Good morning';
  if (now.hour >= 12 && now.hour < 17) return 'Good afternoon';
  return 'Good evening';
}

/// The short message on the progress card, from how much of today is done.
String progressMessage({required int done, required int total}) {
  if (total == 0) return 'Nothing planned today';
  final share = done / total;
  if (share >= 1) return 'All done for today. Well done!';
  if (share >= 0.8) return "Great, today's plan is almost done";
  if (share >= 0.5) return 'Good progress, keep going';
  if (share > 0) return 'Nice start, keep it up';
  return "Today's plan is ready. Let's begin";
}

/// "+1 task" or "+5 tasks".
String moreTasksLabel(int count) => '+$count ${count == 1 ? 'task' : 'tasks'}';
