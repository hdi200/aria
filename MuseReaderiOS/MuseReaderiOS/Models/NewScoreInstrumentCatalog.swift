//
//  NewScoreInstrumentCatalog.swift
//  MuseReaderiOS
//
//

import Foundation

enum NewScoreInstrumentCatalog {
    #if os(Android)
    // Made again on every read otherwise; kept until the language changes.
    private static var kept: (language: String, instruments: [NewScoreInstrument])?
    static var importantInstruments: [NewScoreInstrument] {
        let language = AriaStrings.resolvedLanguage
        if let kept, kept.language == language { return kept.instruments }
        let made = madeInstruments
        kept = (language, made)
        return made
    }
    #else
    static var importantInstruments: [NewScoreInstrument] { madeInstruments }
    #endif

    private static var madeInstruments: [NewScoreInstrument] { [
        instrument("flute", AriaStrings.text("Flute"), .woodwinds, .treble, genres: [.common, .popular, .jazz, .orchestra, .concertBand, .marchingBand]),
        instrument("piccolo", AriaStrings.text("Piccolo"), .woodwinds, .treble, transposition: AriaStrings.text("Octave transposition"), genres: [.common, .jazz, .orchestra, .concertBand, .marchingBand]),
        instrument("alto-flute", AriaStrings.text("Alto Flute"), .woodwinds, .treble, transposition: AriaStrings.text("G transposition"), genres: [.jazz, .orchestra, .concertBand]),
        instrument("oboe", AriaStrings.text("Oboe"), .woodwinds, .treble, genres: [.common, .orchestra, .concertBand]),
        instrument("english-horn", AriaStrings.text("English Horn"), .woodwinds, .treble, transposition: AriaStrings.text("F transposition"), genres: [.orchestra, .concertBand]),
        instrument("bassoon", AriaStrings.text("Bassoon"), .woodwinds, .bass, genres: [.common, .orchestra, .concertBand]),
        instrument("contrabassoon", AriaStrings.text("Contrabassoon"), .woodwinds, .bass, transposition: AriaStrings.text("Octave transposition"), genres: [.orchestra, .concertBand]),
        instrument("bb-clarinet", AriaStrings.text("Clarinet in Bb"), .woodwinds, .treble, transposition: AriaStrings.text("Bb transposition"), playbackName: AriaStrings.text("Clarinet"), genres: [.common, .jazz, .orchestra, .concertBand, .marchingBand]),
        instrument("a-clarinet", AriaStrings.text("Clarinet in A"), .woodwinds, .treble, transposition: AriaStrings.text("A transposition"), playbackName: AriaStrings.text("Clarinet"), genres: [.orchestra]),
        instrument("eb-clarinet", AriaStrings.text("Clarinet in Eb"), .woodwinds, .treble, transposition: AriaStrings.text("Eb transposition"), playbackName: AriaStrings.text("Clarinet"), genres: [.jazz, .orchestra, .concertBand]),
        instrument("bb-bass-clarinet", AriaStrings.text("Bass Clarinet in Bb"), .woodwinds, .treble, transposition: AriaStrings.text("Bb transposition"), playbackName: AriaStrings.text("Bass Clarinet"), genres: [.common, .jazz, .orchestra, .concertBand, .marchingBand]),
        instrument("alto-saxophone", AriaStrings.text("Alto Saxophone"), .woodwinds, .treble, transposition: AriaStrings.text("Eb transposition"), playbackName: AriaStrings.text("Saxophone"), genres: [.common, .popular, .jazz, .orchestra, .concertBand, .marchingBand]),
        instrument("tenor-saxophone", AriaStrings.text("Tenor Saxophone"), .woodwinds, .treble, transposition: AriaStrings.text("Bb transposition"), playbackName: AriaStrings.text("Saxophone"), genres: [.common, .popular, .jazz, .orchestra, .concertBand, .marchingBand]),
        instrument("baritone-saxophone", AriaStrings.text("Baritone Saxophone"), .woodwinds, .treble, transposition: AriaStrings.text("Eb transposition"), playbackName: AriaStrings.text("Saxophone"), genres: [.common, .jazz, .orchestra, .concertBand, .marchingBand]),
        instrument("soprano-saxophone", AriaStrings.text("Soprano Saxophone"), .woodwinds, .treble, transposition: AriaStrings.text("Bb transposition"), playbackName: AriaStrings.text("Saxophone"), genres: [.common, .jazz, .orchestra, .concertBand, .marchingBand]),

        instrument("accordion", AriaStrings.text("Accordion"), .freeReed, .treble, genres: [.common, .jazz]),
        instrument("bandoneon", AriaStrings.text("Bandoneon"), .freeReed, .treble, genres: [.world]),
        instrument("harmonica", AriaStrings.text("Harmonica"), .freeReed, .treble, genres: [.common, .popular, .jazz]),

        instrument("bb-trumpet", AriaStrings.text("Trumpet in Bb"), .brass, .treble, transposition: AriaStrings.text("Bb transposition"), playbackName: AriaStrings.text("Trumpet"), genres: [.common, .popular, .jazz, .orchestra, .concertBand, .marchingBand]),
        instrument("c-trumpet", AriaStrings.text("Trumpet in C"), .brass, .treble, playbackName: AriaStrings.text("Trumpet"), genres: [.orchestra]),
        instrument("horn", AriaStrings.text("Horn in F"), .brass, .treble, transposition: AriaStrings.text("F transposition"), playbackName: AriaStrings.text("Horn"), genres: [.common, .orchestra, .concertBand, .marchingBand]),
        instrument("eb-alto-horn", AriaStrings.text("Tenor Horn in Eb"), .brass, .treble, transposition: AriaStrings.text("Eb transposition"), playbackName: AriaStrings.text("Tenor Horn"), genres: [.concertBand, .marchingBand]),
        instrument("trombone", AriaStrings.text("Trombone"), .brass, .bass, genres: [.common, .popular, .jazz, .orchestra, .concertBand, .marchingBand]),
        instrument("tenor-trombone", AriaStrings.text("Tenor Trombone"), .brass, .bass, playbackName: AriaStrings.text("Trombone"), genres: [.orchestra, .concertBand, .marchingBand]),
        instrument("trombone-treble", AriaStrings.text("Tenor Trombone in Bb"), .brass, .treble, transposition: AriaStrings.text("Bb transposition"), playbackName: AriaStrings.text("Trombone"), genres: [.concertBand, .marchingBand]),
        instrument("bass-trombone", AriaStrings.text("Bass Trombone"), .brass, .bass, genres: [.jazz, .orchestra, .concertBand, .marchingBand]),
        instrument("baritone-horn", AriaStrings.text("Baritone Horn"), .brass, .bass, genres: [.concertBand, .marchingBand]),
        instrument("baritone-horn-treble", AriaStrings.text("Baritone Horn in Bb"), .brass, .treble, transposition: AriaStrings.text("Bb transposition"), playbackName: AriaStrings.text("Baritone Horn"), genres: [.concertBand, .marchingBand]),
        instrument("euphonium", AriaStrings.text("Euphonium"), .brass, .bass, genres: [.concertBand, .marchingBand]),
        instrument("euphonium-treble", AriaStrings.text("Euphonium in Bb"), .brass, .treble, transposition: AriaStrings.text("Bb transposition"), playbackName: AriaStrings.text("Euphonium"), genres: [.concertBand, .marchingBand]),
        instrument("tuba", AriaStrings.text("Tuba"), .brass, .bass, genres: [.common, .jazz, .orchestra, .concertBand, .marchingBand]),
        instrument("eb-tuba", AriaStrings.text("Tuba in Eb"), .brass, .bass, playbackName: AriaStrings.text("Tuba"), genres: [.orchestra, .concertBand, .marchingBand]),
        instrument("eb-tuba-treble", AriaStrings.text("Tuba in Eb (treble clef)"), .brass, .treble, transposition: AriaStrings.text("Eb transposition"), playbackName: AriaStrings.text("Tuba"), genres: [.concertBand, .marchingBand]),
        instrument("bb-tuba", AriaStrings.text("Tuba in Bb"), .brass, .bass, playbackName: AriaStrings.text("Tuba"), genres: [.orchestra, .concertBand, .marchingBand]),
        instrument("bb-tuba-treble", AriaStrings.text("Tuba in Bb (treble clef)"), .brass, .treble, transposition: AriaStrings.text("Bb transposition"), playbackName: AriaStrings.text("Tuba"), genres: [.concertBand, .marchingBand]),
        instrument("bb-cornet", AriaStrings.text("Cornet in Bb"), .brass, .treble, transposition: AriaStrings.text("Bb transposition"), playbackName: AriaStrings.text("Cornet"), genres: [.common, .jazz, .concertBand]),
        instrument("flugelhorn", AriaStrings.text("Flugelhorn"), .brass, .treble, transposition: AriaStrings.text("Bb transposition"), genres: [.jazz, .concertBand, .marchingBand]),

        instrument("timpani", AriaStrings.text("Timpani"), .pitchedPercussion, .bass, genres: [.common, .orchestra, .concertBand, .marchingBand]),
        instrument("glockenspiel", AriaStrings.text("Glockenspiel"), .pitchedPercussion, .treble, transposition: AriaStrings.text("Octave transposition"), genres: [.common, .jazz, .orchestra, .concertBand, .marchingBand, .classroom]),
        instrument("xylophone", AriaStrings.text("Xylophone"), .pitchedPercussion, .treble, transposition: AriaStrings.text("Octave transposition"), genres: [.common, .jazz, .orchestra, .concertBand, .marchingBand, .classroom]),
        instrument("vibraphone", AriaStrings.text("Vibraphone"), .pitchedPercussion, .treble, genres: [.common, .jazz, .orchestra, .concertBand, .marchingBand]),
        instrument("marimba", AriaStrings.text("Marimba"), .pitchedPercussion, .treble, genres: [.common, .jazz, .orchestra, .concertBand, .marchingBand]),
        instrument("tubular-bells", AriaStrings.text("Chimes"), .pitchedPercussion, .treble, genres: [.common, .orchestra, .concertBand]),
        instrument("crotales", AriaStrings.text("Crotales"), .pitchedPercussion, .treble, transposition: AriaStrings.text("Octave transposition"), genres: [.orchestra, .concertBand, .marchingBand]),

        instrument("drumset", AriaStrings.text("Drum Kit"), .unpitchedPercussion, .treble, playbackName: AriaStrings.text("Drum Kit"), genres: [.common, .popular, .orchestra, .concertBand, .marchingBand]),
        instrument("snare-drum", AriaStrings.text("Snare Drum"), .unpitchedPercussion, .treble, genres: [.common, .choral, .orchestra, .concertBand, .marchingBand]),
        instrument("bass-drum", AriaStrings.text("Bass Drum"), .unpitchedPercussion, .bass, genres: [.common, .orchestra, .concertBand, .marchingBand]),
        instrument("cymbal", AriaStrings.text("Cymbals"), .unpitchedPercussion, .treble, genres: [.common, .orchestra, .concertBand, .marchingBand, .classroom]),
        instrument("bongos", AriaStrings.text("Bongos"), .unpitchedPercussion, .treble, genres: [.popular, .jazz, .orchestra, .concertBand, .marchingBand, .classroom]),
        instrument("congas", AriaStrings.text("Congas"), .unpitchedPercussion, .treble, genres: [.popular, .jazz, .orchestra, .concertBand, .marchingBand]),

        instrument("snare-drum", AriaStrings.text("Marching Snare Drum"), .marchingPercussion, .treble, playbackName: AriaStrings.text("Snare Drum"), genres: [.common, .choral, .orchestra, .concertBand, .marchingBand]),
        instrument("bass-drum", AriaStrings.text("Marching Bass Drum"), .marchingPercussion, .bass, playbackName: AriaStrings.text("Bass Drum"), genres: [.common, .orchestra, .concertBand, .marchingBand]),
        instrument("tom-toms", AriaStrings.text("Tenor Drums"), .marchingPercussion, .treble, playbackName: AriaStrings.text("Toms"), genres: [.orchestra, .concertBand, .marchingBand]),

        instrument("hand-clap", AriaStrings.text("Hand Clap"), .bodyPercussion, .treble, genres: [.common, .popular, .choral, .classroom]),
        instrument("finger-snap", AriaStrings.text("Finger Snap"), .bodyPercussion, .treble, genres: [.common, .popular, .choral, .classroom]),
        instrument("stamp", AriaStrings.text("Stamp"), .bodyPercussion, .bass, genres: [.common, .popular, .choral, .classroom]),

        instrument("voice", AriaStrings.text("Voice"), .vocals, .treble, genres: [.common, .jazz, .choral]),
        instrument("soprano", AriaStrings.text("Soprano"), .vocals, .treble, genres: [.common, .jazz, .choral, .orchestra]),
        instrument("mezzo-soprano", AriaStrings.text("Mezzo-soprano"), .vocals, .treble, genres: [.common, .choral, .orchestra]),
        instrument("alto", AriaStrings.text("Alto"), .vocals, .treble, genres: [.common, .jazz, .choral, .orchestra]),
        instrument("tenor", AriaStrings.text("Tenor"), .vocals, .treble, genres: [.common, .jazz, .choral, .orchestra]),
        instrument("baritone", AriaStrings.text("Baritone"), .vocals, .bass, genres: [.common, .jazz, .choral, .orchestra]),
        instrument("bass", AriaStrings.text("Bass"), .vocals, .bass, genres: [.common, .jazz, .choral, .orchestra]),

        instrument("piano", AriaStrings.text("instrument.piano"), .keyboards, .treble, genres: [.common, .popular, .jazz, .choral, .orchestra, .classroom]),
        instrument("grand-piano", AriaStrings.text("Grand Piano"), .keyboards, .treble, genres: [.orchestra, .concertBand]),
        instrument("electric-piano", AriaStrings.text("Electric Piano"), .keyboards, .treble, genres: [.popular, .jazz]),
        instrument("harpsichord", AriaStrings.text("Harpsichord"), .keyboards, .treble, genres: [.common, .orchestra, .earlyMusic]),
        instrument("celesta", AriaStrings.text("Celesta"), .keyboards, .treble, transposition: AriaStrings.text("Octave transposition"), genres: [.orchestra]),
        instrument("organ", AriaStrings.text("Organ"), .keyboards, .treble, genres: [.common, .popular, .jazz, .orchestra]),

        instrument("poly-synth", AriaStrings.text("Synthesizer"), .electronic, .treble, genres: [.popular, .marchingBand, .electronic]),
        instrument("bass-synthesizer", AriaStrings.text("Bass Synthesizer"), .electronic, .bass, genres: [.popular, .marchingBand, .electronic]),

        instrument("guitar-nylon", AriaStrings.text("Classical Guitar"), .pluckedStrings, .treble, transposition: AriaStrings.text("Octave transposition"), playbackName: AriaStrings.text("Guitar"), genres: [.common, .popular]),
        instrument("guitar-steel", AriaStrings.text("Acoustic Guitar"), .pluckedStrings, .treble, transposition: AriaStrings.text("Octave transposition"), playbackName: AriaStrings.text("Guitar"), genres: [.common, .popular, .jazz, .classroom]),
        instrument("electric-guitar", AriaStrings.text("Electric Guitar"), .pluckedStrings, .treble, transposition: AriaStrings.text("Octave transposition"), genres: [.common, .popular, .jazz, .marchingBand]),
        instrument("bass-guitar", AriaStrings.text("Bass Guitar"), .pluckedStrings, .bass, transposition: AriaStrings.text("Octave transposition"), genres: [.common, .popular, .jazz, .marchingBand]),
        instrument("acoustic-bass", AriaStrings.text("Acoustic Bass"), .pluckedStrings, .bass, transposition: AriaStrings.text("Octave transposition"), genres: [.common, .jazz]),
        instrument("electric-bass", AriaStrings.text("Electric Bass"), .pluckedStrings, .bass, transposition: AriaStrings.text("Octave transposition"), genres: [.common, .popular, .jazz]),
        instrument("mandolin", AriaStrings.text("Mandolin"), .pluckedStrings, .treble, genres: [.popular]),
        instrument("banjo", AriaStrings.text("Banjo"), .pluckedStrings, .treble, genres: [.common, .popular, .jazz]),
        instrument("ukulele", AriaStrings.text("Ukulele"), .pluckedStrings, .treble, transposition: AriaStrings.text("Octave transposition"), genres: [.common, .popular, .classroom]),
        instrument("harp", AriaStrings.text("Harp"), .pluckedStrings, .treble, genres: [.common, .orchestra]),

        instrument("violin", AriaStrings.text("Violin"), .bowedStrings, .treble, genres: [.common, .popular, .jazz, .orchestra]),
        instrument("viola", AriaStrings.text("Viola"), .bowedStrings, .alto, genres: [.common, .jazz, .orchestra]),
        instrument("violoncello", AriaStrings.text("Cello"), .bowedStrings, .bass, playbackName: AriaStrings.text("Violoncello"), genres: [.common, .popular, .jazz, .orchestra]),
        instrument("contrabass", AriaStrings.text("Contrabass"), .bowedStrings, .bass, transposition: AriaStrings.text("Octave transposition"), genres: [.common, .jazz, .orchestra, .concertBand]),
    ] }

