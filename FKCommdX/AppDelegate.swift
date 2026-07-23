import AppKit
import ApplicationServices

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private enum DefaultsKey {
        static let isEnabled = "isFeatureEnabled"
    }

    private let keyboardMonitor = KeyboardMonitor()
    private let cutPasteController = CutPasteController()
    private let launchAtLoginController = LaunchAtLoginController()

    private var statusItem: NSStatusItem!
    private var toggleMenuItem: NSMenuItem!
    private var launchAtLoginMenuItem: NSMenuItem!
    private var stateMenuItem: NSMenuItem!
    private var permissionTimer: Timer?
    private var transientMessage: String?
    private var transientMessageGeneration = 0

    private var isEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: DefaultsKey.isEnabled) }
        set { UserDefaults.standard.set(newValue, forKey: DefaultsKey.isEnabled) }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        registerDefaults()
        configureStatusItem()
        configureKeyboardMonitor()
        configureCutPasteController()
        applyFeatureState(promptForPermission: isEnabled)
    }

    func applicationWillTerminate(_ notification: Notification) {
        permissionTimer?.invalidate()
        keyboardMonitor.stop()
    }

    @objc private func toggleFeature(_ sender: NSMenuItem) {
        isEnabled.toggle()

        if !isEnabled {
            cutPasteController.cancel()
        }

        applyFeatureState(promptForPermission: isEnabled)
    }

    @objc private func quitApplication(_ sender: NSMenuItem) {
        NSApplication.shared.terminate(nil)
    }

    @objc private func toggleLaunchAtLogin(_ sender: NSMenuItem) {
        let currentState = launchAtLoginController.state

        if currentState == .requiresApproval {
            launchAtLoginController.openApprovalSettings()
            showTransientMessage("请在系统设置的“登录项”中允许 FKCommdX", shouldBeep: false)
            return
        }

        do {
            let newState = try launchAtLoginController.setEnabled(currentState != .enabled)

            switch newState {
            case .enabled:
                showTransientMessage("已开启开机自动启动", shouldBeep: false)
            case .disabled:
                showTransientMessage("已关闭开机自动启动", shouldBeep: false)
            case .requiresApproval:
                showTransientMessage("请在系统设置的“登录项”中允许 FKCommdX", shouldBeep: false)
            }
        } catch {
            showTransientMessage("开机启动设置失败：\(error.localizedDescription)", shouldBeep: true)
        }

        refreshStatusItem()
    }

    func menuWillOpen(_ menu: NSMenu) {
        refreshStatusItem()
    }

    private func registerDefaults() {
        UserDefaults.standard.register(defaults: [DefaultsKey.isEnabled: true])
    }

    private func configureStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.imagePosition = .imageOnly

        let menu = NSMenu()
        menu.delegate = self

        toggleMenuItem = NSMenuItem(
            title: "启用 Finder 剪切粘贴",
            action: #selector(toggleFeature(_:)),
            keyEquivalent: ""
        )
        toggleMenuItem.target = self
        menu.addItem(toggleMenuItem)

        launchAtLoginMenuItem = NSMenuItem(
            title: "开机自动启动",
            action: #selector(toggleLaunchAtLogin(_:)),
            keyEquivalent: ""
        )
        launchAtLoginMenuItem.target = self
        menu.addItem(launchAtLoginMenuItem)

        stateMenuItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        stateMenuItem.isEnabled = false
        menu.addItem(stateMenuItem)

        menu.addItem(.separator())

        let quitMenuItem = NSMenuItem(
            title: "退出 FKCommdX",
            action: #selector(quitApplication(_:)),
            keyEquivalent: "q"
        )
        quitMenuItem.target = self
        menu.addItem(quitMenuItem)

        statusItem.menu = menu
        refreshStatusItem()
    }

    private func configureKeyboardMonitor() {
        keyboardMonitor.onCut = { [weak self] in
            self?.cutPasteController.beginCut()
        }

        keyboardMonitor.shouldInterceptPaste = { [weak self] in
            self?.cutPasteController.canPasteCutItems() ?? false
        }

        keyboardMonitor.onPaste = { [weak self] in
            self?.cutPasteController.pasteCutItems()
        }

        keyboardMonitor.onCancel = { [weak self] in
            self?.cutPasteController.cancel()
        }
    }

    private func configureCutPasteController() {
        cutPasteController.onStateChange = { [weak self] in
            self?.refreshStatusItem()
        }

        cutPasteController.onMessage = { [weak self] message, shouldBeep in
            self?.showTransientMessage(message, shouldBeep: shouldBeep)
        }
    }

    private func applyFeatureState(promptForPermission: Bool) {
        toggleMenuItem.state = isEnabled ? .on : .off

        guard isEnabled else {
            permissionTimer?.invalidate()
            permissionTimer = nil
            keyboardMonitor.stop()
            refreshStatusItem()
            return
        }

        if AccessibilityPermission.isTrusted(prompt: promptForPermission) {
            _ = keyboardMonitor.start()
        } else {
            keyboardMonitor.stop()
        }

        startPermissionTimerIfNeeded()
        refreshStatusItem()
    }

    private func startPermissionTimerIfNeeded() {
        guard permissionTimer == nil else { return }

        permissionTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            guard let self else { return }

            guard self.isEnabled else {
                self.permissionTimer?.invalidate()
                self.permissionTimer = nil
                return
            }

            if AccessibilityPermission.isTrusted(prompt: false) {
                if !self.keyboardMonitor.isRunning {
                    _ = self.keyboardMonitor.start()
                }
            } else if self.keyboardMonitor.isRunning {
                self.keyboardMonitor.stop()
            }

            self.refreshStatusItem()
        }
    }

    private func refreshStatusItem() {
        guard statusItem != nil else { return }

        switch launchAtLoginController.state {
        case .enabled:
            launchAtLoginMenuItem.title = "开机自动启动"
            launchAtLoginMenuItem.state = .on
        case .disabled:
            launchAtLoginMenuItem.title = "开机自动启动"
            launchAtLoginMenuItem.state = .off
        case .requiresApproval:
            launchAtLoginMenuItem.title = "开机自动启动（需要批准）"
            launchAtLoginMenuItem.state = .off
        }

        let pendingCount = cutPasteController.pendingItemCount
        let iconName: String
        let accessibilityDescription: String

        if !isEnabled {
            iconName = "scissors"
            accessibilityDescription = "FKCommdX 已关闭"
            stateMenuItem.title = "已关闭"
        } else if !AccessibilityPermission.isTrusted(prompt: false) {
            iconName = "exclamationmark.triangle"
            accessibilityDescription = "FKCommdX 需要辅助功能权限"
            stateMenuItem.title = transientMessage ?? "需要在系统设置中授予辅助功能权限"
        } else if !keyboardMonitor.isRunning {
            iconName = "exclamationmark.triangle"
            accessibilityDescription = "FKCommdX 无法监听键盘"
            stateMenuItem.title = transientMessage ?? "正在等待键盘监听权限"
        } else if pendingCount > 0 {
            iconName = "scissors.badge.ellipsis"
            accessibilityDescription = "已剪切 \(pendingCount) 项"
            stateMenuItem.title = transientMessage ?? "已剪切 \(pendingCount) 项，按 ⌘V 移动"
        } else {
            iconName = "scissors"
            accessibilityDescription = "FKCommdX 正在运行"
            stateMenuItem.title = transientMessage ?? "正在运行"
        }

        let image = NSImage(systemSymbolName: iconName, accessibilityDescription: accessibilityDescription)
            ?? NSImage(systemSymbolName: "scissors", accessibilityDescription: accessibilityDescription)
        image?.isTemplate = true
        statusItem.button?.image = image
        statusItem.button?.toolTip = accessibilityDescription
        statusItem.button?.appearsDisabled = !isEnabled
    }

    private func showTransientMessage(_ message: String, shouldBeep: Bool) {
        transientMessageGeneration += 1
        let generation = transientMessageGeneration
        transientMessage = message

        if shouldBeep {
            NSSound.beep()
        }

        refreshStatusItem()

        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            guard let self, self.transientMessageGeneration == generation else { return }
            self.transientMessage = nil
            self.refreshStatusItem()
        }
    }
}
