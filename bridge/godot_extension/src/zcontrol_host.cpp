#include "zcontrol_host_api.h"

#include <godot_cpp/classes/display_server.hpp>
#include <godot_cpp/classes/scene_tree.hpp>
#include <godot_cpp/classes/window.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/string_name.hpp>
#include <godot_cpp/variant/utility_functions.hpp>

#include <atomic>
#include <cstdint>

#if defined(__APPLE__)
#include <TargetConditionals.h>
#endif

#if defined(__APPLE__) && TARGET_OS_IPHONE
#include "zcontrol_ios_bridge.h"
#endif

#include "zcontrol_host.h"

namespace godot {

// The bridge between the Swift/UIKit control layer and this Godot app.
//
// It holds exactly what the overlay needs to ask Aether for: a presentation
// hold, the two host pages, and the modifier's availability. Every value the
// overlay reads synchronously is a cached scalar here, because a UIKit touch
// handler must never wait for a GDScript call; the two page openers queue a
// `call_deferred` on the main node and publish their answer through
// `take_open_result()`.
class ZControlHost : public Node {
    GDCLASS(ZControlHost, Node)

    static constexpr int kPending = INT32_MIN;
    static constexpr int kMaxInstallAttempts = 300;

    Node *main_ = nullptr;
    std::atomic<bool> present_hold_{false};
    std::atomic<bool> modifier_available_{false};
    std::atomic<bool> host_ready_{false};
    std::atomic<bool> fast_forward_{false};
    std::atomic<bool> cursor_mode_{false};
    std::atomic<int32_t> cursor_x_{0};
    std::atomic<int32_t> cursor_y_{0};
    std::atomic<int32_t> open_result_{0};

    bool installed_ = false;
    int install_attempts_ = 0;

protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("set_main", "main"), &ZControlHost::set_main);
        ClassDB::bind_method(D_METHOD("set_host_ready", "ready"), &ZControlHost::set_host_ready);
        ClassDB::bind_method(D_METHOD("set_present_hold", "on"), &ZControlHost::set_present_hold);
        ClassDB::bind_method(D_METHOD("present_hold_active"), &ZControlHost::present_hold_active);
        ClassDB::bind_method(D_METHOD("set_modifier_available", "available"), &ZControlHost::set_modifier_available);
        ClassDB::bind_method(D_METHOD("is_modifier_available"), &ZControlHost::is_modifier_available);
        ClassDB::bind_method(D_METHOD("open_host_modifier"), &ZControlHost::open_host_modifier);
        ClassDB::bind_method(D_METHOD("open_host_virtual_controls"), &ZControlHost::open_host_virtual_controls);
        ClassDB::bind_method(D_METHOD("take_open_result"), &ZControlHost::take_open_result);
        ClassDB::bind_method(D_METHOD("report_open_result", "code"), &ZControlHost::report_open_result);
        ClassDB::bind_method(D_METHOD("reset_fast_forward"), &ZControlHost::reset_fast_forward);
        ClassDB::bind_method(D_METHOD("set_cursor_position", "x", "y"), &ZControlHost::set_cursor_position);
    }

    void _notification(int p_what) {
        switch (p_what) {
            case NOTIFICATION_READY:
                g_instance = this;
                set_process(true);
                TryInstallOverlay();
                break;
            case NOTIFICATION_PROCESS:
                TryInstallOverlay();
                break;
            case NOTIFICATION_EXIT_TREE:
                if (g_instance == this) g_instance = nullptr;
                break;
            default:
                break;
        }
    }

