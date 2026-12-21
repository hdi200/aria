//
//  OpenSourceLegalView.swift
//  MuseReaderiOS
//
//

import SwiftUI

/// A license or notice file bundled in Resources/Legal or Resources/Fonts.
struct LegalDocument {
    let title: String
    let file: String
    var ext = "txt"

    static let gpl = LegalDocument(title: "GNU General Public License v3", file: "GPL-3.0")
    static let notices = LegalDocument(title: "Third-Party Notices", file: "THIRD_PARTY_NOTICES", ext: "md")
    static let fluidSynth = LegalDocument(title: "FluidSynth", file: "FluidSynth-LGPL-2.1")
    static let freeType = LegalDocument(title: "FreeType", file: "FreeType-LICENSE")
    static let engineLibraries = LegalDocument(title: "Engine Libraries", file: "EngineLibraries-Licenses")
    static let soundFont = LegalDocument(title: "MuseScore General", file: "MuseScore_General-License", ext: "md")
    static let qt = LegalDocument(title: "Qt", file: "Qt-NOTICE")
    static let qtThirdParty = LegalDocument(title: "Code Inside Qt", file: "Qt-ThirdParty-Licenses")
    static let engineFonts = LegalDocument(title: "Other Engine Fonts", file: "EngineFonts-Licenses")
    static let scanner = LegalDocument(title: "ScoreScanner", file: "ScoreScanner-NOTICE")
    static let copisteria = LegalDocument(title: "copisteria", file: "copisteria-NOTICE")
    static let apache = LegalDocument(title: "Apache License 2.0", file: "copisteria-Apache-2.0")
    static let paddleOCR = LegalDocument(title: "PaddleOCR", file: "PaddleOCR-NOTICE")
    static let onnxRuntime = LegalDocument(title: "ONNX Runtime", file: "ONNXRuntime-MIT")
    static let skip = LegalDocument(title: "Mozilla Public License 2.0", file: "Skip-MPL-2.0")
    static let android = LegalDocument(title: "Android Libraries", file: "Android-Licenses")

    static let fonts = [
        LegalDocument(title: "Leland", file: "Leland-OFL-LICENSE"),
        LegalDocument(title: "Bravura", file: "Bravura-OFL-1.1-LICENSE"),
        LegalDocument(title: "Petaluma", file: "Petaluma-OFL-LICENSE"),
        LegalDocument(title: "MuseJazz", file: "MuseJazz-OFL-LICENSE"),
        LegalDocument(title: "Finale Maestro", file: "FinaleMaestro-OFL-LICENSE"),
        LegalDocument(title: "Finale Broadway", file: "FinaleBroadway-OFL-LICENSE"),
        LegalDocument(title: "Edwin", file: "Edwin-OFL-LICENSE"),
        LegalDocument(title: "Liberation", file: "Liberation-OFL-1.1"),
        LegalDocument(title: "Carlito", file: "Carlito-OFL-1.1"),
        LegalDocument(title: "Caladea", file: "Caladea-OFL-1.1"),
        LegalDocument(title: "Archivo Black", file: "ArchivoBlack-OFL-1.1")
    ]

    /// The text as paragraphs. The files are wrapped for a wide screen, so a paragraph's
    /// lines are joined again unless a short line looks like a deliberate break.
    nonisolated static func paragraphs(file: String, ext: String) -> [String] {
        // Xcode flattens the resource folders, so look by name alone.
        guard let url = AppResources.url(forResource: file, withExtension: ext),
              let text = try? String(contentsOf: url, encoding: .utf8) else {
            return []
        }
        var paragraphs: [String] = []
        var current = ""
        var lastLineLength = 0
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            let isRule = trimmed.count > 5 && trimmed.allSatisfy { "=-*".contains($0) }
            if trimmed.isEmpty || isRule {
                if !current.isEmpty {
                    paragraphs.append(current)
                    current = ""
                }
            } else if current.isEmpty {
                current = trimmed
            } else {
                let startsItem = trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") || trimmed.hasPrefix("Copyright")
                current += (lastLineLength < 50 || startsItem ? "\n" : " ") + trimmed
            }
            lastLineLength = trimmed.count
        }
        if !current.isEmpty {
            paragraphs.append(current)
        }
        return paragraphs
    }
}

struct OpenSourceLegalView: View {
    @Environment(\.dismiss) var dismiss

    #if os(Android)
    private let qtVersion = "6.11.1"
    #else
    private let qtVersion = "6.11.0"
    #endif

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    LegalSection(title: "Aria") {
                        Text("Aria is free software, licensed under the GNU General Public License version 3. It is a modified version of MuseScore Studio 4.7.8, changed in 2026 to run on phones and tablets.")
                        Text("Copyright © 1999–2026 MuseScore Limited and others")
                        Text("Copyright © 2026 Jack Gruber")
                        Text("You may copy, share and change Aria under the terms of that license. Aria comes with no warranty, to the extent permitted by law.")
                        LegalNoticeRow(name: "GNU General Public License v3", detail: "Read the full license", document: .gpl)
                        LegalNoticeRow(name: "Third-party notices", detail: "Everything Aria includes, in one list", document: .notices)
                    }

                    LegalSection(title: "Source Code") {
                        Text("The full source code for this version and earlier ones, including Aria’s changes to MuseScore Studio, is free to download.")
                        LegalLink(title: "github.com/hdi200/aria", address: "https://github.com/hdi200/aria")
                        LegalLink(title: "Source for each release", address: "https://github.com/hdi200/aria/tags")
                    }

