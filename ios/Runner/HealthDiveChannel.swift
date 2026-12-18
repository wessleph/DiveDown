import Flutter
import HealthKit

/// Apple Health, read only (security.md G3, ui-spec §5.10, T6).
/// Counterpart of lib/data/platform/health_channel.dart.
///
/// Delivers raw underwater diving workouts: no merging, no rounding. Turning
/// them into dives happens in Dart (lib/data/import/health/), where it is
/// tested without a phone. Never logs or sends any value.
final class HealthDiveChannel {
  /// Newest first; like the 2,000 dives per download (security.md D, T47.9).
  static let maxWorkouts = 2000

  /// One more than Dart's max samples per dive so one broken workout cannot
  /// exhaust memory.
  static let maxPointsPerSeries = 100001

  private let store = HKHealthStore()
  private let channel: FlutterMethodChannel

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(
      name: "io.github.wessleph.divedown/health", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(FlutterError(code: "unavailable", message: nil, details: nil))
        return
      }
      self.handle(call, result)
    }
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    switch call.method {
    case "availability":
      result(availability())
    case "requestReadAccess":
      guard #available(iOS 17.0, *) else {
        result(FlutterError(code: "needs_ios_17", message: nil, details: nil))
        return
      }
      requestReadAccess(result)
    case "diveWorkoutHeaders":
      guard #available(iOS 17.0, *) else {
        result(FlutterError(code: "needs_ios_17", message: nil, details: nil))
        return
      }
      guard let args = call.arguments as? [String: Any],
        let from = args["from"] as? NSNumber,
        let to = args["to"] as? NSNumber
      else {
        result(FlutterError(code: "bad_arguments", message: nil, details: nil))
        return
      }
      diveWorkoutHeaders(
        from: Date(timeIntervalSince1970: from.doubleValue / 1000),
        to: Date(timeIntervalSince1970: to.doubleValue / 1000),
        result)
    case "diveWorkoutBatch":
      guard #available(iOS 17.0, *) else {
        result(FlutterError(code: "needs_ios_17", message: nil, details: nil))
        return
      }
      guard let rawItems = call.arguments as? [[String: Any]] else {
        result(FlutterError(code: "bad_arguments", message: nil, details: nil))
        return
      }
      diveWorkoutBatch(rawItems, result)
    case "diveWorkouts":
      guard #available(iOS 17.0, *) else {
        result(FlutterError(code: "needs_ios_17", message: nil, details: nil))
        return
      }
      guard let args = call.arguments as? [String: Any],
        let from = args["from"] as? NSNumber,
        let to = args["to"] as? NSNumber
      else {
        result(FlutterError(code: "bad_arguments", message: nil, details: nil))
        return
      }
      diveWorkouts(
        from: Date(timeIntervalSince1970: from.doubleValue / 1000),
        to: Date(timeIntervalSince1970: to.doubleValue / 1000),
        result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Depth and water temperature exist in HealthKit from iOS 16, the diving
  /// workout type `underwaterDiving` only from iOS 17 (T6.10).
  private func availability() -> String {
    guard HKHealthStore.isHealthDataAvailable() else { return "unavailable" }
    if #available(iOS 17.0, *) { return "available" }
    return "needsNewerIos"
  }

  /// Exactly what the import needs, nothing to write (security.md G3).
  @available(iOS 17.0, *)
  private var readTypes: Set<HKObjectType> {
    [
      HKObjectType.workoutType(),
      HKQuantityType(.underwaterDepth),
      HKQuantityType(.waterTemperature),
      HKQuantityType(.heartRate),
    ]
  }

  /// iOS never tells whether reading was allowed (T6.9), so a completed
  /// dialog is all there is to report.
  @available(iOS 17.0, *)
  private func requestReadAccess(_ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result(FlutterError(code: "unavailable", message: nil, details: nil))
      return
    }
    store.requestAuthorization(toShare: nil, read: readTypes) { _, error in
      DispatchQueue.main.async {
        if error != nil {
          result(FlutterError(code: "authorization_failed", message: nil, details: nil))
        } else {
          result(nil)
        }
      }
    }
  }

  private struct WorkoutWindow {
    let uuid: String
    let startDate: Date
    let endDate: Date
    let utcOffsetS: Int
  }

  private enum WorkoutQueryOutcome {
    case success([WorkoutWindow])
    case failure(FlutterError)
  }

  @available(iOS 17.0, *)
  private func queryWorkoutWindows(
    from: Date, to: Date,
    _ done: @escaping (WorkoutQueryOutcome) -> Void
  ) {
    guard HKHealthStore.isHealthDataAvailable() else {
      DispatchQueue.main.async {
        done(.failure(FlutterError(code: "unavailable", message: nil, details: nil)))
      }
      return
    }
    let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
      HKQuery.predicateForSamples(withStart: from, end: to, options: .strictStartDate),
      HKQuery.predicateForWorkouts(with: HKWorkoutActivityType.underwaterDiving),
    ])
    let query = HKSampleQuery(
      sampleType: .workoutType(), predicate: predicate, limit: Self.maxWorkouts,
      sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)]
    ) { _, samples, error in
      if error != nil {
        DispatchQueue.main.async {
          done(.failure(FlutterError(code: "query_failed", message: nil, details: nil)))
        }
        return
      }
      let workouts = (samples as? [HKWorkout]) ?? []
      let windows = workouts.map {
        WorkoutWindow(
          uuid: $0.uuid.uuidString,
          startDate: $0.startDate,
          endDate: $0.endDate,
          utcOffsetS: Self.utcOffset($0))
      }
      done(.success(windows))
    }
    store.execute(query)
  }

  @available(iOS 17.0, *)
  private func diveWorkoutHeaders(from: Date, to: Date, _ result: @escaping FlutterResult) {
    queryWorkoutWindows(from: from, to: to) { outcome in
      DispatchQueue.main.async {
        switch outcome {
        case .failure(let err):
          result(err)
        case .success(let windows):
          result(windows.map {
            [
              "uuid": $0.uuid,
              "start": Self.ms($0.startDate),
              "end": Self.ms($0.endDate),
              "utcOffsetS": $0.utcOffsetS,
            ] as [String: Any]
          })
        }
      }
    }
  }

  @available(iOS 17.0, *)
  private func diveWorkoutBatch(_ rawItems: [[String: Any]], _ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result(FlutterError(code: "unavailable", message: nil, details: nil))
      return
    }
    var windows: [WorkoutWindow] = []
    windows.reserveCapacity(rawItems.count)
    for item in rawItems {
      guard let uuid = item["uuid"] as? String,
        let start = item["start"] as? NSNumber,
        let end = item["end"] as? NSNumber,
        let utcOffsetS = item["utcOffsetS"] as? NSNumber
      else {
        result(FlutterError(code: "bad_arguments", message: nil, details: nil))
        return
      }
      windows.append(WorkoutWindow(
        uuid: uuid,
        startDate: Date(timeIntervalSince1970: start.doubleValue / 1000),
        endDate: Date(timeIntervalSince1970: end.doubleValue / 1000),
        utcOffsetS: utcOffsetS.intValue))
    }
    collect(windows, result)
  }

  @available(iOS 17.0, *)
  private func diveWorkouts(from: Date, to: Date, _ result: @escaping FlutterResult) {
    queryWorkoutWindows(from: from, to: to) { [weak self] outcome in
      guard let self else {
        DispatchQueue.main.async {
          result(FlutterError(code: "unavailable", message: nil, details: nil))
        }
        return
      }
      switch outcome {
      case .failure(let err):
        DispatchQueue.main.async { result(err) }
      case .success(let windows):
        self.collect(windows, result)
      }
    }
  }

  /// One workout after the other, one series after the other: the
  /// callbacks never run at the same time, so `out` needs no lock.
  @available(iOS 17.0, *)
  private func collect(_ workouts: [WorkoutWindow], _ result: @escaping FlutterResult) {
    var out: [[String: Any]] = []
    out.reserveCapacity(workouts.count)
    let bpm = HKUnit.count().unitDivided(by: .minute())
    func next(_ i: Int) {
      guard i < workouts.count else {
        DispatchQueue.main.async { result(out) }
        return
      }
      let w = workouts[i]
      series(.underwaterDepth, .meter(), from: w.startDate, to: w.endDate) { depth in
        // Any failed HealthKit query (no access, phone locked mid-import)
        // must surface as an error instead of silently dropping data.
        guard let depth else {
          DispatchQueue.main.async {
            result(FlutterError(code: "query_failed", message: nil, details: nil))
          }
          return
        }
        self.series(.waterTemperature, .degreeCelsius(), from: w.startDate, to: w.endDate) { temperature in
          guard let temperature else {
            DispatchQueue.main.async {
              result(FlutterError(code: "query_failed", message: nil, details: nil))
            }
            return
          }
          self.series(.heartRate, bpm, from: w.startDate, to: w.endDate) { heartRate in
            guard let heartRate else {
              DispatchQueue.main.async {
                result(FlutterError(code: "query_failed", message: nil, details: nil))
              }
              return
            }
            out.append([
              "uuid": w.uuid,
              "start": Self.ms(w.startDate),
              "end": Self.ms(w.endDate),
              "utcOffsetS": w.utcOffsetS,
              "depth": depth,
              "temperature": temperature,
              "heartRate": heartRate,
            ])
            next(i + 1)
          }
        }
      }
    }
    next(0)
  }

  /// Every reading of one type during [from, to], also those inside series
  /// samples (heart rate is often stored as a series); nil when the query
  /// failed. Readings of overlapping series outside the workout are dropped
  /// in Dart.
  private func series(
    _ id: HKQuantityTypeIdentifier, _ unit: HKUnit, from: Date, to: Date,
    _ done: @escaping ([[Double]]?) -> Void
  ) {
    var points: [[Double]] = []
    var finished = false
    let query = HKQuantitySeriesSampleQuery(
      quantityType: HKQuantityType(id),
      predicate: HKQuery.predicateForSamples(withStart: from, end: to, options: [])
    ) { _, quantity, interval, _, last, error in
      guard !finished else { return }
      if error != nil {
        finished = true
        done(nil)
        return
      }
      if let quantity, let interval, points.count < Self.maxPointsPerSeries {
        points.append([Self.ms(interval.start), quantity.doubleValue(for: unit)])
      }
      if last {
        finished = true
        done(points)
      }
    }
    store.execute(query)
  }

  private static func ms(_ date: Date) -> Double {
    (date.timeIntervalSince1970 * 1000).rounded()
  }

  /// The watch's time zone at the start when it stored one, else the
  /// phone's (T6.1). Dart has no time zone database, so it is worked out here.
  private static func utcOffset(_ workout: HKWorkout) -> Int {
    let stored = (workout.metadata?[HKMetadataKeyTimeZone] as? String)
      .flatMap(TimeZone.init(identifier:))
    return (stored ?? TimeZone.current).secondsFromGMT(for: workout.startDate)
  }
}
