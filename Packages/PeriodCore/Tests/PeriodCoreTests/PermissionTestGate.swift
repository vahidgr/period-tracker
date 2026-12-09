import Foundation
import Testing

/// File-permission and immutable-flag tests only mean something for a non-root user: root bypasses both checks.
enum PermissionTestGate {
    static var canEnforcePermissions: Bool { geteuid() != 0 }
}
