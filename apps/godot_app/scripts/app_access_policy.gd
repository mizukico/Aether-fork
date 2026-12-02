extends RefCounted

static func purchases_supported(platform_name: String) -> bool:
    return platform_name in ["iOS", "macOS"]

static func catalog_limit_enabled(_platform_name: String, _debug_build: bool, _secret_unlocked: bool) -> bool:
    # This self-built distribution does not enforce the paid catalog item limit.
    return false

static func beta_access_enforced(_platform_name: String, _debug_build: bool) -> bool:
    # This fork does not gate runtime launch behind Coffee purchases.
    return false

static func coffee_sponsorship_available(platform_name: String) -> bool:
    return platform_name in ["Android", "Linux"]