                    LegalSection(title: "Engine and Sound") {
                        LegalNoticeRow(name: "MuseScore Studio", detail: "GPLv3, copyright MuseScore Limited and others", document: .gpl)
                        LegalNoticeRow(name: "FluidSynth", detail: "LGPL 2.1, copyright Peter Hanappe and others", document: .fluidSynth)
                        LegalNoticeRow(name: "FreeType", detail: "Portions of this software are copyright © The FreeType Project (freetype.org). All rights reserved.", document: .freeType)
                        LegalNoticeRow(name: "pugixml, picojson, dtl, IntervalTree, UTF8-CPP and kors libraries", detail: "MIT, BSD and Boost licenses", document: .engineLibraries)
                        LegalNoticeRow(name: "MuseScore General sounds", detail: "MIT License, copyright Frank Wen, Michael Cowgill and S. Christian Collins", document: .soundFont)
                    }

                    LegalSection(title: "Qt") {
                        LegalNoticeRow(name: "Qt \(qtVersion)", detail: "Used under the GNU General Public License version 3. Copyright The Qt Company Ltd. and other contributors.", document: .qt)
                        LegalNoticeRow(name: "Code inside Qt", detail: "HarfBuzz, PCRE2, libpng, libjpeg-turbo and others", document: .qtThirdParty)
                        LegalLink(title: "Qt \(qtVersion) source code", address: "https://download.qt.io/archive/qt/6.11/\(qtVersion)/single/")
                    }

                    LegalSection(title: "Fonts") {
                        Text("These fonts use the SIL Open Font License 1.1.")
                        ForEach(LegalDocument.fonts, id: \.file) { font in
                            LegalNoticeRow(name: font.title, document: font)
                        }
                        LegalNoticeRow(name: "Campania, Gootville, MScore, FreeSerif and FreeSans", detail: "SIL Open Font License 1.1; FreeSerif and FreeSans are GPLv3 with a font exception", document: .engineFonts)
                    }

                    LegalSection(title: "Score Scanning") {
                        LegalNoticeRow(name: "ScoreScanner / ScannerCore 0.1.32", detail: "GPLv3, copyright 2026 Jack Gruber", document: .scanner)
                        LegalLink(title: "Scanner source code", address: "https://github.com/hdi200/ScoreScanner/tree/0.1.32")
                        Text("Scan reads printed music with copisteria by KobiMusic, and chord names and page text with PaddleOCR PP-OCRv6 models (one fine-tuned on chord symbols), run with ONNX Runtime.")
                        LegalNoticeRow(name: "copisteria and copista-2m", detail: "Apache License 2.0, copyright 2026 KobiMusic", document: .copisteria)
                        LegalLink(title: "github.com/kobimusic/copisteria", address: "https://github.com/kobimusic/copisteria")
                        LegalNoticeRow(name: "PaddleOCR PP-OCRv6 (chord and text readers)", detail: "Apache License 2.0, copyright PaddlePaddle Authors; the chord reader modified (fine-tuned)", document: .paddleOCR)
                        LegalNoticeRow(name: "Apache License 2.0", detail: "Read the full license", document: .apache)
                        LegalNoticeRow(name: "ONNX Runtime", detail: "MIT License, copyright Microsoft Corporation", document: .onnxRuntime)
                    }

                    #if os(Android)
                    LegalSection(title: "Android") {
                        LegalNoticeRow(name: "Skip", detail: "Mozilla Public License 2.0, copyright 2026 Skip. Aria changes two of its packages.", document: .skip)
                        LegalLink(title: "Skip source code", address: "https://github.com/skiptools")
                        LegalLink(title: "Skip packages changed for Aria", address: "https://github.com/hdi200/aria/tree/main/MuseReaderAndroid/Aria/Vendor")
                        LegalNoticeRow(name: "AndroidX, Kotlin, Swift, OkHttp, Coil and others", detail: "Apache License 2.0, BSD and Unicode licenses", document: .android)
                    }
                    #endif
                }
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(.primary)
                .padding(.horizontal, 22)
                .padding(.vertical, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Open Source")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct LegalDocumentView: View {
    let document: LegalDocument
    @State var paragraphs: [String]?

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                if let paragraphs {
                    if paragraphs.isEmpty {
                        Text("This text couldn’t be opened. It is also in the source code at github.com/hdi200/aria.")
                    }
                    ForEach(Array(paragraphs.enumerated()), id: \.offset) { _, paragraph in
                        Text(verbatim: paragraph)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .font(.system(size: 15, weight: .regular))
            .foregroundStyle(.primary)
            .padding(.horizontal, 22)
            .padding(.vertical, 24)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(document.title)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            guard paragraphs == nil else {
                return
            }
            let file = document.file
            let ext = document.ext
            paragraphs = await Task.detached {
                LegalDocument.paragraphs(file: file, ext: ext)
            }.value
        }
    }
}

struct LegalSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 20, weight: .semibold))

            VStack(alignment: .leading, spacing: 10) {
                content
            }
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct LegalLink: View {
    let title: String
    let address: String

    var body: some View {
        Link(destination: URL(string: address)!) {
            Label(title, systemImage: "arrow.up.right.square")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.blue)
        }
    }
}

/// A component and its license. Tapping it opens the license text.
struct LegalNoticeRow: View {
    let name: String
    var detail: String = ""
    let document: LegalDocument

    var body: some View {
        NavigationLink {
            LegalDocumentView(document: document)
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(name)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.primary)
                    if !detail.isEmpty {
                        Text(detail)
                            .font(.system(size: 15, weight: .regular))
                            .foregroundStyle(.secondary)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
