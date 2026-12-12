import DeviceActivity
import Foundation

/// Screen Time wakes this up at the start and end of each bedtime window (and at the end of a
/// break), even when the Curfew app isn't running. It locks or unlocks the apps if needed.
final class CurfewMonitor: DeviceActivityMonitor {
    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        // Breaks and the quiet-Mac check start the moment they're set; only bedtime starts matter here.
        if activity == Blocker.breakActivity || activity == Blocker.presenceActivity { return }
        // Look a little ahead, in case the wake-up arrives a moment before the window opens.
        Blocker.evaluate(lookAhead: 30)
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        // The quiet-Mac check is stopped and restarted while the Mac is still heard; nothing to do then.
        if activity == Blocker.presenceActivity,
           SnapshotStore.load().presence.isInBedroom(at: .now.addingTimeInterval(30)) { return }
        if activity == Blocker.breakActivity {
            SnapshotStore.update { snapshot in
                if let until = snapshot.breakUntil, until <= .now.addingTimeInterval(30) { snapshot.breakUntil = nil }
            }
        }
        Blocker.evaluate(lookAhead: 30)
    }

    /// Fires right when a break ends, or when the Mac's signal has gone quiet for too long
    /// (the schedules run a little longer because Screen Time needs at least 15 minutes).
    override func intervalWillEndWarning(for activity: DeviceActivityName) {
        super.intervalWillEndWarning(for: activity)
        if activity == Blocker.breakActivity {
            SnapshotStore.update { snapshot in
                if let until = snapshot.breakUntil, until <= .now.addingTimeInterval(30) { snapshot.breakUntil = nil }
            }
        }
        Blocker.evaluate(lookAhead: 30)
    }
}
