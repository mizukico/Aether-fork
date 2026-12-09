#pragma once

#include <stdint.h>

// Plain-C surface of the Godot-side control host.
//
// `zcontrol_host.cpp` owns the `ZControlHost` node and the state the UIKit
// overlay reads; this header is how the iOS bridge
// (`bridge/zcontrol_ios/AetherHostBridge.m`) and the overlay host reach it
// without pulling godot-cpp into an Objective-C++ translation unit.
//
// Every function is safe to call from the iOS main thread: the Godot main loop
// runs on that thread, and the only cross-language step (opening Aether's own
// pages) is queued with `call_deferred`, never executed inside the caller.

#ifdef __cplusplus
extern "C" {
#endif

/// 1 once the GDScript side has created the node and attached `main`.
int zcontrol_host_ready(void);

/// Freezes (1) / resumes (0) the presentation of new frames.
/// 0 = ok, -1 = the control host is not ready yet.
int zcontrol_host_set_present_hold(int on);

/// 1 while the hold above is active.
int zcontrol_host_present_hold_active(void);

/// Queues Aether's own modifier page on the main node.
/// 0 = queued, -1 = not ready, **-2 = not openable** (no game running, no
/// profile for this runtime, or a Godot modal is already up).
int zcontrol_host_open_modifier(void);

/// Queues Aether's own virtual-controls pad. Same return contract.
int zcontrol_host_open_virtual_controls(void);

/// 1 when the running game has a modifier profile (mirror of
/// `has_modifier` in `main.gd`), 0 otherwise.
int zcontrol_host_modifier_available(void);

/// Takes the result of the last queued open: 0 = opened, -2 = refused by the
/// GDScript re-check, `INT32_MIN` = still pending, 0 = nothing was queued.
int zcontrol_host_take_result(void);

/// The Godot root `UIView` as an integer, 0 when the display server cannot
/// provide one yet.
unsigned long long zcontrol_host_godot_view(void);

/// Asks the main node to leave the game for the library
/// (`main.gd` `_exit_game_for_go_back`). Releases the presentation hold first.
/// 0 = queued, -1 = not ready.
int zcontrol_host_exit_game(void);

/// Holds (1) / releases (0) the runtime's skip key (Ctrl). Idempotent: a repeat
/// call with the same state sends nothing. 0 = ok, -2 = the game cannot take
/// input right now, -1 = not ready.
int zcontrol_host_fast_forward(int on);

/// 1 while the skip key is held.
int zcontrol_host_fast_forward_state(void);

/// The input forwarders. Each queues the same handler Aether's own virtual pad
/// uses (see main.gd `_on_game_virtual_*`), never a parallel lower-level path.
/// 0 = queued, -1 = not ready, -2 = the game cannot take input right now.
int zcontrol_host_send_key(int vk, int pressed);
int zcontrol_host_send_mouse_button(int button, int pressed);
int zcontrol_host_send_mouse_move(int dx, int dy);
int zcontrol_host_send_mouse_wheel(int delta);
int zcontrol_host_set_cursor_mode(int on);

/// The virtual cursor in viewport points. 0 = ok, -1 = not ready.
int zcontrol_host_cursor_position(int32_t *out_x, int32_t *out_y);

#ifdef __cplusplus
}
#endif
