#pragma once

// Lets the Swift control layer call the five host functions of
// AetherHostBridge.h. Passed to swiftc as `-import-objc-header` by
// `bridge/godot_extension/CMakeLists.txt` (the module has no Xcode target of
// its own, so a bridging header is the only way in).

#include "AetherHostBridge.h"
#include "AetherHostBridgeExt.h"