    static func instruments(for genre: NewScoreInstrumentGenre,
                            category: NewScoreInstrumentCategory,
                            matching query: String) -> [NewScoreInstrument]
    {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return importantInstruments.filter { instrument in
            let matchesGenre = genre == .all || instrument.genres.contains(genre)
            let matchesCategory = category == .all || instrument.category == category
            let matchesQuery = trimmedQuery.isEmpty
                || instrument.name.lowercased().contains(trimmedQuery)
                || instrument.instrumentID.lowercased().contains(trimmedQuery)
                || instrument.category.rawValue.lowercased().contains(trimmedQuery)
                || instrument.genres.contains { $0.rawValue.lowercased().contains(trimmedQuery) }
            return matchesGenre && matchesCategory && matchesQuery
        }
    }

    static func instrument(fromTemplateID instrumentID: String,
                           name: String,
                           instanceID: String? = nil) -> NewScoreInstrument
    {
        let catalogID = canonicalInstrumentID(for: instrumentID)
        if let catalogInstrument = importantInstruments.first(where: { $0.instrumentID == catalogID }) {
            return NewScoreInstrument(
                instanceID: instanceID ?? "\(instrumentID)-\(name)",
                instrumentID: catalogID,
                name: name,
                category: catalogInstrument.category,
                clef: catalogInstrument.clef,
                transposition: catalogInstrument.transposition,
                playbackName: catalogInstrument.playbackName,
                genres: catalogInstrument.genres
            )
        }

        return NewScoreInstrument(
            instanceID: instanceID ?? "\(instrumentID)-\(name)",
            instrumentID: catalogID,
            name: name,
            category: fallbackCategory(for: catalogID, name: name),
            clef: fallbackClef(for: catalogID, name: name)
        )
    }

