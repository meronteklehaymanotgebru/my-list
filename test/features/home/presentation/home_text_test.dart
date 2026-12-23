import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/home/presentation/home_text.dart';

void main() {
  group('greetingFor', () {
    String at(int hour) => greetingFor(DateTime(2026, 12, 21, hour, 30));

    test('morning from 5 am until noon', () {
      expect(at(5), 'Good morning');
      expect(at(11), 'Good morning');
    });

    test('afternoon from noon until 5 pm', () {
      expect(at(12), 'Good afternoon');
      expect(at(16), 'Good afternoon');
    });

    test('evening from 5 pm, and through the night', () {
      expect(at(17), 'Good evening');
      expect(at(23), 'Good evening');
      expect(at(0), 'Good evening');
      expect(at(4), 'Good evening');
    });
  });

  group('progressMessage', () {
    String of(int done, int total) => progressMessage(done: done, total: total);

    test('says nothing is planned when there are no tasks', () {
      expect(of(0, 0), 'Nothing planned today');
    });

    test('changes with the percentage', () {
      expect(of(0, 5), "Today's plan is ready. Let's begin");
      expect(of(1, 5), 'Nice start, keep it up');
      expect(of(2, 5), 'Nice start, keep it up');
      expect(of(3, 5), 'Good progress, keep going');
      expect(of(4, 5), "Great, today's plan is almost done");
      expect(of(5, 5), 'All done for today. Well done!');
    });

    test('80 percent is almost done, 50 percent is good progress', () {
      expect(of(8, 10), "Great, today's plan is almost done");
      expect(of(7, 10), 'Good progress, keep going');
      expect(of(5, 10), 'Good progress, keep going');
      expect(of(4, 10), 'Nice start, keep it up');
    });
  });

  test('moreTasksLabel uses the singular for one task', () {
    expect(moreTasksLabel(1), '+1 task');
    expect(moreTasksLabel(5), '+5 tasks');
  });
}
