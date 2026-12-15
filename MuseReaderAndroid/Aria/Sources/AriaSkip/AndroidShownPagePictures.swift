import Foundation
import SwiftUI

/// The page pictures on screen now, so a page that moves to a new view (View mode to Edit and
/// back) can show the old view's picture until its own is drawn at the new size. Without it the
/// score went blank at every switch. Keeps the last closed pages' pictures alive for half a second:
/// the old view is gone before the list creates the new one.
@MainActor
enum AndroidShownPagePictures {
    private struct Entry {
        let data: Data
        weak var image: UIImage?
    }

    private static var entries: [Entry] = []
    /// Edit can have more than one page open, and the one to carry over may close first.
    private static var justClosed: [UIImage] = []
    private static var closeCount = 0

    static func remember(_ image: UIImage, for data: Data?) {
        entries.removeAll { $0.image == nil || $0.data == data }
        guard let data else { return }
        entries.append(Entry(data: data, image: image))
    }

    /// The view showing this picture is closing.
    static func keepBriefly(_ image: UIImage) {
        justClosed = justClosed.suffix(2) + [image]
        closeCount &+= 1
        let current = closeCount
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 500_000_000)
            if closeCount == current { justClosed = [] }
        }
    }

    static func picture(for data: Data?) -> UIImage? {
        guard let data else { return nil }
        return entries.last { $0.data == data }?.image
    }
}

/// A new page view's hold on the picture it took over. Not observed: the view reads it while it
/// draws, and its own picture arriving is what redraws it.
@MainActor
final class AndroidCarriedPagePicture {
    private var image: UIImage?
    private var data: Data?
    private var finished = false

    /// The picture to show while the view has none of its own.
    func picture(for data: Data?) -> UIImage? {
        guard !finished else { return nil }
        if image == nil || self.data != data {
            image = AndroidShownPagePictures.picture(for: data)
            self.data = data
        }
        return image
    }

    func drop() {
        finished = true
        image = nil
        data = nil
    }
}
