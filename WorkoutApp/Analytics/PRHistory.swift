import Foundation

struct PRRecord: Identifiable, Equatable {
    let exerciseName: String
    let date: Date
    let weightKg: Double
    let reps: Int
    let e1RMKg: Double

    var id: String { "\(exerciseName.lowercased())-\(date.timeIntervalSince1970)" }
}

struct PRHistoryLift: Identifiable, Equatable {
    let exerciseName: String
    /// Newest first.
    let records: [PRRecord]

    var id: String { exerciseName.lowercased() }
    var best: PRRecord? { records.first }
}

enum PRHistory {
    /// New estimated-1RM records per lift, oldest to newest within a lift. The first sessions of a lift only
    /// set the baseline, so they are never listed as records.
    static func lifts(sessions: [WorkoutSession]) -> [PRHistoryLift] {
        let finished = sessions.filter { $0.endDate != nil }.sorted { $0.startDate < $1.startDate }
        var best: [String: Double] = [:]
        var seen: [String: Int] = [:]
        var records: [String: [PRRecord]] = [:]
        var names: [String: String] = [:]

        for session in finished {
            var top: [String: (set: SetLog, e1RM: Double)] = [:]
            for set in session.sets where set.weight > 0 && set.reps > 0 {
                let key = set.exerciseName.lowercased()
                let estimate = OneRM.estimate(exerciseName: set.exerciseName, weight: set.weight, reps: set.reps, rir: set.rir)
                if estimate > (top[key]?.e1RM ?? 0) { top[key] = (set, estimate) }
            }
            for (key, entry) in top {
                names[key] = entry.set.exerciseName
                let prior = seen[key] ?? 0
                if prior >= PRDetector.minPriorSessions, entry.e1RM > (best[key] ?? 0) + 0.001 {
                    records[key, default: []].append(PRRecord(
                        exerciseName: entry.set.exerciseName,
                        date: session.endDate ?? session.startDate,
                        weightKg: AssistedLoad.effectiveKg(exerciseName: entry.set.exerciseName, loggedKg: entry.set.weight),
                        reps: entry.set.reps,
                        e1RMKg: entry.e1RM
                    ))
                }
                best[key] = max(best[key] ?? 0, entry.e1RM)
                seen[key] = prior + 1
            }
        }

        return records
            .map { key, list in PRHistoryLift(exerciseName: names[key] ?? key, records: list.reversed()) }
            .sorted { ($0.best?.date ?? .distantPast) > ($1.best?.date ?? .distantPast) }
    }
}
