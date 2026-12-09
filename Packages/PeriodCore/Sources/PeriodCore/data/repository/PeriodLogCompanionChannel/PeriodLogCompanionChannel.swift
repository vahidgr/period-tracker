/// Carries the period log directly between the paired iPhone and Watch, without iCloud.
public protocol PeriodLogCompanionChannel: Sendable {
    /// Snapshots the other device sent. Buffered until consumed.
    var received: AsyncStream<PeriodLogSnapshot> { get }

    /// Starts the session. Safe to call more than once.
    func activate()

    /// Sends the latest snapshot. Only the newest value is kept on the other side.
    func send(_ snapshot: PeriodLogSnapshot) throws
}