public:
    // The single node the plain-C surface talks to; set on NOTIFICATION_READY.
    static ZControlHost *g_instance;

    void set_main(Object *main) { main_ = Object::cast_to<Node>(main); }

    void set_host_ready(bool ready) { host_ready_.store(ready); }

    void set_present_hold(bool on) { present_hold_.store(on); }

    bool present_hold_active() const { return present_hold_.load(); }

    void set_modifier_available(bool available) { modifier_available_.store(available); }

    bool is_modifier_available() const { return modifier_available_.load(); }

    int32_t open_host_modifier() {
        if (main_ == nullptr) return -1;
        if (!host_ready_.load() || !modifier_available_.load()) {
            open_result_.store(-2);
            return -2;
        }
        open_result_.store(kPending);
        // Aether's page is drawn inside the Godot canvas, i.e. under this UIKit
        // layer, so the overlay must have stepped aside already. Releasing the
        // hold here is the host-side guarantee that a stale freeze can never
        // sit behind that page (the overlay's own panel closes before calling).
        present_hold_.store(false);
        main_->call_deferred(StringName("_zcontrol_open_modifier"));
        return 0;
    }

    int32_t open_host_virtual_controls() {
        if (main_ == nullptr) return -1;
        if (!host_ready_.load()) {
            open_result_.store(-2);
            return -2;
        }
        open_result_.store(kPending);
        present_hold_.store(false);
        main_->call_deferred(StringName("_zcontrol_open_virtual_controls"));
        return 0;
    }

    int32_t take_open_result() { return open_result_.exchange(0); }

    void report_open_result(int32_t code) { open_result_.store(code); }

    /// Leaves the game for the library. The overlay has to be gone from the
    /// picture first, so the hold is released before the request is queued.
    int32_t exit_game() {
        if (main_ == nullptr) return -1;
        present_hold_.store(false);
        fast_forward_.store(false);
        main_->call_deferred(StringName("_zcontrol_exit_game"));
        return 0;
    }

    /// Holds / releases the runtime's skip key. `host_ready_` is the synchronous
    /// mirror of `_can_forward_game_input()`, so a key is never injected while
    /// Aether is loading, showing a modal, or has no game running.
    int32_t fast_forward(bool on) {
        if (main_ == nullptr) return -1;
        if (!host_ready_.load()) return -2;
        if (fast_forward_.load() == on) return 0;  // idempotent
        fast_forward_.store(on);
        main_->call_deferred(StringName("_zcontrol_fast_forward"), on);
        return 0;
    }

    bool fast_forward_state() const { return fast_forward_.load(); }

    /// Clears the cached state when a game returns to the library, so the next
    /// game does not start with the button reading "fast-forwarding".
    void reset_fast_forward() { fast_forward_.store(false); }

    // --- input forwarders -------------------------------------------------
    // Every one of these queues the same handler Aether's own virtual pad is
    // wired to (main.gd `_on_game_virtual_*`), so the engine sees exactly the
    // events its own controls would send. Nothing here reaches into the
    // engine's input ABI directly.

    int32_t send_key(int32_t vk, bool pressed) {
        if (main_ == nullptr) return -1;
        if (!host_ready_.load()) return -2;
        main_->call_deferred(StringName("_zcontrol_input_key"), vk, pressed);
        return 0;
    }

    int32_t send_mouse_button(int32_t button, bool pressed) {
        if (main_ == nullptr) return -1;
        if (!host_ready_.load()) return -2;
        main_->call_deferred(StringName("_zcontrol_input_button"), button, pressed);
        return 0;
    }

    int32_t send_mouse_move(int32_t dx, int32_t dy) {
        if (main_ == nullptr) return -1;
        if (!host_ready_.load()) return -2;
        main_->call_deferred(StringName("_zcontrol_input_move"), dx, dy);
        return 0;
    }

    int32_t send_mouse_wheel(int32_t delta) {
        if (main_ == nullptr) return -1;
        if (!host_ready_.load()) return -2;
        main_->call_deferred(StringName("_zcontrol_input_wheel"), delta);
        return 0;
    }

    int32_t set_cursor_mode(bool on) {
        if (main_ == nullptr) return -1;
        cursor_mode_.store(on);
        main_->call_deferred(StringName("_zcontrol_cursor_mode"), on);
        return 0;
    }

    /// Mirrored from GDScript after every cursor move; the only way the UIKit
    /// side can draw its cursor exactly where the game will get the click.
    void set_cursor_position(int32_t x, int32_t y) {
        cursor_x_.store(x);
        cursor_y_.store(y);
    }

    void cursor_position(int32_t *out_x, int32_t *out_y) const {
        if (out_x != nullptr) *out_x = cursor_x_.load();
        if (out_y != nullptr) *out_y = cursor_y_.load();
    }

private:
    void TryInstallOverlay() {
#if defined(__APPLE__) && TARGET_OS_IPHONE
        if (installed_) {
            set_process(false);
            return;
        }
        if (zcontrol_host_godot_view() == 0) return;  // no view yet; retry next frame
        if (install_attempts_ >= kMaxInstallAttempts) {
            set_process(false);
            return;
        }
        ++install_attempts_;
        const int code = zc_ios_install_overlay();
        if (code == 0) {
            installed_ = true;
            set_process(false);
            UtilityFunctions::print("[zcontrol] overlay installed");
        } else if (install_attempts_ == 1 || install_attempts_ % 60 == 0) {
            UtilityFunctions::print("[zcontrol] overlay install pending code=", code);
        }
#else
        installed_ = true;
        set_process(false);
#endif
    }
};

