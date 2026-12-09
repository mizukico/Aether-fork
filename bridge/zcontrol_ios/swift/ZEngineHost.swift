import Foundation

/// Everything the control layer may ask of its host — four capabilities, because Aether runs the game itself: it owns
/// input, its own modifier (斗神都市3 has a full profile in `xsystem_modifiers.json`) and its own virtual controls. This
/// layer only brings the shell, so it never sends a key, a click or a wheel notch, and it never reads game memory.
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
}
