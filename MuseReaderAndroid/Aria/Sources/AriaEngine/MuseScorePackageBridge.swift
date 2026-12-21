// Android's MuseScorePackageBridge: reads MSCZ/MSCX/MusicXML/MXL files the way the iOS
// bridge does (MuseReaderiOS/MuseReaderiOS/Bridge/MuseScorePackageBridge.mm), with the same
// zip reader (MSRZipArchive.cpp, compiled into libaria_engine.so) and error messages.

@_implementationOnly import AriaRenderCoreCxx
@_implementationOnly import CxxStdlib
import Foundation

// Android only: the iOS app has its own Objective-C++ bridge.

private let containerPath = "META-INF/container.xml"

private let preferredThumbnailPaths = [
    "Thumbnails/thumbnail.png",
    "Thumbnails/thumbnail.jpg",
    "Thumbnails/thumbnail.jpeg",
    "thumbnail.png",
    "thumbnail.jpg",
    "thumbnail.jpeg",
    "preview.png",
    "preview.jpg",
    "preview.jpeg",
]

private func stringFromUTF8Data(_ data: Data?) -> String? {
    guard let data else {
        return nil
    }
    return String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1)
}

private func firstCaptureGroup(_ pattern: String, _ source: String) -> String? {
    guard let expression = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else {
        return nil
    }
    let fullRange = NSRange(source.startIndex..<source.endIndex, in: source)
    guard let match = expression.firstMatch(in: source, options: [], range: fullRange), match.numberOfRanges >= 2,
          let groupRange = Range(match.range(at: 1), in: source) else {
        return nil
    }
    return String(source[groupRange])
}

private func pathExtension(_ path: String) -> String {
    (path as NSString).pathExtension.lowercased()
}

private func isMusicXMLPathExtension(_ pathExtension: String) -> Bool {
    let lowercased = pathExtension.lowercased()
    return lowercased == "musicxml" || lowercased == "xml"
}

private func isMusicXMLDocument(_ xml: String) -> Bool {
    firstCaptureGroup("<\\s*(score-partwise|score-timewise)\\b", xml) != nil
}

// MuseScore lists the style, the score and each part (Excerpts/...) as root files, and the
// style comes first. The score is the first .mscx outside Excerpts/.
private func preferredScorePath(_ paths: [String]) -> String? {
    let scores = paths.filter { pathExtension($0) == "mscx" }
    return scores.first { !$0.hasPrefix("Excerpts/") } ?? scores.first
}

// container.xml is XML, so an attribute value has its entities escaped: an MXL named
// "Salt & Pepper" lists full-path="Salt &amp; Pepper.musicxml". Decode the value back to
// the zip entry name.
// Keep in step with XMLAttributeValueDecoded in the iOS MuseScorePackageBridge.mm.
private func xmlAttributeValueDecoded(_ value: String) -> String {
    guard value.contains("&"),
          let entity = try? NSRegularExpression(pattern: "&(amp|lt|gt|quot|apos|#[0-9]+|#[xX][0-9A-Fa-f]+);") else {
        return value
    }
    var result = value
    let matches = entity.matches(in: value, options: [], range: NSRange(value.startIndex..<value.endIndex, in: value))
    for match in matches.reversed() {
        guard let whole = Range(match.range, in: result), let nameRange = Range(match.range(at: 1), in: value) else {
            continue
        }
        let name = String(value[nameRange])
        let replacement: String?
        switch name {
        case "amp": replacement = "&"
        case "lt": replacement = "<"
        case "gt": replacement = ">"
        case "quot": replacement = "\""
        case "apos": replacement = "'"
        default:
            let isHex = name.hasPrefix("#x") || name.hasPrefix("#X")
            let digits = name.dropFirst(isHex ? 2 : 1)
            replacement = UInt32(digits, radix: isHex ? 16 : 10).flatMap(Unicode.Scalar.init).map { String(Character($0)) }
        }
        if let replacement {
            result.replaceSubrange(whole, with: replacement)
        }
    }
    return result
}

