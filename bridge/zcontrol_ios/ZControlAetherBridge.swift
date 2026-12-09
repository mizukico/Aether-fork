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
    /// -2 = no window / no view controller yet (the caller retries next frame),
    /// -3 = called off the main thread.
    @objc(installInContainer:)
    static func install(inContainer container: UIView) -> Int32 {
        guard Thread.isMainThread else { return -3 }
        if overlay != nil { return 0 }
        // No child view controller here. The container is a plain view inside
        // the Godot/SwiftUI hierarchy, so declaring a parent controller for a
        // view that is not in that parent's view tree trips UIKit's containment
        // assertion: "child view controller … should have parent … but actual
        // parent is …". The overlay is only a view; the controller is used for
        // presenting and nothing else.
        guard let window = container.window else { return -2 }
        guard let host = owningViewController(of: container) ?? window.rootViewController else { return -2 }

        let adapter = ZEngineHostAether()
        ZHost.delegate = adapter

        let control = ZControlOverlay(host: host,
                                      session: ZGameSession(id: "aether-zcontrol", title: "Aether"))
        control.frame = container.bounds
        control.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        container.addSubview(control)

        let ticker = ZControlTicker(overlay: control)
        let link = CADisplayLink(target: ticker, selector: #selector(ZControlTicker.tick))
        link.add(to: .main, forMode: .common)
        ticker.link = link

        hostAdapter = adapter
        overlay = control
        Self.container = container
        Self.ticker = ticker
        NSLog("[ZControl] overlay installed vc=%@ container=%@",
              NSStringFromClass(type(of: host)), NSStringFromClass(type(of: container)))
        NSLog("[ZControl] overlay installed once")
        return 0
    }

    /// The view controller whose view tree holds `container`: view → superview
    /// → … → controller. That is the one controller UIKit considers responsible
    /// for this view, so it is the only safe presenter from here.
    private static func owningViewController(of view: UIView) -> UIViewController? {
        var responder: UIResponder? = view
        while let current = responder {
            if let controller = current as? UIViewController { return controller }
            responder = current.next
        }
        return nil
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
