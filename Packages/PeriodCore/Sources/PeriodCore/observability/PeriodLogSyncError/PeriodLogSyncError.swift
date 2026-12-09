/// A sync finished but the device and remote copies still disagree.
public enum PeriodLogSyncError: Error, Equatable, Sendable {
    case verificationFailed
}