private func rootScorePathFromContainer(_ containerXML: String, includeMusicXML: Bool) -> String? {
    guard let expression = try? NSRegularExpression(pattern: "full-path\\s*=\\s*(?:\"([^\"]+)\"|'([^']+)')") else {
        return nil
    }
    let fullRange = NSRange(containerXML.startIndex..<containerXML.endIndex, in: containerXML)
    let rootFilePaths = expression.matches(in: containerXML, options: [], range: fullRange).compactMap { match -> String? in
        for group in 1..<match.numberOfRanges {
            if let range = Range(match.range(at: group), in: containerXML) {
                return xmlAttributeValueDecoded(String(containerXML[range]))
            }
        }
        return nil
    }
    if let scorePath = preferredScorePath(rootFilePaths) {
        return scorePath
    }
    if includeMusicXML {
        return rootFilePaths.first { isMusicXMLPathExtension(pathExtension($0)) }
    }
    return nil
}

// The score inside an MSCZ, found the way the engine finds it (MscReader::readScoreFile
// in src/engraving/infrastructure/mscreader.cpp): the .mscx named after the .mscz, else
// the first .mscx at the top of the zip, in zip order. container.xml isn't used, so the
// library shows the score the engine opens, and a file name with "&" needs no decoding
// (BUG-082). Keep in step with MainScorePathInMSCZ in the iOS MuseScorePackageBridge.mm.
private func mainScorePathInMSCZ(_ zipEntries: [String], url: URL) -> String? {
    let baseName = url.deletingPathExtension().lastPathComponent
    let mainFileName = (baseName.isEmpty ? "score" : baseName) + ".mscx"
    if zipEntries.contains(mainFileName) {
        return mainFileName
    }
    return zipEntries.first { !$0.contains("/") && pathExtension($0) == "mscx" }
}

private func rootScorePathFromEntries(_ entries: [String], includeMusicXML: Bool) -> String? {
    if let mscx = preferredScorePath(entries) {
        return mscx
    }
    if includeMusicXML {
        return entries.first { $0 != containerPath && isMusicXMLPathExtension(pathExtension($0)) }
    }
    return nil
}

private func hasSupportedPreviewExtension(_ entryPath: String) -> Bool {
    ["png", "jpg", "jpeg"].contains(pathExtension(entryPath))
}

private func localizedCaseInsensitiveSorted(_ strings: [String]) -> [String] {
    strings.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
}

private func previewPathsFromEntries(_ entries: [String]) -> [String] {
    var previewPaths: [String] = []
    func add(_ path: String) {
        if !previewPaths.contains(path) {
            previewPaths.append(path)
        }
    }
    for preferredPath in preferredThumbnailPaths {
        for entry in entries where entry.caseInsensitiveCompare(preferredPath) == .orderedSame && hasSupportedPreviewExtension(entry) {
            add(entry)
        }
    }
    for entry in entries where entry.lowercased().hasPrefix("thumbnails/") && hasSupportedPreviewExtension(entry) {
        add(entry)
    }
    for entry in entries {
        let lowercasedName = (entry as NSString).lastPathComponent.lowercased()
        if hasSupportedPreviewExtension(entry) && (lowercasedName.contains("thumbnail") || lowercasedName.contains("preview")) {
            add(entry)
        }
    }
    return localizedCaseInsensitiveSorted(previewPaths)
}

private func thumbnailData(from previewAssets: [MSRPreviewAsset]) -> Data? {
    for preferredPath in preferredThumbnailPaths {
        if let asset = previewAssets.first(where: { $0.path.caseInsensitiveCompare(preferredPath) == .orderedSame }) {
            return asset.imageData
        }
    }
    return previewAssets.first?.imageData
}

open class MuseScorePackageBridge: NSObject, @unchecked Sendable {
    public override init() {}

