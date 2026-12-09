import Foundation

/// The Aether implementation of `ZEngineHost`: every call is one C function of `AetherHostBridge.h`, which the engine
/// bridge implements on the Godot side. This module ships weak fallbacks (`AetherHostBridgeStub.c`), so the overlay
/// links and runs without Godot; each call is logged with its code, and a non-zero code becomes the one-line notice.
final class ZEngineHostAether: ZEngineHost {
    init() {}

    /// Asks the host to hang the overlay above the Godot view. 0 = installed; `-1` means the engine side has not
    /// implemented it yet and the caller must attach the overlay itself.
    @discardableResult
    static func installOverlay() -> Int32 {
        let code = aether_host_install_overlay()
        NSLog("[ZControl] aether host op=installOverlay code=%d", code)
        return code
    }

    func setPresentHold(_ on: Bool) -> Int32 {
        let code = aether_host_set_present_hold(on ? 1 : 0)
        NSLog("[ZControl] aether host op=setPresentHold on=%d code=%d", on ? 1 : 0, code)
        return code
    }

    func openHostModifier() -> Int32 {
        let code = aether_host_open_modifier()
        NSLog("[ZControl] aether host op=openHostModifier code=%d", code)
        return code
    }

    func openHostVirtualControls() -> Int32 {
        let code = aether_host_open_virtual_controls()
        NSLog("[ZControl] aether host op=openHostVirtualControls code=%d", code)
        return code
    }

    func isModifierAvailable() -> Bool {
        let available = aether_host_modifier_available() != 0
        NSLog("[ZControl] aether host op=isModifierAvailable available=%d", available ? 1 : 0)
        return available
    }
}
