#pragma once

// iOS side of the control host: the piece that owns UIKit.
//
// `ZControlOverlayHost.mm` implements these; `zcontrol_host.cpp` calls the
// first one once the Godot view exists, and `AetherHostBridge.m` forwards the
// C contract's `aether_host_install_overlay` / `aether_host_set_overlay_visible`
// to them.

#ifdef __cplusplus
extern "C" {
#endif

/// Hangs the control overlay above the Godot view. Idempotent.
/// 0 = installed (or already installed), -2 = no window/root controller yet,
/// -3 = not on the main thread / no Godot view.
int zc_ios_install_overlay(void);

/// 1 when the overlay container is in the hierarchy.
int zc_ios_overlay_installed(void);

/// Shows (1) / hides (0) the whole overlay. Hiding also stops it taking
/// touches, which is what a first-launch legal sheet needs.
int zc_ios_set_overlay_visible(int visible);

#ifdef __cplusplus
}
#endif
