import Foundation
import ServiceManagement

final class LaunchAtLoginController {
    enum State {
        case disabled
        case enabled
        case requiresApproval
    }

    enum LaunchAtLoginError: LocalizedError {
        case missingBundleIdentifier

        var errorDescription: String? {
            switch self {
            case .missingBundleIdentifier:
                return "无法读取应用的 Bundle Identifier"
            }
        }
    }

    private let legacyLaunchAgentName = "com.fkcommdx.app.loginitem.plist"

    var state: State {
        if #available(macOS 13.0, *) {
            switch SMAppService.mainApp.status {
            case .enabled:
                return .enabled
            case .requiresApproval:
                return .requiresApproval
            case .notRegistered, .notFound:
                return .disabled
            @unknown default:
                return .disabled
            }
        }

        return FileManager.default.fileExists(atPath: legacyLaunchAgentURL.path)
            ? .enabled
            : .disabled
    }

    @discardableResult
    func setEnabled(_ enabled: Bool) throws -> State {
        if #available(macOS 13.0, *) {
            return try setModernLoginItemEnabled(enabled)
        }

        try setLegacyLaunchAgentEnabled(enabled)
        return enabled ? .enabled : .disabled
    }

    func openApprovalSettings() {
        if #available(macOS 13.0, *) {
            SMAppService.openSystemSettingsLoginItems()
        }
    }

    @available(macOS 13.0, *)
    private func setModernLoginItemEnabled(_ enabled: Bool) throws -> State {
        let service = SMAppService.mainApp

        if enabled {
            switch service.status {
            case .enabled:
                return .enabled
            case .requiresApproval:
                SMAppService.openSystemSettingsLoginItems()
                return .requiresApproval
            case .notRegistered, .notFound:
                try service.register()
            @unknown default:
                try service.register()
            }
        } else if service.status != .notRegistered {
            try service.unregister()
        }

        switch service.status {
        case .enabled:
            return .enabled
        case .requiresApproval:
            SMAppService.openSystemSettingsLoginItems()
            return .requiresApproval
        case .notRegistered, .notFound:
            return .disabled
        @unknown default:
            return .disabled
        }
    }

    private func setLegacyLaunchAgentEnabled(_ enabled: Bool) throws {
        let fileManager = FileManager.default

        if enabled {
            guard let bundleIdentifier = Bundle.main.bundleIdentifier else {
                throw LaunchAtLoginError.missingBundleIdentifier
            }

            try fileManager.createDirectory(
                at: legacyLaunchAgentURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )

            let propertyList: [String: Any] = [
                "Label": "com.fkcommdx.app.loginitem",
                "ProgramArguments": ["/usr/bin/open", "-b", bundleIdentifier],
                "RunAtLoad": true,
                "ProcessType": "Interactive"
            ]

            let data = try PropertyListSerialization.data(
                fromPropertyList: propertyList,
                format: .xml,
                options: 0
            )
            try data.write(to: legacyLaunchAgentURL, options: .atomic)
        } else if fileManager.fileExists(atPath: legacyLaunchAgentURL.path) {
            try fileManager.removeItem(at: legacyLaunchAgentURL)
        }
    }

    private var legacyLaunchAgentURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents", isDirectory: true)
            .appendingPathComponent(legacyLaunchAgentName, isDirectory: false)
    }
}

