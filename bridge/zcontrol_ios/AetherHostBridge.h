#pragma once

// The only contract between this Swift control layer and the host application.
//
// The Godot side (engine bridge) implements these functions; this module ships a weak fallback for each, so the overlay
// builds and runs without Godot (every call then answers "not implemented" and the UI says so in one line).
//
// Ownership: the overlay is Swift/UIKit; this header is how it asks Aether to do the things only Aether can do.

#ifdef __cplusplus
extern "C" {
#endif

// MARK: - Shell

/// Hangs the control overlay above the Godot view. 0 = installed.
int aether_host_install_overlay(void);

/// Freezes (1) or resumes (0) the presentation of new frames. Simulation and audio keep running. 0 = ok.
int aether_host_set_present_hold(int on);

/// Opens Aether's own modifier page. 0 = it is on screen.
int aether_host_open_modifier(void);

/// Opens Aether's own virtual-controls page. 0 = it is on screen.
int aether_host_open_virtual_controls(void);

/// 1 = Aether has a modifier profile for the running game (xsystem4 / xsystem35), 0 = it has none.
int aether_host_modifier_available(void);

// MARK: - Input

/// A virtual key by its PC code (27 = Esc). pressed: 1 down, 0 up.
int aether_host_send_key(int vk, int pressed);

/// A mouse button by index (0 left, 1 right). pressed: 1 down, 0 up.
int aether_host_send_mouse_button(int button, int pressed);

/// Moves the host's pointer by a relative delta, in canvas pixels.
int aether_host_send_mouse_move(int dx, int dy);

/// A wheel delta: +120 one notch up, -120 one notch down.
int aether_host_send_mouse_wheel(int delta);

/// Tells the host the overlay drives the pointer. 0 = ok.
int aether_host_set_cursor_mode(int on);

/// Ends the game session. 0 = ok.
int aether_host_exit_game(void);

/// The fast-forward latch: 1 on, 0 off. What it does is the host's call (Aether holds Ctrl). 0 = ok.
int aether_host_fast_forward(int on);

#ifdef __cplusplus
}
#endif
