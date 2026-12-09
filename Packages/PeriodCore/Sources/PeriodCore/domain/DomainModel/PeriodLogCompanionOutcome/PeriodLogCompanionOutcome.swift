/// The result of applying a snapshot received from the companion device.
public enum PeriodLogCompanionOutcome: Equatable, Sendable {
    /// Both devices already held the same log.
    case inSync(PeriodLogSnapshot)
    /// The device adopted the companion's newer snapshot and saved it.
    case adopted(PeriodLogSnapshot)
    /// The device holds the newer snapshot. The caller must send it back.
    case keptLocal(PeriodLogSnapshot)
}