ZControlHost *ZControlHost::g_instance = nullptr;

void RegisterZControlHost() {
    ClassDB::register_class<ZControlHost>();
}

}  // namespace godot

// The node publishes itself through `ZControlHost::g_instance` so the plain-C
// surface (AetherHostBridge.m) can reach the same state the GDScript writes.

extern "C" {

int zcontrol_host_ready(void) {
    return godot::ZControlHost::g_instance != nullptr ? 1 : 0;
}

int zcontrol_host_set_present_hold(int on) {
    godot::ZControlHost *host = godot::ZControlHost::g_instance;
    if (host == nullptr) return -1;
    host->set_present_hold(on != 0);
    return 0;
}

int zcontrol_host_present_hold_active(void) {
    godot::ZControlHost *host = godot::ZControlHost::g_instance;
    return (host != nullptr && host->present_hold_active()) ? 1 : 0;
}

int zcontrol_host_open_modifier(void) {
    godot::ZControlHost *host = godot::ZControlHost::g_instance;
    if (host == nullptr) return -1;
    return host->open_host_modifier();
}

int zcontrol_host_open_virtual_controls(void) {
    godot::ZControlHost *host = godot::ZControlHost::g_instance;
    if (host == nullptr) return -1;
    return host->open_host_virtual_controls();
}

int zcontrol_host_modifier_available(void) {
    godot::ZControlHost *host = godot::ZControlHost::g_instance;
    return (host != nullptr && host->is_modifier_available()) ? 1 : 0;
}

int zcontrol_host_take_result(void) {
    godot::ZControlHost *host = godot::ZControlHost::g_instance;
    if (host == nullptr) return 0;
    return host->take_open_result();
}

int zcontrol_host_exit_game(void) {
    godot::ZControlHost *host = godot::ZControlHost::g_instance;
    if (host == nullptr) return -1;
    return host->exit_game();
}

int zcontrol_host_fast_forward(int on) {
    godot::ZControlHost *host = godot::ZControlHost::g_instance;
    if (host == nullptr) return -1;
    return host->fast_forward(on != 0);
}

int zcontrol_host_fast_forward_state(void) {
    godot::ZControlHost *host = godot::ZControlHost::g_instance;
    return (host != nullptr && host->fast_forward_state()) ? 1 : 0;
}

int zcontrol_host_send_key(int vk, int pressed) {
    godot::ZControlHost *host = godot::ZControlHost::g_instance;
    if (host == nullptr) return -1;
    return host->send_key(vk, pressed != 0);
}

int zcontrol_host_send_mouse_button(int button, int pressed) {
    godot::ZControlHost *host = godot::ZControlHost::g_instance;
    if (host == nullptr) return -1;
    return host->send_mouse_button(button, pressed != 0);
}

int zcontrol_host_send_mouse_move(int dx, int dy) {
    godot::ZControlHost *host = godot::ZControlHost::g_instance;
    if (host == nullptr) return -1;
    return host->send_mouse_move(dx, dy);
}

int zcontrol_host_send_mouse_wheel(int delta) {
    godot::ZControlHost *host = godot::ZControlHost::g_instance;
    if (host == nullptr) return -1;
    return host->send_mouse_wheel(delta);
}

int zcontrol_host_set_cursor_mode(int on) {
    godot::ZControlHost *host = godot::ZControlHost::g_instance;
    if (host == nullptr) return -1;
    return host->set_cursor_mode(on != 0);
}

int zcontrol_host_cursor_position(int32_t *out_x, int32_t *out_y) {
    godot::ZControlHost *host = godot::ZControlHost::g_instance;
    if (host == nullptr) return -1;
    host->cursor_position(out_x, out_y);
    return 0;
}

unsigned long long zcontrol_host_godot_view(void) {
    godot::ZControlHost *host = godot::ZControlHost::g_instance;
    godot::DisplayServer *server = godot::DisplayServer::get_singleton();
    if (host == nullptr || server == nullptr) return 0;
    godot::SceneTree *tree = host->get_tree();
    if (tree == nullptr) return 0;
    godot::Window *root = tree->get_root();
    if (root == nullptr) return 0;
    const int64_t handle = server->window_get_native_handle(
        godot::DisplayServer::WINDOW_VIEW, root->get_window_id());
    return handle > 0 ? static_cast<unsigned long long>(handle) : 0;
}

}  // extern "C"
