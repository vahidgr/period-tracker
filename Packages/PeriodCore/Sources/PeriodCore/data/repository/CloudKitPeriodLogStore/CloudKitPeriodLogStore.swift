import CloudKit
import Foundation

/// Stores the period log snapshot as one record in the user's private CloudKit database.
public struct CloudKitPeriodLogStore: PeriodLogRemoteStore {
    /// iCloud container shared by the iPhone and Watch targets. Must match their
    /// `com.apple.developer.icloud-container-identifiers` entitlement.
    public static let containerIdentifier = "iCloud.com.vahidghanbarpour.periodtracker"

    static let recordType = "PeriodLogSnapshot"
    static let recordName = "period-log"
    static let payloadKey = "payload"

    public init() {}

    public func fetch() async throws -> PeriodLogSnapshot? {
        let database = CKContainer(identifier: Self.containerIdentifier).privateCloudDatabase
        let record: CKRecord
        do {
            record = try await database.record(for: Self.recordID)
        } catch let error as CKError where error.code == .unknownItem {
            return nil
        } catch {
            throw PeriodLogRemoteError.unavailable(error.localizedDescription)
        }
        guard let payload = record[Self.payloadKey] as? Data else {
            throw PeriodLogRemoteError.unavailable("Stored period log has no payload.")
        }
        do {
            return try JSONDecoder().decode(PeriodLogSnapshot.self, from: payload)
        } catch {
            throw PeriodLogRemoteError.unavailable("Stored period log is unreadable.")
        }
    }

    public func push(_ snapshot: PeriodLogSnapshot) async throws {
        let database = CKContainer(identifier: Self.containerIdentifier).privateCloudDatabase
        let record: CKRecord
        do {
            do {
                record = try await database.record(for: Self.recordID)
            } catch let error as CKError where error.code == .unknownItem {
                record = CKRecord(recordType: Self.recordType, recordID: Self.recordID)
            }
            record[Self.payloadKey] = try JSONEncoder().encode(snapshot) as CKRecordValue
            _ = try await database.save(record)
        } catch let error as CKError where error.code == .serverRecordChanged {
            throw PeriodLogRemoteError.conflict
        } catch let error as PeriodLogRemoteError {
            throw error
        } catch {
            throw PeriodLogRemoteError.unavailable(error.localizedDescription)
        }
    }

    private static var recordID: CKRecord.ID {
        CKRecord.ID(recordName: recordName)
    }
}