    open func loadDocument(at url: URL) throws -> MSRDocumentPayload {
        let fileExtension = url.pathExtension.lowercased()

        if fileExtension == "mscx" || isMusicXMLPathExtension(fileExtension) {
            let scoreData = try Data(contentsOf: url, options: .mappedIfSafe)
            guard let scoreXML = stringFromUTF8Data(scoreData) else {
                throw bridgeError(.invalidScoreEncoding, "This MSCX file could not be decoded as text.")
            }
            let isMSCX = fileExtension == "mscx"
            if !isMSCX && !isMusicXMLDocument(scoreXML) {
                throw bridgeError(.unsupportedFormat, "This XML file is not a score-partwise or score-timewise MusicXML document.")
            }
            return MSRDocumentPayload(format: isMSCX ? .MSCX : .musicXML, rootFilePath: url.lastPathComponent,
                                      scoreXML: scoreXML, packageEntries: [], previewAssets: [], thumbnailData: nil)
        }

        let isMSCZ = fileExtension == "mscz"
        let isMXL = fileExtension == "mxl"
        guard isMSCZ || isMXL else {
            throw bridgeError(.unsupportedFormat, "Only MSCZ, MSCX, MusicXML, and MXL files are supported right now.")
        }

        let archiveData = try Data(contentsOf: url, options: .mappedIfSafe)
        var archive = msr.ZipArchive()
        var zipError = std.string()
        let opened = archiveData.withUnsafeBytes { raw in
            aria.zipOpen(&archive, raw.bindMemory(to: UInt8.self).baseAddress, raw.count, &zipError)
        }
        guard opened else {
            throw bridgeError(.invalidArchive, "The score package is invalid: \(makeString(zipError))")
        }

        func dataForEntry(_ entryPath: String) throws -> Data {
            var output = aria.Bytes()
            var message = std.string()
            guard aria.zipExtract(archive, std.string(entryPath), &output, &message) else {
                throw bridgeError(.invalidArchive, "Could not read archive entry \(entryPath): \(makeString(message))")
            }
            return makeData(output)
        }

        let zipEntries = archive.entryNames().map { makeString($0) }
        let entries = localizedCaseInsensitiveSorted(zipEntries)
        let scorePath: String?
        if isMSCZ {
            scorePath = mainScorePathInMSCZ(zipEntries, url: url)
        } else {
            // A container that names a file the zip doesn't hold: look for the score instead.
            let containerXML = stringFromUTF8Data(try? dataForEntry(containerPath))
            let containerRootPath = containerXML.flatMap { rootScorePathFromContainer($0, includeMusicXML: true) }
                .flatMap { entries.contains($0) ? $0 : nil }
            scorePath = containerRootPath ?? rootScorePathFromEntries(entries, includeMusicXML: true)
        }
        guard let rootScorePath = scorePath else {
            throw bridgeError(.missingScoreFile, isMXL
                ? "The MXL package does not contain a root MusicXML score."
                : "The MSCZ package does not contain a root MSCX score.")
        }

        let scoreData = try dataForEntry(rootScorePath)
        guard let scoreXML = stringFromUTF8Data(scoreData) else {
            throw bridgeError(.invalidScoreEncoding, "The root score file in this package could not be decoded as text.")
        }
        if isMXL && !isMusicXMLDocument(scoreXML) {
            throw bridgeError(.unsupportedFormat,
                              "The root file in this MXL package is not a score-partwise or score-timewise MusicXML document.")
        }

        let previewAssets = previewPathsFromEntries(entries).compactMap { path in
            (try? dataForEntry(path)).map { MSRPreviewAsset(path: path, imageData: $0) }
        }
        return MSRDocumentPayload(format: isMXL ? .MXL : .MSCZ, rootFilePath: rootScorePath, scoreXML: scoreXML,
                                  packageEntries: entries, previewAssets: previewAssets,
                                  thumbnailData: thumbnailData(from: previewAssets))
    }
}

