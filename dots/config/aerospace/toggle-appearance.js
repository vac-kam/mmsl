// Toggle light/dark with the same animated cross-fade as Control Center. System Events'
// "set dark mode" switches instantly, without the transition. Uses private SkyLight/AppKit API.
ObjC.import("Cocoa");
$.NSBundle.bundleWithPath("/System/Library/PrivateFrameworks/SkyLight.framework").load;
ObjC.bindFunction("SLSGetAppearanceThemeLegacy", ["bool", []]);
ObjC.bindFunction("SLSSetAppearanceThemeNotifying", ["void", ["bool", "bool"]]);

$.SLSSetAppearanceThemeNotifying(!$.SLSGetAppearanceThemeLegacy(), false);
$.NSClassFromString("NSGlobalPreferenceTransition").transition.postChangeNotificationCompletionHandler(0, () => {});

// Keep the process alive while the transition plays
$.NSRunLoop.currentRunLoop.runUntilDate($.NSDate.dateWithTimeIntervalSinceNow(1));
