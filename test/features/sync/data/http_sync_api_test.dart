import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/network/api_exception.dart';
import 'package:todo_list/features/sync/data/http_sync_api.dart';
import 'package:todo_list/features/sync/domain/sync_models.dart';

import '../../../support/fake_api_adapter.dart';

const taskJson = {
  'id': '11111111-1111-4111-8111-111111111111',
  'title': 'Buy milk',
  'note': null,
  'is_done': false,
  'is_starred': true,
  'position': 0,
  'due_date': '2026-12-24',
  'repeat': 'never',
  'remind_at': null,
  'subtasks': [
    {'id': 's1', 'title': 'Oat', 'is_done': true},
  ],
  'created_at': '2026-12-23T07:59:29.201753Z',
  'updated_at': '2026-12-23T07:59:29.201753Z',
  'deleted_at': null,
};

void main() {
  late FakeApiAdapter adapter;
  late HttpSyncApi api;

  void connect(List<FakeReply> replies) {
    adapter = FakeApiAdapter(replies);
    api = HttpSyncApi(
      Dio(BaseOptions(baseUrl: 'http://api.test/api/v1'))
        ..httpClientAdapter = adapter,
    );
  }

  test('push posts the changes and reads one result each', () async {
    connect([
      FakeReply(200, {
        'results': [
          {
            'change_id': 'c1',
            'task_id': taskJson['id'],
            'status': 'applied',
            'task': taskJson,
          },
          {
            'change_id': 'c2',
            'task_id': 'other',
            'status': 'rejected',
            'errors': {
              'data.title': ['Required'],
            },
            'task': null,
          },
        ],
      }),
    ]);

    final results = await api.push(const [
      OutgoingChange(
        changeId: 'c1',
        taskId: 'x',
        op: 'delete',
        clientUpdatedAt: '2026-12-23T09:00:00.000Z',
      ),
    ]);

    final sent = adapter.requests.single;
    expect(sent.method, 'POST');
    expect(sent.path, '/sync/push');
    expect(jsonDecode(jsonEncode(sent.data)), {
      'changes': [
        {
          'change_id': 'c1',
          'task_id': 'x',
          'op': 'delete',
          'client_updated_at': '2026-12-23T09:00:00.000Z',
        },
      ],
    });
    expect(results.first.status, PushStatus.applied);
    expect(results.first.task?.subtasks.single.isDone, isTrue);
    expect(results.last.status, PushStatus.rejected);
    expect(results.last.errors['data.title'], ['Required']);
    expect(results.last.task, isNull);
  });

  test('pull keeps the times exactly as the server wrote them', () async {
    connect([
      FakeReply(200, {
        'tasks': [taskJson],
        'next_cursor': '2026-12-23T07:59:29.201753Z',
        'has_more': false,
      }),
    ]);

    final page = await api.pull();

    expect(page.tasks.single.updatedAt, '2026-12-23T07:59:29.201753Z');
    expect(page.nextCursor, '2026-12-23T07:59:29.201753Z');
    expect(page.hasMore, isFalse);
    expect(adapter.requests.single.queryParameters, {'limit': 200});
  });

  test('a "+" in the since time is encoded in the URL', () async {
    connect([
      FakeReply(200, {'tasks': [], 'next_cursor': null, 'has_more': false}),
    ]);

    await api.pull(since: '2026-12-23T10:59:29.201753+03:00');

    final uri = adapter.requests.single.uri.toString();
    expect(uri, contains('since=2026-12-23T10%3A59%3A29.201753%2B03%3A00'));
  });

  test('a failure becomes an ApiException with the server code', () async {
    connect([
      FakeReply(413, {'message': 'Too big', 'code': 'payload_too_large'}),
    ]);

    await expectLater(
      api.push(const []),
      throwsA(
        isA<ApiException>().having((e) => e.code, 'code', 'payload_too_large'),
      ),
    );
  });
}
