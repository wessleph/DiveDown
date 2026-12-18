// T6.2: the contract of the Apple Health channel (HealthDiveChannel.swift).
import 'package:divedown/data/platform/health_channel.dart';
import 'package:divedown/domain/import/health_import.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(ChannelHealthStore.channelName);
  final calls = <MethodCall>[];
  Object? Function(MethodCall) answer = (_) => null;

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          final a = answer(call);
          if (a is Exception) throw a;
          return a;
        });
  });

  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  const store = ChannelHealthStore();
  final start = DateTime.utc(2026, 11, 14, 10, 42);
  final ms = start.millisecondsSinceEpoch;

  test('T6.2 availability', () async {
    for (final (wire, expected) in [
      ('available', HealthAvailability.available),
      ('needsNewerIos', HealthAvailability.needsNewerIos),
      ('unavailable', HealthAvailability.unavailable),
      ('something new', HealthAvailability.unavailable),
    ]) {
      answer = (_) => wire;
      expect(await store.availability(), expected, reason: wire);
    }
  });

  test('T6.2 no channel (Android): unavailable', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    expect(await store.availability(), HealthAvailability.unavailable);
  });

  test('T6.2 read access', () async {
    await store.requestReadAccess();
    expect(calls.single.method, 'requestReadAccess');
  });

  test('T6.2 workouts decoded in batches', () async {
    answer = (call) => switch (call.method) {
      'diveWorkoutHeaders' => [
        {'uuid': 'W-1', 'start': ms, 'end': ms + 2820000, 'utcOffsetS': 7200},
      ],
      'diveWorkoutBatch' => [
        {
          'uuid': 'W-1',
          'start': ms,
          'end': ms + 2820000,
          'utcOffsetS': 7200,
          'depth': [
            [ms, 0.0],
            [ms + 1000, 0.4],
          ],
          'temperature': [
            [ms, 24],
          ],
          'heartRate': <Object>[],
        },
      ],
      _ => null,
    };

    final from = DateTime.utc(2025, 11, 26);
    final to = DateTime.utc(2026, 11, 26);
    final workouts = await store.diveWorkouts(from, to);

    expect(calls.map((c) => c.method), [
      'diveWorkoutHeaders',
      'diveWorkoutBatch',
    ]);
    expect(calls.first.arguments, {
      'from': from.millisecondsSinceEpoch,
      'to': to.millisecondsSinceEpoch,
    });
    final w = workouts.single;
    expect(w.uuid, 'W-1');
    expect(w.start, start);
    expect(w.start.isUtc, isTrue);
    expect(w.end, start.add(const Duration(minutes: 47)));
    expect(w.utcOffsetS, 7200);
    expect([for (final p in w.depth) p.value], [0.0, 0.4]);
    expect(w.depth[1].at, start.add(const Duration(seconds: 1)));
    expect(w.temperature.single.value, 24.0);
    expect(w.heartRate, isEmpty);
  });

  test('splits large workout header lists into small batches', () async {
    final headers = [
      for (var i = 0; i < ChannelHealthStore.batchSize + 3; i++)
        {
          'uuid': 'W-$i',
          'start': ms + i * 1000,
          'end': ms + i * 1000 + 60000,
          'utcOffsetS': 0,
        },
    ];
    answer = (call) => switch (call.method) {
      'diveWorkoutHeaders' => headers,
      'diveWorkoutBatch' => [
        for (final h in call.arguments as List)
          {
            ...(h as Map),
            'depth': <Object>[],
            'temperature': <Object>[],
            'heartRate': <Object>[],
          },
      ],
      _ => null,
    };

    final workouts = await store.diveWorkouts(start, start);
    expect(workouts, hasLength(ChannelHealthStore.batchSize + 3));
    expect(calls.map((c) => c.method), [
      'diveWorkoutHeaders',
      'diveWorkoutBatch',
      'diveWorkoutBatch',
    ]);
  });

  test('T6.2 broken data or a platform error: HealthReadFailure', () async {
    for (final bad in <Object?>[
      [
        {'start': ms, 'end': ms, 'utcOffsetS': 0}, // no uuid
      ],
      [
        {
          'uuid': 'W',
          'start': ms,
          'end': ms,
          'utcOffsetS': 0,
          'depth': [
            ['x', 1],
          ],
        },
      ],
      'not a list',
      PlatformException(code: 'query_failed'),
    ]) {
      answer = (_) => bad;
      await expectLater(
        store.diveWorkouts(start, start),
        throwsA(isA<HealthReadFailure>()),
        reason: '$bad',
      );
    }
  });

  test(
    'T48.6 short, NaN or wrong readings: bad_data, no crash (W11)',
    () async {
      for (final series in [
        [
          [ms],
        ],
        [
          [ms, double.nan],
        ],
        [
          [double.infinity, 1],
        ],
      ]) {
        answer = (_) => [
          {
            'uuid': 'W',
            'start': ms,
            'end': ms,
            'utcOffsetS': 0,
            'depth': series,
          },
        ];
        await expectLater(
          store.diveWorkouts(start, start),
          throwsA(isA<HealthReadFailure>()),
          reason: '$series',
        );
      }
    },
  );

  test(
    'T48.6 permission dialog without a channel: HealthReadFailure',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      await expectLater(
        store.requestReadAccess(),
        throwsA(isA<HealthReadFailure>()),
      );
    },
  );
}
