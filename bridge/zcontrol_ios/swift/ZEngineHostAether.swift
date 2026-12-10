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

    // MARK: - Shell

    /// The user's call (2026-12-10): a control menu that pauses the game defeats its purpose, so the overlay no longer
    /// freezes the presentation. The C function stays in `AetherHostBridge.h` for the day it is wanted again; the host
    /// simply never hears from it. Logged once, not on every menu open.
    private static var holdDisabledLogged = false

    func setPresentHold(_ on: Bool) -> Int32 {
        if !ZEngineHostAether.holdDisabledLogged {
            ZEngineHostAether.holdDisabledLogged = true
            NSLog("[ZControl] present hold disabled (user: no pause)")
        }
        return 0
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

    // MARK: - Input

    func sendKey(_ vk: Int32, pressed: Bool) -> Int32 {
        let code = aether_host_send_key(vk, pressed ? 1 : 0)
        NSLog("[ZControl] aether host op=sendKey vk=%d pressed=%d code=%d", vk, pressed ? 1 : 0, code)
        return code
    }

    func sendMouseButton(_ button: Int32, pressed: Bool) -> Int32 {
        let code = aether_host_send_mouse_button(button, pressed ? 1 : 0)
        NSLog("[ZControl] aether host op=sendMouseButton button=%d pressed=%d code=%d", button, pressed ? 1 : 0, code)
        return code
    }

    func sendMouseMove(_ dx: Int32, _ dy: Int32) -> Int32 {
        let code = aether_host_send_mouse_move(dx, dy)
        NSLog("[ZControl] aether host op=sendMouseMove dx=%d dy=%d code=%d", dx, dy, code)
        return code
    }

    func sendMouseWheel(_ delta: Int32) -> Int32 {
        let code = aether_host_send_mouse_wheel(delta)
        NSLog("[ZControl] aether host op=sendMouseWheel delta=%d code=%d", delta, code)
        return code
    }

    func setCursorMode(_ on: Bool) -> Int32 {
        let code = aether_host_set_cursor_mode(on ? 1 : 0)
        NSLog("[ZControl] aether host op=setCursorMode on=%d code=%d", on ? 1 : 0, code)
        return code
    }

    func exitGame() -> Int32 {
        let code = aether_host_exit_game()
        NSLog("[ZControl] aether host op=exitGame code=%d", code)
        return code
    }

    func fastForward(_ on: Bool) -> Int32 {
        let code = aether_host_fast_forward(on ? 1 : 0)
        NSLog("[ZControl] aether host op=fastForward on=%d code=%d", on ? 1 : 0, code)
        return code
    }
}
