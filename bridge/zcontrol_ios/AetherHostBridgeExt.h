#pragma once

// Extra host functions the control layer may call beyond the five in
// AetherHostBridge.h. Kept separate so the frontend's contract header stays
// byte-identical to `bots/aether-port/control/AetherHostBridge.h`.
//
// `aether_host_set_overlay_visible(0)` hides the whole overlay (bar included)
// and makes it take no touches; use it while a Godot-side modal such as the
// first-launch legal sheet is on screen, because that dialog is drawn inside
// the Godot canvas and therefore sits *under* this UIKit layer.

#ifdef __cplusplus
extern "C" {
#endif

/// 1 = visible, 0 = hidden. 0 = ok, -1 = the overlay is not installed.
int aether_host_set_overlay_visible(int visible);

/// 1 when the overlay is in the view hierarchy.
int aether_host_overlay_installed(void);

#ifdef __cplusplus
}
#endif
