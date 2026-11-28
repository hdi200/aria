# -PariaComposeTrace only (see build.gradle.kts). Compose's own rules let R8 strip its
# trace calls as side-effect free; without optimization they stay in.
-dontoptimize
-keep class aria.skip.AriaComposeTrace { *; }
