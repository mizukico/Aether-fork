# `bridge/zcontrol_ios` — the UIKit control layer's host side

The Swift/UIKit control layer (`bots/aether-port/control`) is pure UIKit: it draws the bar, the panel, the long-press
menu, the eight expand buttons and the guide, and it knows only four capabilities of its host. Everything that touches
Godot lives here.

## Files

| File | Lines | What it does |
|---|---:|---|
| `ZControlOverlayHost.mm` | 82 | Owns the passthrough container on the Godot view; implements `zc_ios_install_overlay` / `zc_ios_set_overlay_visible`; calls the Swift install entry |
| `AetherHostBridge.m` | 76 | Strong definitions of the fourteen C functions in `AetherHostBridge.h` (+ the two extras), each forwarded to its owner |
| `AetherHostBridge.h` | 60 | **Verbatim copy** of `control/AetherHostBridge.h` — the frontend's contract; do not edit here |
| `AetherHostBridgeExt.h` | 24 | `aether_host_set_overlay_visible` / `aether_host_overlay_installed` |
| `AetherZControl-Bridging-Header.h` | 9 | Lets swiftc see the C contract (`-import-objc-header`) |
| `ZControlAetherBridge.swift` | 95 | Host-side Swift: owning view controller (responder chain, presenter only), `ZHost.delegate`, `CADisplayLink` → `overlay.tick()`, `setVisible` |
| `zcontrol_ios_bridge.h` | 28 | C surface between `zcontrol_host.cpp` and the two `.mm` files |
| `swift/*.swift` | 5689 | **Copies** of the ten control-layer Swift files, so the fork builds without an outside checkout |

## The ten module files are copies

`swift/*.swift` is a snapshot of `D:\Open-work\bots\aether-port\control`:

| File | Lines | sha256 (first 12) |
|---|---:|---|
| `ZControl.swift` | 3186 | `280C14323746` |
| `ZControlMetrics.swift` | 431 | `5BFF941EEEA2` |
| `ZControlSupport.swift` | 35 | `78CFA938EEC6` |
| `ZEngineHost.swift` | 54 | `FAD0D9C5AA99` |
| `ZEngineHostAether.swift` | 41 | `D00B133AADD0` |
| `ZGuide.swift` | 1166 | `50EA4A89750C` |
| `ZLogFiles.swift` | 258 | `F20C617AA638` |
| `ZMainThreadWatchdog.swift` | 255 | `A5F5910FC1B0` |
| `ZPDFScroll.swift` | 225 | `731EF9D799EC` |
| `ZRenderPause.swift` | 38 | `F6D4A076C455` |

When the frontend changes one of them, re-copy it here and bump this table; the fork's CI only sees this tree.

## Wiring, end to end

```
GDScript main.gd
  └─ _build_ui(): ClassDB.instantiate("ZControlHost") → add_child → set_main(self)
       └─ ZControlHost (zcontrol_host.cpp)  NOTIFICATION_READY
            └─ zc_ios_install_overlay()  (ZControlOverlayHost.mm)
                 ├─ DisplayServer::window_get_native_handle(WINDOW_VIEW)  → UIView
                 ├─ ZControlContainerView (hitTest: nil unless the overlay claims it)
                 └─ [ZControlAetherBridge installInContainer:]  (Swift)
                      ├─ owningViewController(of: container) — presenter only, no containment
                      ├─ ZHost.delegate = ZEngineHostAether()
                      └─ ZControlOverlay(host:session:) + CADisplayLink → tick()
```

The four capabilities come back down as C functions:

| Swift (`ZEngineHostAether`) | `AetherHostBridge.h` | Owner |
|---|---|---|
| `setPresentHold` | `aether_host_set_present_hold` | `zcontrol_host.cpp` → atomic flag → `main.gd` `_update_frame()` gate |
| `openHostModifier` | `aether_host_open_modifier` | `zcontrol_host.cpp` → `call_deferred("_zcontrol_open_modifier")` |
| `openHostVirtualControls` | `aether_host_open_virtual_controls` | → `call_deferred("_zcontrol_open_virtual_controls")` |
| `isModifierAvailable` | `aether_host_modifier_available` | mirror of `has_modifier` in `_sync_game_virtual_controls()` |
| `exitGame` | `aether_host_exit_game` | `zcontrol_host.cpp` → `call_deferred("_zcontrol_exit_game")` → `main.gd` `_exit_game_for_go_back()` |
| `fastForward(on)` | `aether_host_fast_forward` | `call_deferred("_zcontrol_fast_forward")` → `player.send_key_event(on, 0x11, 0, 0)` |
| `fastForwardState` | `aether_host_fast_forward_state` | atomic mirror; reset by `_return_to_library_after_runtime_exit()` |
| `sendKey(vk:pressed:)` | `aether_host_send_key` | → `_zcontrol_input_key` → `main.gd` `_on_game_virtual_key_event` (`:20288`) |
| `sendMouseButton(_:pressed:)` | `aether_host_send_mouse_button` | → `_on_game_virtual_pointer_button` (`:20353`) |
| `sendMouseMove(dx:dy:)` | `aether_host_send_mouse_move` | → `_on_game_virtual_pointer_move` (`:20335`) at the virtual cursor |
| `sendMouseWheel(_:)` | `aether_host_send_mouse_wheel` | → `_on_game_virtual_pointer_scroll` (`:20381`), ±1 per notch |
| `setCursorMode(_:)` | `aether_host_set_cursor_mode` | re-centres the virtual cursor; Aether's own cursor is only drawn while its pad panel is open |
| `cursorPosition()` | `aether_host_cursor_position` | read-only mirror for drawing the overlay's own cursor |

## Rules this side keeps

1. **The hold never touches `present_hold_frames`.** `_clear_game_input_capture()` zeroes that variable
   (`main.gd:19060`) and opening Aether's modifier calls it (`main.gd:20183`); a dedicated flag survives.
2. **Opening a host page releases the hold first.** Aether's modifier and pad are drawn inside the Godot canvas, i.e.
   *under* this UIKit layer, so the overlay must step aside; `zcontrol_host.cpp` also clears the flag itself so a stale
   freeze can never sit behind that page.
3. **Touches it does not own fall through.** The container returns `nil` for any point the overlay's own `hitTest`
   did not claim, which is how the game keeps receiving taps outside the bar and panel.
4. **Nothing here reads game memory or injects input.** Aether runs the game; this layer only draws and asks.
