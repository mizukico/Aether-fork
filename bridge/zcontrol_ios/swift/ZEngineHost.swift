import Foundation

/// Everything the control layer may ask of its host: the shell's presentation hooks, the two pages Aether brings itself,
/// and the input surface the overlay drives. Nothing here knows how the game is implemented.
protocol ZEngineHost: AnyObject {
    /// Freeze (`true`) or resume (`false`) the presentation of new frames. The game keeps simulating and its audio keeps
    /// playing; only the picture stops changing, so the live glass is not recomposited against a new frame every tick.
    /// Returns 0 on success, or a negative code.
    func setPresentHold(_ on: Bool) -> Int32

    /// 0 = Aether's own modifier is on screen.
    func openHostModifier() -> Int32

    /// 0 = Aether's own virtual-controls page is on screen.
    func openHostVirtualControls() -> Int32

    /// Read-only: lets the modifier entry be greyed out before the tap instead of only after it.
    func isModifierAvailable() -> Bool

    // MARK: - Input

    /// A virtual key by its PC code (27 = Esc), pressed or released.
    func sendKey(_ vk: Int32, pressed: Bool) -> Int32

    /// A mouse button by index (0 left, 1 right), pressed or released at the host's pointer.
    func sendMouseButton(_ button: Int32, pressed: Bool) -> Int32

    /// Moves the host's pointer by a relative delta, in canvas pixels.
    func sendMouseMove(_ dx: Int32, _ dy: Int32) -> Int32

    /// A wheel delta: +120 is one notch up, -120 one notch down.
    func sendMouseWheel(_ delta: Int32) -> Int32

    /// Tells the host the overlay is driving the pointer (its own cursor / virtual controls may step aside).
    func setCursorMode(_ on: Bool) -> Int32

    /// Ends the game session.
    func exitGame() -> Int32

    /// The host's fast-forward latch. It decides what "on" means (Aether holds Ctrl); `true`/`false` is the state we ask for.
    func fastForward(_ on: Bool) -> Int32
}

/// Where the module finds its host. Unset means the stub, which is how the demo and the static checks run.
enum ZHost {
    /// Weak on purpose: the host owns the overlay, not the other way round.
    static weak var delegate: ZEngineHost?

    static var engine: ZEngineHost { delegate ?? ZEngineHostStub.shared }

    static var isStubbed: Bool { delegate == nil }
}

/// Answers every call with "not supported" and logs the operation once, so a bare host still runs the whole UI and a
/// device log says exactly which capability is missing (never a crash, never a silent no-op).
final class ZEngineHostStub: ZEngineHost {
    static let shared = ZEngineHostStub()

    private var reported: Set<String> = []
    private let lock = NSLock()

    private init() {}

    private func unsupported(_ op: String) -> Int32 {
        lock.lock()
        let first = reported.insert(op).inserted
        lock.unlock()
        if first { NSLog("[ZControl] engine host unsupported op=%@", op) }
        return -1
    }

    func setPresentHold(_ on: Bool) -> Int32 { unsupported(on ? "setPresentHold(1)" : "setPresentHold(0)") }
    func openHostModifier() -> Int32 { unsupported("openHostModifier") }
    func openHostVirtualControls() -> Int32 { unsupported("openHostVirtualControls") }
    func isModifierAvailable() -> Bool { unsupported("isModifierAvailable") == 0 }

    func sendKey(_ vk: Int32, pressed: Bool) -> Int32 { unsupported("sendKey") }
    func sendMouseButton(_ button: Int32, pressed: Bool) -> Int32 { unsupported("sendMouseButton") }
    func sendMouseMove(_ dx: Int32, _ dy: Int32) -> Int32 { unsupported("sendMouseMove") }
    func sendMouseWheel(_ delta: Int32) -> Int32 { unsupported("sendMouseWheel") }
    func setCursorMode(_ on: Bool) -> Int32 { unsupported(on ? "setCursorMode(1)" : "setCursorMode(0)") }
    func exitGame() -> Int32 { unsupported("exitGame") }
    func fastForward(_ on: Bool) -> Int32 { unsupported(on ? "fastForward(1)" : "fastForward(0)") }
}
