import Carbon
import Foundation

final class HotKeyManager {
    static let shared = HotKeyManager()

    var onToggleNotch: (() -> Void)?
    var onToggleStandBy: (() -> Void)?

    private var eventHandler: EventHandlerRef?
    private var toggleNotchHotKey: EventHotKeyRef?
    private var toggleStandByHotKey: EventHotKeyRef?

    private init() {}

    func registerDefaultHotKeys() {
        unregisterAll()

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let callback: EventHandlerUPP = { _, event, _ in
            guard let event else { return noErr }
            var hotKeyID = EventHotKeyID()
            let status = GetEventParameter(
                event,
                EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID),
                nil,
                MemoryLayout<EventHotKeyID>.size,
                nil,
                &hotKeyID
            )
            guard status == noErr else { return status }

            DispatchQueue.main.async {
                switch hotKeyID.id {
                case 1:
                    HotKeyManager.shared.onToggleNotch?()
                case 2:
                    HotKeyManager.shared.onToggleStandBy?()
                default:
                    break
                }
            }
            return noErr
        }

        InstallEventHandler(
            GetApplicationEventTarget(),
            callback,
            1,
            &eventType,
            nil,
            &eventHandler
        )

        let modifiers = UInt32(controlKey | optionKey)

        // Control + Option + N -> Toggle Notch Expansion
        let notchID = EventHotKeyID(signature: OSType(0x4E4E4F54), id: 1) // 'NNOT'
        RegisterEventHotKey(UInt32(kVK_ANSI_N), modifiers, notchID, GetApplicationEventTarget(), 0, &toggleNotchHotKey)

        // Control + Option + L -> Toggle Ambient Lock / StandBy Mode
        let standByID = EventHotKeyID(signature: OSType(0x4E4E4F54), id: 2)
        RegisterEventHotKey(UInt32(kVK_ANSI_L), modifiers, standByID, GetApplicationEventTarget(), 0, &toggleStandByHotKey)
    }

    func unregisterAll() {
        if let ref = toggleNotchHotKey {
            UnregisterEventHotKey(ref)
            toggleNotchHotKey = nil
        }
        if let ref = toggleStandByHotKey {
            UnregisterEventHotKey(ref)
            toggleStandByHotKey = nil
        }
        if let handler = eventHandler {
            RemoveEventHandler(handler)
            eventHandler = nil
        }
    }

    deinit {
        unregisterAll()
    }
}
