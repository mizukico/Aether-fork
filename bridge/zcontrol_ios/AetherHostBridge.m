#include "AetherHostBridge.h"
#include "AetherHostBridgeExt.h"

#include "zcontrol_host_api.h"
#include "zcontrol_ios_bridge.h"

// Strong definitions for the five-function contract the Swift control layer
// declares in AetherHostBridge.h and weak-falls-back for on its own.
//
// Nothing here touches UIKit directly: the pages and the hold live in the
// Godot node (`zcontrol_host.cpp`), and the overlay installation lives in
// `ZControlOverlayHost.mm`. This file is only the join.

int aether_host_install_overlay(void) {
    return zc_ios_install_overlay();
}

int aether_host_set_present_hold(int on) {
    return zcontrol_host_set_present_hold(on);
}

int aether_host_open_modifier(void) {
    return zcontrol_host_open_modifier();
}

int aether_host_open_virtual_controls(void) {
    return zcontrol_host_open_virtual_controls();
}

int aether_host_modifier_available(void) {
    return zcontrol_host_modifier_available();
}

int aether_host_set_overlay_visible(int visible) {
    return zc_ios_set_overlay_visible(visible);
}

int aether_host_overlay_installed(void) {
    return zc_ios_overlay_installed();
}

int aether_host_exit_game(void) {
    return zcontrol_host_exit_game();
}

int aether_host_fast_forward(int on) {
    return zcontrol_host_fast_forward(on);
}

int aether_host_fast_forward_state(void) {
    return zcontrol_host_fast_forward_state();
}
