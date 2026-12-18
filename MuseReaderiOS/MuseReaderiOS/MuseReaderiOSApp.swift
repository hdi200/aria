//
//  MuseReaderiOSApp.swift
//  MuseReaderiOS
//
//  Created by Jack Gruber on 4/13/26.
//

import SwiftUI
import UIKit

final class MuseReaderAppDelegate: NSObject, UIApplicationDelegate {
    static var supportedInterfaceOrientations: UIInterfaceOrientationMask = .all

    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        Self.supportedInterfaceOrientations
    }

    @MainActor
    static func updateSupportedInterfaceOrientations(_ orientations: UIInterfaceOrientationMask) {
        supportedInterfaceOrientations = orientations

        let foregroundScenes = UIApplication.shared.connectedScenes.compactMap { scene -> UIWindowScene? in
            guard scene.activationState == .foregroundActive else {
                return nil
            }
            return scene as? UIWindowScene
        }

        for windowScene in foregroundScenes {
            windowScene.windows
                .first(where: \.isKeyWindow)?
                .rootViewController?
                .setNeedsUpdateOfSupportedInterfaceOrientations()

            let preferences = UIWindowScene.GeometryPreferences.iOS(
                interfaceOrientations: orientations
            )
            windowScene.requestGeometryUpdate(preferences)
        }
    }
}

@main
struct MuseReaderiOSApp: App {
    @UIApplicationDelegateAdaptor(MuseReaderAppDelegate.self) private var appDelegate

    init() {
        MusicNotationFont.registerBundledFonts()
        // The appearance setting (Light by default) is applied to the window by
        // AriaAppearanceRoot; a UIView appearance override would pin views to one style.
    }

    var body: some Scene {
        WindowGroup {
            AriaAppearanceRoot {
                ContentView()
            }
                .background(DuoHingeWatcher().ignoresSafeArea())
        }
    }
}
