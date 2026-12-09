#pragma once

// The only contract between this Swift control layer and the host application.
//
// The Godot side (engine bridge) implements these five functions; this module ships a weak fallback for each, so the
// overlay builds and runs without Godot (every call then answers "not implemented" and the UI says so in one line).
//
// Ownership: the overlay is Swift/UIKit; this header is how it asks Aether to do the things only Aether can do.

#ifdef __cplusplus
extern "C" {
#endif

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

/// Leaves the game and returns to the library. 0 = the request was queued.
int aether_host_exit_game(void);

/// Holds (1) / releases (0) the runtime's skip key (Ctrl). 0 = ok.
int aether_host_fast_forward(int on);

/// 1 while the skip key is held.
int aether_host_fast_forward_state(void);

/// Sends one key with a Windows VK code (`ZControl` speaks VK_*). 0 = queued,
/// -2 = the game cannot take input right now, -1 = not ready.
int aether_host_send_key(int vk, int pressed);

/// Presses / releases a mouse button at the virtual cursor. 0 = left, 1 = right.
int aether_host_send_mouse_button(int button, int pressed);

/// Moves the virtual cursor by a relative delta in viewport points.
int aether_host_send_mouse_move(int dx, int dy);

/// One wheel notch: +1 up, -1 down (the value Aether's own pad emits).
int aether_host_send_mouse_wheel(int delta);

/// Enters (1) / leaves (0) cursor mode. Entering re-centres the virtual cursor.
int aether_host_set_cursor_mode(int on);

/// The virtual cursor in viewport points, so the overlay can draw its own
/// cursor where the game will receive the click. Read-only; optional.
int aether_host_cursor_position(int *out_x, int *out_y);

#ifdef __cplusplus
}
#endif