    static func instrument(from part: ScorePart) -> NewScoreInstrument {
        instrument(
            fromTemplateID: part.name.lowercased().replacingOccurrences(of: " ", with: "-"),
            name: part.name,
            instanceID: part.id
        )
    }

    private static func canonicalInstrumentID(for instrumentID: String) -> String {
        switch instrumentID {
        case "double-bass":
            return "contrabass"
        case "bass-clarinet":
            return "bb-bass-clarinet"
        case "drum-kit", "drum-kit-4", "drum-kit-5", "percussion":
            return "drumset"
        default:
            return instrumentID
        }
    }

    private static func fallbackCategory(for instrumentID: String, name: String) -> NewScoreInstrumentCategory {
        let lowerName = name.lowercased()
        if instrumentID.contains("drum") || instrumentID.contains("percussion") || lowerName.contains("percussion") {
            return .unpitchedPercussion
        }
        if lowerName.contains("voice") || lowerName.contains("soprano") || lowerName.contains("alto") || lowerName.contains("tenor") || lowerName.contains("bass") {
            return .vocals
        }
        if lowerName.contains("guitar") || lowerName.contains("bass") {
            return .pluckedStrings
        }
        return .keyboards
    }

    private static func fallbackClef(for instrumentID: String, name: String) -> ScorePartClef {
        let lowerName = name.lowercased()
        if lowerName.contains("bass") || lowerName.contains("tuba") || lowerName.contains("trombone") || lowerName.contains("cello") {
            return .bass
        }
        if lowerName.contains("viola") {
            return .alto
        }
        return .treble
    }

    private static func instrument(_ instrumentID: String,
                                   _ name: String,
                                   _ category: NewScoreInstrumentCategory,
                                   _ clef: ScorePartClef,
                                   transposition: String = AriaStrings.text("Concert pitch"),
                                   playbackName: String? = nil,
                                   genres: Set<NewScoreInstrumentGenre>) -> NewScoreInstrument
    {
        NewScoreInstrument(
            // Catalog aliases can share an engine ID (e.g. concert/marching drums).
            // List identity must distinguish those rows, just as score instances do.
            instanceID: "\(category.rawValue):\(instrumentID)",
            instrumentID: instrumentID,
            name: name,
            category: category,
            clef: clef,
            transposition: transposition,
            playbackName: playbackName,
            genres: genres
        )
    }
}
