//
//  NativeNotePreviewController.swift
//  MuseReaderiOS
//
//

import AVFoundation
import AudioToolbox
import Foundation

@MainActor
final class NativeNotePreviewController {
    #if os(Android)
    private let worker = AndroidNotePreviewWorker()
    private var tail: Task<Void, Never>?
    private var requestedProgram: Int?

    func prewarm(playbackProgram: Int) {
        guard requestedProgram != playbackProgram else { return }
        requestedProgram = playbackProgram
        let previous = tail
        tail = Task { [worker] in
            await previous?.value
            await worker.prewarm(program: playbackProgram)
        }
    }

    func play(midiPitches: [Int]?, fallbackMIDIPitch: Int?, playbackBank: Int?, playbackProgram: Int?, playbackSetupData: String?) {
        let pitches = midiPitches?.isEmpty == false ? midiPitches ?? [] : fallbackMIDIPitch.map { [$0] } ?? []
        let previous = tail
        tail = Task { [worker] in
            await previous?.value
            await worker.play(pitches: pitches, bank: playbackBank, program: playbackProgram, setup: playbackSetupData)
        }
    }

    func stopAll() {
        requestedProgram = nil
        let previous = tail
        tail = Task { [worker] in
            await previous?.value
            await worker.stopAll()
        }
    }
    #else
    /// One sampler per instrument sound, so moving between parts doesn't reload a sound.
    private struct PreviewInstrument: Hashable {
        let program: UInt8
        let bankMSB: UInt8
    }

    private let noteDurationSeconds: TimeInterval = 0.55
    private let velocity: UInt8 = 96
    /// Sounds kept loaded at once; the least recently played is let go past this.
    private let maxLoadedInstruments = 8
    /// A sound loaded into the running engine drops the notes sent right after it (the first tap
    /// on another part was silent), so a freshly loaded sound waits this long before playing.
    private let freshInstrumentSettleMilliseconds = 100
    private var engine: AVAudioEngine?
    private var samplers: [PreviewInstrument: AVAudioUnitSampler] = [:]
    /// Least recently played first.
    private var instrumentUseOrder: [PreviewInstrument] = []
    private var soundingNotes: [(sampler: AVAudioUnitSampler, note: UInt8)] = []
    /// The delayed start and the stop of the latest preview; a new preview cancels it.
    private var previewTask: Task<Void, Never>?

    func play(midiPitches: [Int]?, fallbackMIDIPitch: Int?, playbackBank: Int?, playbackProgram: Int?, playbackSetupData: String?) {
        stopActiveNotes()
        let requestedPitches = midiPitches?.isEmpty == false ? midiPitches ?? [] : fallbackMIDIPitch.map { [$0] } ?? []
        let validPitches = requestedPitches.filter { (0...127).contains($0) }.map { UInt8($0) }
        guard !validPitches.isEmpty else {
            return
        }

        do {
            let program = UInt8(clamping: playbackProgram ?? 0)
            // MuseScore puts drum kits in bank 128: the SoundFont's percussion bank, where each
            // pitch is a different drum. Without it a drum staff previewed as a piano.
            let bankMSB = (playbackBank ?? 0) >= 128
                ? UInt8(kAUSampler_DefaultPercussionBankMSB)
                : UInt8(kAUSampler_DefaultMelodicBankMSB)
            let (sampler, needsToSettle) = try prepareSampler(for: PreviewInstrument(program: program, bankMSB: bankMSB))

            if needsToSettle {
                let settleMilliseconds = freshInstrumentSettleMilliseconds
                previewTask = Task { @MainActor [weak self] in
                    try? await Task.sleep(for: .milliseconds(settleMilliseconds))
                    guard !Task.isCancelled else { return }
                    self?.sound(validPitches, on: sampler)
                }
            } else {
                sound(validPitches, on: sampler)
            }

            print("MuseReader note preview: notes=\(validPitches) bank=\(playbackBank ?? 0) program=\(program) setup=\(playbackSetupData ?? "") settle=\(needsToSettle)")
        } catch {
            print("MuseReader note preview failed: \(error.localizedDescription)")
        }
    }

    func stopAll() {
        stopActiveNotes()
        engine?.stop()
        engine = nil
        samplers.removeAll()
        instrumentUseOrder.removeAll()
    }

    private func sound(_ notes: [UInt8], on sampler: AVAudioUnitSampler) {
        for note in notes {
            sampler.startNote(note, withVelocity: velocity, onChannel: 0)
            soundingNotes.append((sampler, note))
        }
        let durationMilliseconds = Int(noteDurationSeconds * 1000)
        previewTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(durationMilliseconds))
            guard !Task.isCancelled else { return }
            self?.stopActiveNotes()
        }
    }

    private func stopActiveNotes() {
        previewTask?.cancel()
        previewTask = nil
        for (sampler, note) in soundingNotes {
            sampler.stopNote(note, onChannel: 0)
        }
        soundingNotes.removeAll()
    }

    /// The sampler holding this sound, loading it if needed. `needsToSettle` is true when the
    /// sound was just loaded into an engine that was already running.
    private func prepareSampler(for instrument: PreviewInstrument) throws -> (sampler: AVAudioUnitSampler, needsToSettle: Bool) {
        if let engine, engine.isRunning, let sampler = samplers[instrument] {
            markUsed(instrument)
            return (sampler, false)
        }

        guard let soundBankURL = AppResources.url(forResource: "MuseScore_General", withExtension: "sf2")
        else {
            throw NativePlaybackController.PlaybackError.soundBankUnavailable(
                "Add `MuseScore_General.sf2` to the app bundle resources."
            )
        }

        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try audioSession.setActive(true)

        let engine = self.engine ?? AVAudioEngine()
        self.engine = engine
        let wasRunning = engine.isRunning

        let sampler: AVAudioUnitSampler
        var loadedNow = false
        if let existing = samplers[instrument] {
            sampler = existing
        } else {
            sampler = AVAudioUnitSampler()
            engine.attach(sampler)
            engine.connect(sampler, to: engine.mainMixerNode, format: nil)
            do {
                try sampler.loadSoundBankInstrument(
                    at: soundBankURL,
                    program: instrument.program,
                    bankMSB: instrument.bankMSB,
                    bankLSB: UInt8(kAUSampler_DefaultBankLSB)
                )
            } catch {
                engine.detach(sampler)
                throw error
            }
            samplers[instrument] = sampler
            loadedNow = true
            print("MuseReader note preview ready: soundbank=\(soundBankURL.lastPathComponent) program=\(instrument.program) bank=\(instrument.bankMSB)")
        }
        markUsed(instrument)
        evictUnusedInstruments(in: engine)

        if !engine.isRunning {
            engine.prepare()
            try engine.start()
        }
        return (sampler, loadedNow && wasRunning)
    }

    private func markUsed(_ instrument: PreviewInstrument) {
        instrumentUseOrder.removeAll { $0 == instrument }
        instrumentUseOrder.append(instrument)
    }

    private func evictUnusedInstruments(in engine: AVAudioEngine) {
        while instrumentUseOrder.count > maxLoadedInstruments {
            let oldest = instrumentUseOrder.removeFirst()
            if let sampler = samplers.removeValue(forKey: oldest) {
                engine.detach(sampler)
            }
        }
    }
    #endif
}
