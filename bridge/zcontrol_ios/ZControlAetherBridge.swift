import UIKit

/// The Godot side's way into the Swift control layer.
///
/// `ZControlOverlayHost.mm` creates the passthrough container, then calls
/// `installInContainer:` here. This file owns everything the control module
/// needs from a host: a presenting view controller, `ZHost.delegate` (so the
/// four capabilities land in `ZEngineHostAether` and therefore in the five C
/// functions), and the per-frame `tick()` the overlay expects.
@objc(ZControlAetherBridge)
final class ZControlAetherBridge: NSObject {
    /// Strong on purpose: `ZHost.delegate` is weak, and the adapter must
    /// outlive the install call.
    private static var hostAdapter: ZEngineHostAether?
    private static var overlay: ZControlOverlay?
    private static var container: UIView?
    private static var ticker: ZControlTicker?

    /// Hangs the overlay in `container`. 0 = installed.
    /// -2 = no window/root view controller yet (the caller retries next frame),
    /// -3 = called off the main thread.
    @objc(installInContainer:)
    static func install(inContainer container: UIView) -> Int32 {
        guard Thread.isMainThread else { return -3 }
        if overlay != nil { return 0 }
        guard let root = container.window?.rootViewController else { return -2 }

        // A child controller of our own, not Godot's: the overlay presents
        // sheets (the guide's document picker) and must not reconfigure the
        // controller Aether already swaps at runtime.
        let host = UIViewController()
        host.view.backgroundColor = .clear
        host.view.frame = container.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        root.addChild(host)
        container.addSubview(host.view)
        host.didMove(toParent: root)

        let adapter = ZEngineHostAether()
        ZHost.delegate = adapter

        let control = ZControlOverlay(host: host,
                                      session: ZGameSession(id: "aether-zcontrol", title: "Aether"))
        control.frame = host.view.bounds
        control.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.view.addSubview(control)

        let ticker = ZControlTicker(overlay: control)
        let link = CADisplayLink(target: ticker, selector: #selector(ZControlTicker.tick))
        link.add(to: .main, forMode: .common)
        ticker.link = link

        hostAdapter = adapter
        overlay = control
        Self.container = container
        Self.ticker = ticker
        NSLog("[ZControl] overlay installed host=%@", NSStringFromClass(type(of: root)))
        return 0
    }

    @objc(setVisible:)
    static func setVisible(_ visible: Bool) {
        container?.isHidden = !visible
    }
}

/// `CADisplayLink` retains its target and the run loop retains the link, so the
/// link is weak here and the overlay is weak inside — no cycle, no leak.
private final class ZControlTicker: NSObject {
    weak var overlay: ZControlOverlay?
    weak var link: CADisplayLink?

    init(overlay: ZControlOverlay) {
        self.overlay = overlay
        super.init()
    }

    @objc func tick() {
        overlay?.tick()
    }

    deinit {
        link?.invalidate()
    }
}
