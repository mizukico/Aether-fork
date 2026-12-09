#import <UIKit/UIKit.h>

#include "zcontrol_host_api.h"
#include "zcontrol_ios_bridge.h"

// The container that carries the Swift overlay.
//
// It spans the whole Godot view, but it must never eat a touch it does not
// own: when hit-testing ends on the container itself (nothing inside the
// overlay claimed the point) the container answers nil, so UIKit keeps going
// and the Godot view underneath receives the touch. This is the same rule
// `native_controls_overlay.mm` uses for the virtual-controls layer, only
// mirrored: that one returns the Godot view for its own regions, this one
// returns nil for everything the control layer does not claim.
@interface ZControlContainerView : UIView
@end

@implementation ZControlContainerView

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    return hit == self ? nil : hit;
}

@end

// Implemented by ZControlAetherBridge.swift, compiled into the iOS Swift
// archive. Returns 0 once the overlay is in the hierarchy.
@interface ZControlAetherBridge : NSObject
+ (int)installInContainer:(UIView *)container;
@end

static void ZCOnMainThread(dispatch_block_t block) {
    if ([NSThread isMainThread]) {
        block();
    } else {
        dispatch_sync(dispatch_get_main_queue(), block);
    }
}

static ZControlContainerView *g_container = nil;

int zc_ios_install_overlay(void) {
    __block int code = -3;
    ZCOnMainThread(^{
        if (g_container != nil) {
            code = 0;
            return;
        }
        UIView *godot = (__bridge UIView *)(void *)zcontrol_host_godot_view();
        if (godot == nil) return;

        ZControlContainerView *container = [[ZControlContainerView alloc] initWithFrame:godot.bounds];
        container.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        container.backgroundColor = UIColor.clearColor;
        container.opaque = NO;
        container.multipleTouchEnabled = YES;
        [godot addSubview:container];

        code = (int)[ZControlAetherBridge installInContainer:container];
        if (code != 0) {
            [container removeFromSuperview];
            return;
        }
        g_container = container;
    });
    return code;
}

int zc_ios_overlay_installed(void) {
    return g_container != nil ? 1 : 0;
}

int zc_ios_set_overlay_visible(int visible) {
    __block int code = -1;
    ZCOnMainThread(^{
        if (g_container == nil) return;
        g_container.hidden = (visible == 0);
        code = 0;
    });
    return code;
}
