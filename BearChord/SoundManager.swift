//
//  SoundManager.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/26/25.
//

import Foundation
import AVFoundation
import Combine

class SoundManager: ObservableObject {
    static let shared = SoundManager()
    
    @Published var isEngineRunning = false
    @Published var isLoading = true
    
    private var engine: AVAudioEngine
    private var mainMixer: AVAudioMixerNode
    private var subMixer: AVAudioMixerNode // Mixes all voices before filter
    private var lowPassFilter: AVAudioUnitEQ
    private var pitchEffect: AVAudioUnitTimePitch // For Wobble Effect
    
    // Pool of players for polyphony
    private var playerNodes: [AVAudioPlayerNode] = []
    private let maxPolyphony = 16
    
    // Drone Players (for holding chords)
    private var dronePlayerNodes: [AVAudioPlayerNode] = []
    private let dronePolyphony = 16 // Increased for multi-chord support
    
    // Track active drone notes to manage players
    private var activeDroneNotes: Set<Int> = []
    private var noteToPlayerMap: [Int: AVAudioPlayerNode] = [:]
    
    // Pre-generated buffers
    private var pluckBuffers: [Int: AVAudioPCMBuffer] = [:] // For Strumming (Decay)
    private var droneBuffers: [Int: AVAudioPCMBuffer] = [:] // For Drone (Sustained)
    private var chipStrumBuffers: [Int: AVAudioPCMBuffer] = [:] // For Chip Strum (Square Wave)
    
    private init() {
        engine = AVAudioEngine()
        mainMixer = engine.mainMixerNode
        subMixer = AVAudioMixerNode()
        drumMixer = AVAudioMixerNode()
        chiptuneMixer = AVAudioMixerNode() // Initialize here
        
        // Setup Low Pass Filter for a warmer sound
        lowPassFilter = AVAudioUnitEQ(numberOfBands: 1)
        let filterParams = lowPassFilter.bands[0]
        filterParams.filterType = .lowPass
        filterParams.frequency = 1500.0 // Cutoff frequency
        filterParams.bypass = false
        
        // Setup Pitch Effect
        pitchEffect = AVAudioUnitTimePitch()
        pitchEffect.pitch = 0
        
        setupEngine()
    }
    
    private func setupEngine() {
        // Define the format we are using (Stereo, 44.1kHz)
        let format = AVAudioFormat(standardFormatWithSampleRate: 44100.0, channels: 2)!
        
        // Attach Nodes
        engine.attach(subMixer)
        engine.attach(lowPassFilter)
        engine.attach(pitchEffect)
        
        // Connect Graph: subMixer -> Pitch -> Filter -> MainMixer
        engine.connect(subMixer, to: pitchEffect, format: format)
        engine.connect(pitchEffect, to: lowPassFilter, format: format)
        engine.connect(lowPassFilter, to: mainMixer, format: format)
        
        // Create Player Pool and connect to SubMixer
        for _ in 0..<maxPolyphony {
            let player = AVAudioPlayerNode()
            engine.attach(player)
            // Connect player to SubMixer (Mixer handles multiple inputs)
            engine.connect(player, to: subMixer, format: format)
            playerNodes.append(player)
        }
        
        // Create Drone Pool
        for _ in 0..<dronePolyphony {
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: subMixer, format: format)
            dronePlayerNodes.append(player)
        }
        
        // Setup Metronome Player
        let metroPlayer = AVAudioPlayerNode()
        engine.attach(metroPlayer)
        engine.connect(metroPlayer, to: mainMixer, format: format) // Direct to main, bypass filter
        metronomePlayer = metroPlayer
        
        // Generate Click Buffer
        metronomeBuffer = generateClickBuffer(format: format)
        
        // Generate Sounds in background to prevent freeze
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            self.generateBuffers()
            self.generateDrumBuffers(format: format)
            self.generateChiptuneBuffers(format: format)
            self.generatePitchedSFXBuffers(format: format)
            
            DispatchQueue.main.async {
                self.isLoading = false
            }
        }
    }
    
    func updateDrone(activeNotes: Set<Int>) {
        // 1. Stop notes that are no longer active
        for note in activeDroneNotes {
            if !activeNotes.contains(note) {
                if let player = noteToPlayerMap[note] {
                    fadeOutAndStop(player: player)
                    noteToPlayerMap.removeValue(forKey: note)
                }
            }
        }
        
        // 2. Start notes that are new
        for note in activeNotes {
            if !activeDroneNotes.contains(note) {
                playDroneNote(note)
            }
        }
        
        activeDroneNotes = activeNotes
    }
    
    func playDroneNote(_ note: Int) {
        // Safety Check
        if !engine.isRunning {
             print("Debug: Engine not running in playDroneNote. Attempting restart...")
             try? engine.start()
             isEngineRunning = true
        }
        if !engine.isRunning { return }

        // Find a free player
        // We need a player that is NOT currently in the map AND not playing (to avoid stealing fading players)
        guard let player = dronePlayerNodes.first(where: { !noteToPlayerMap.values.contains($0) && !$0.isPlaying }) else {
            print("Debug: No free drone players")
            return
        }
        
        if let buffer = droneBuffers[note] {
            print("Debug: Starting Drone for note \(note)")
            player.scheduleBuffer(buffer, at: nil, options: .loops, completionHandler: nil)
            player.volume = 0.6 // Increased from 0.3
            player.play()
            noteToPlayerMap[note] = player
        } else {
            print("Debug: No drone buffer for note \(note)")
        }
    }
    
    func stopDroneNote(_ note: Int) {
        if let player = noteToPlayerMap[note] {
            fadeOutAndStop(player: player)
            noteToPlayerMap.removeValue(forKey: note)
        }
    }
    
    func fadeOutAndStop(player: AVAudioPlayerNode) {
        // Linear fade out over 200ms
        let fadeDuration = 0.2
        let steps = 10
        let stepTime = fadeDuration / Double(steps)
        let startVol = player.volume
        let dec = startVol / Float(steps)
        
        for i in 0..<steps {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * stepTime) {
                if player.isPlaying {
                    player.volume = max(0, player.volume - dec)
                }
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + fadeDuration) {
            player.stop()
            player.volume = 0.3 // Reset for safety
        }
    }
    
    func stopAllDrones() {
        for player in dronePlayerNodes {
            if player.isPlaying {
                fadeOutAndStop(player: player)
            }
        }
        activeDroneNotes.removeAll()
        noteToPlayerMap.removeAll()
    }
    
    // Deprecated single-chord method
    func playDrone(chord: Chord) {
        let notes = Set(chord.notes.map { $0.midiNote })
        updateDrone(activeNotes: notes)
    }
    
    func stopDrone() {
        stopAllDrones()
    }
    
    func setPitchBend(_ amount: Float) {
        // amount is -1.0 to 1.0
        // Pitch shift in cents. Let's say max range is +/- 2 semitones (200 cents)
        let maxBend: Float = 200.0
        pitchEffect.pitch = amount * maxBend
    }
    
    func start() {
        if isEngineRunning { return }
        
        do {
            try engine.start()
            isEngineRunning = true
            print("Audio Engine Started")
        } catch {
            print("Error starting engine: \(error)")
        }
    }
    
    func pauseEngine() {
        if isEngineRunning {
            engine.pause()
            isEngineRunning = false
            print("Audio Engine Paused")
        }
    }
    
    func resumeEngine() {
        if !isEngineRunning {
            do {
                try engine.start()
                isEngineRunning = true
                print("Audio Engine Resumed")
            } catch {
                print("Error resuming engine: \(error)")
            }
        }
    }
    
    private func generateBuffers() {
        // Use the mixer's format to ensure compatibility, or standard stereo
        let sampleRate: Double = 44100.0
        // Force Stereo (2 channels) to match most system outputs and avoid the crash
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2) else { return }
        
        for noteNumber in 36...96 {
            let frequency = frequency(for: noteNumber)
            
            // --- Generate Pluck Buffer (Decay) ---
            let pluckDuration = 2.0
            let pluckLength = UInt32(sampleRate * pluckDuration)
            if let pluckBuffer = createBuffer(format: format, length: pluckLength, frequency: frequency, isDrone: false, isChip: false) {
                pluckBuffers[noteNumber] = pluckBuffer
            }
            
            // --- Generate Chip Strum Buffer (Square Wave) ---
            if let chipBuffer = createBuffer(format: format, length: pluckLength, frequency: frequency, isDrone: false, isChip: true) {
                chipStrumBuffers[noteNumber] = chipBuffer
            }
            
            // --- Generate Drone Buffer (Sustained Loop) ---
            // To loop seamlessly, length must be exact multiple of wavelength (sampleRate / frequency)
            // Wavelength = 44100 / freq.
            // Let's aim for ~1 second buffer.
            let wavelength = sampleRate / frequency
            let cycles = round(1.0 * frequency) // Approx 1 second worth of cycles
            let exactLength = UInt32(cycles * wavelength)
            
            if let droneBuffer = createBuffer(format: format, length: exactLength, frequency: frequency, isDrone: true, isChip: false) {
                droneBuffers[noteNumber] = droneBuffer
            }
        }
    }
    
    private func createBuffer(format: AVAudioFormat, length: UInt32, frequency: Double, isDrone: Bool, isChip: Bool) -> AVAudioPCMBuffer? {
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length) else { return nil }
        buffer.frameLength = length
        
        let channels = buffer.floatChannelData!
        let leftChannel = channels[0]
        let rightChannel = channels[1]
        let sampleRate = format.sampleRate
        
        for i in 0..<Int(length) {
            let t = Double(i) / sampleRate
            
            // Synthesis
            let rawSample: Float
            
            if isChip {
                // Pulse Wave (25% Duty Cycle) - "Twinkly" / "Nasal" 8-bit sound
                let period = 1.0 / frequency
                let phase = t.truncatingRemainder(dividingBy: period)
                let pulse = phase < (period * 0.25) ? 0.5 : -0.5
                rawSample = Float(pulse)
            } else {
                // Mix of Sawtooth and Sine for body
                let saw = 2.0 * (t * frequency - floor(t * frequency + 0.5))
                let sine = sin(2.0 * .pi * frequency * t)
                
                // Drone is softer, smoother (more sine). Pluck is brighter (more saw).
                if isDrone {
                    rawSample = Float(0.3 * saw + 0.7 * sine)
                } else {
                    rawSample = Float(0.6 * saw + 0.4 * sine)
                }
            }
            
            // Envelope
            let envelope: Double
            if isDrone {
                envelope = 1.0 // Constant sustain
            } else if isChip {
                // Sharper "Twinkle" Envelope for Chip Strum
                let attackTime = 0.005 // Very fast attack
                if t < attackTime {
                    envelope = t / attackTime
                } else {
                    envelope = exp(-8.0 * (t - attackTime)) // Faster decay for "ping" sound
                }
            } else {
                // Pluck shape
                let attackTime = 0.01
                if t < attackTime {
                    envelope = t / attackTime
                } else {
                    envelope = exp(-0.5 * (t - attackTime)) // Slower Decay for Sustain
                }
            }
            
            let sampleValue = rawSample * Float(envelope) * 0.5 // Master volume
            
            // Write to both channels
            leftChannel[i] = sampleValue
            rightChannel[i] = sampleValue
        }
        
        return buffer
    }
    
    private func frequency(for note: Int) -> Double {
        return 440.0 * pow(2.0, Double(note - 69) / 12.0)
    }
    
    func strum(chord: Chord) {
        let notes = chord.notes.map { $0.midiNote }
        // Strum effect: Play notes with 30ms delay between them
        for (index, note) in notes.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(index) * 0.04) {
                self.playNote(note)
            }
        }
    }
    
    // Track active note players for stopNote
    private var activeNotePlayers: [Int: AVAudioPlayerNode] = [:]
    
    func playNote(_ note: Int, volume: Float = 1.0) {
        guard let buffer = pluckBuffers[note] else {
            print("Debug: No pluck buffer found for note \(note)")
            return
        }
        
        // print("Debug: SoundManager playNote \(note)")
        playBuffer(buffer, note: note, volume: volume)
    }
    
    func playChipStrumNote(_ note: Int, volume: Float = 1.0) {
        guard let buffer = chipStrumBuffers[note] else {
            print("Debug: No chip strum buffer found for note \(note)")
            return
        }
        
        print("Debug: SoundManager playChipStrumNote \(note)")
        playBuffer(buffer, note: note, volume: volume)
    }
    
    private func playBuffer(_ buffer: AVAudioPCMBuffer, note: Int, volume: Float) {
        // Safety Check: Engine must be running
        if !engine.isRunning {
            print("Debug: Engine not running in playBuffer. Attempting restart...")
            try? engine.start()
            isEngineRunning = true
        }
        if !engine.isRunning {
            print("Debug: Engine failed to start. Skipping note.")
            return
        }

        // Stop existing player for this note if any
        if let existingPlayer = activeNotePlayers[note] {
            existingPlayer.stop()
        }
        
        // Find a free player or steal the oldest one (simplistic round-robin for now)
        // We'll just look for one not playing, or use random if all busy.
        let player = playerNodes.first(where: { !$0.isPlaying }) ?? playerNodes.randomElement()!
        
        // Stop if it was playing (stealing)
        if player.isPlaying {
            player.stop()
            // Remove from map if it was playing another note
            if let key = activeNotePlayers.first(where: { $0.value === player })?.key {
                activeNotePlayers.removeValue(forKey: key)
            }
        }
        
        // print("Debug: Playing note \(note) on player \(player)")
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        player.volume = volume // Set volume
        player.play()
        activeNotePlayers[note] = player
    }
    
    func stopNote(_ note: Int) {
        if let player = activeNotePlayers[note] {
            // print("Debug: SoundManager stopNote \(note)")
            fadeOutAndStop(player: player)
            activeNotePlayers.removeValue(forKey: note)
        }
    }
    
    // Metronome & Sequencers
    private var drumTimer: Timer?
    private var chiptuneTimer: Timer?
    
    private var metronomePlayer: AVAudioPlayerNode?
    private var metronomeBuffer: AVAudioPCMBuffer?
    
    // Callbacks
    var onDrumStep: ((Int) -> Void)?
    var onChiptuneStep: ((Int) -> Void)?
    
    private var currentDrumStep = 0
    private var currentChiptuneStep = 0
    
    private func generateClickBuffer(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let length = UInt32(format.sampleRate * 0.1) // 100ms buffer
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length) else { return nil }
        buffer.frameLength = length
        
        let channels = buffer.floatChannelData!
        for i in 0..<Int(length) {
            let t = Double(i) / format.sampleRate
            
            // Woodblock-ish sound:
            // High pitch sine (800Hz) + rapid decay
            // Add a bit of noise for "click" attack
            
            let frequency = 1200.0
            let envelope = exp(-40.0 * t) // Fast decay
            
            let sine = sin(2.0 * .pi * frequency * t)
            let noise = Float.random(in: -1...1) * 0.2 * Float(exp(-100.0 * t)) // Click attack
            
            let val = (Float(sine) * Float(envelope) + noise) * 0.5
            
            channels[0][i] = val
            channels[1][i] = val
        }
        return buffer
    }
    
    // --- Drum Sequencer ---
    
    func startDrumSequencer(bpm: Double) {
        stopDrumSequencer()
        guard bpm > 0 else { return }
        
        let interval = (60.0 / bpm) / 4.0
        currentDrumStep = 0
        
        DispatchQueue.main.async {
            self.drumTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
                guard let self = self else { return }
                
                // Play Click on Quarter Notes (Steps 0, 4, 8, 12)
                if self.currentDrumStep % 4 == 0 {
                    // self.playClick() // Optional
                }
                
                self.onDrumStep?(self.currentDrumStep)
                self.currentDrumStep = (self.currentDrumStep + 1) % 16
            }
        }
    }
    
    func stopDrumSequencer() {
        drumTimer?.invalidate()
        drumTimer = nil
        currentDrumStep = 0
    }
    
    // --- Chiptune Sequencer ---
    
    func startChiptuneSequencer(bpm: Double) {
        stopChiptuneSequencer()
        guard bpm > 0 else { return }
        
        let interval = (60.0 / bpm) / 4.0
        currentChiptuneStep = 0
        
        DispatchQueue.main.async {
            self.chiptuneTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
                guard let self = self else { return }
                
                self.onChiptuneStep?(self.currentChiptuneStep)
                self.currentChiptuneStep = (self.currentChiptuneStep + 1) % 16
            }
        }
    }
    
    func stopChiptuneSequencer() {
        chiptuneTimer?.invalidate()
        chiptuneTimer = nil
        currentChiptuneStep = 0
    }
    
    private func playClick() {
        guard let player = metronomePlayer, let buffer = metronomeBuffer else { return }
        if player.isPlaying { player.stop() }
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        player.play()
    }
    
    // Drum Machine
    enum DrumType: CaseIterable {
        case kick, snare, hat, clap, tom, shaker
    }
    
    private var drumBuffers: [DrumType: AVAudioPCMBuffer] = [:]
    private var drumPlayers: [AVAudioPlayerNode] = [] // Pool for drums
    private var drumMixer: AVAudioMixerNode // Sub-mixer for drums
    
    // Sequencer Callback
    // var onStep: ((Int) -> Void)? // Replaced by onDrumStep and onChiptuneStep
    // private var currentStep = 0 // Replaced by currentDrumStep and currentChiptuneStep
    
    private func generateDrumBuffers(format: AVAudioFormat) {
        // Generate simple synthesized drums
        drumBuffers[.kick] = generateKick(format: format)
        drumBuffers[.snare] = generateSnare(format: format)
        drumBuffers[.hat] = generateHat(format: format)
        drumBuffers[.clap] = generateClap(format: format)
        drumBuffers[.tom] = generateTom(format: format)
        drumBuffers[.shaker] = generateShaker(format: format)
        
        // Setup Drum Mixer
        // drumMixer already initialized in init
        if drumMixer.engine == nil {
            engine.attach(drumMixer)
        }
        engine.connect(drumMixer, to: mainMixer, format: format)
        
        // Create drum player pool
        for _ in 0..<12 { // Increased pool for more tracks
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: drumMixer, format: format) // Connect to drum mixer
            drumPlayers.append(player)
        }
    }
    
    func setMasterVolume(_ volume: Float) {
        mainMixer.outputVolume = volume
    }
    
    func setDrumVolume(_ volume: Float) {
        drumMixer.outputVolume = volume
    }
    
    func playDrum(_ type: DrumType) {
        guard let buffer = drumBuffers[type] else { return }
        
        // Find free player
        let player = drumPlayers.first(where: { !$0.isPlaying }) ?? drumPlayers.randomElement()!
        if player.isPlaying { player.stop() }
        
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        player.play()
    }
    
    // Synthesis Methods
    private func generateKick(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let duration = 0.3
        let length = UInt32(format.sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length) else { return nil }
        buffer.frameLength = length
        let channels = buffer.floatChannelData!
        
        for i in 0..<Int(length) {
            let t = Double(i) / format.sampleRate
            // Frequency sweep: 150Hz -> 50Hz
            let freq = 150.0 * exp(-15.0 * t)
            let sine = sin(2.0 * .pi * freq * t)
            let env = exp(-10.0 * t)
            let val = Float(sine * env) * 0.8
            channels[0][i] = val
            channels[1][i] = val
        }
        return buffer
    }
    
    private func generateSnare(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let duration = 0.2
        let length = UInt32(format.sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length) else { return nil }
        buffer.frameLength = length
        let channels = buffer.floatChannelData!
        
        for i in 0..<Int(length) {
            let t = Double(i) / format.sampleRate
            // White noise + Tone
            let noise = Float.random(in: -1...1)
            let tone = sin(2.0 * .pi * 180.0 * t)
            let env = exp(-20.0 * t)
            let val = Float(0.7 * Double(noise) + 0.3 * tone) * Float(env) * 0.6
            channels[0][i] = val
            channels[1][i] = val
        }
        return buffer
    }
    
    private func generateHat(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let duration = 0.05
        let length = UInt32(format.sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length) else { return nil }
        buffer.frameLength = length
        let channels = buffer.floatChannelData!
        
        for i in 0..<Int(length) {
            let t = Double(i) / format.sampleRate
            // High pass noise
            let noise = Float.random(in: -1...1)
            let env = exp(-80.0 * t)
            let val = noise * Float(env) * 0.4
            channels[0][i] = val
            channels[1][i] = val
        }
        return buffer
    }
    
    private func generateClap(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let duration = 0.15
        let length = UInt32(format.sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length) else { return nil }
        buffer.frameLength = length
        let channels = buffer.floatChannelData!
        
        for i in 0..<Int(length) {
            let t = Double(i) / format.sampleRate
            // Bursts of noise
            let noise = Float.random(in: -1...1)
            // Multi-burst envelope simulation
            let env = exp(-30.0 * t)
            let val = noise * Float(env) * 0.5
            channels[0][i] = val
            channels[1][i] = val
        }
        return buffer
    }
    
    private func generateTom(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let duration = 0.2
        let length = UInt32(format.sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length) else { return nil }
        buffer.frameLength = length
        let channels = buffer.floatChannelData!
        
        for i in 0..<Int(length) {
            let t = Double(i) / format.sampleRate
            // Pitch drop: 200Hz -> 100Hz
            let freq = 200.0 * exp(-10.0 * t)
            let sine = sin(2.0 * .pi * freq * t)
            let env = exp(-8.0 * t)
            let val = Float(sine * env) * 0.7
            channels[0][i] = val
            channels[1][i] = val
        }
        return buffer
    }
    
    private func generateShaker(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let duration = 0.05
        let length = UInt32(format.sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length) else { return nil }
        buffer.frameLength = length
        let channels = buffer.floatChannelData!
        
        for i in 0..<Int(length) {
            let t = Double(i) / format.sampleRate
            // Filtered noise
            let noise = Float.random(in: -1...1)
            let env = exp(-50.0 * t) // Softer decay
            let val = noise * Float(env) * 0.2 // Quieter
            channels[0][i] = val
            channels[1][i] = val
        }
        return buffer
    }
    

    enum ChiptuneType: CaseIterable {
        case coin, jump, laser, powerUp, blip
    }
    
    private var chiptuneBuffers: [ChiptuneType: AVAudioPCMBuffer] = [:]
    private var chiptunePlayers: [AVAudioPlayerNode] = []
    private var chiptuneMixer: AVAudioMixerNode
    
    private func generateChiptuneBuffers(format: AVAudioFormat) {
        chiptuneBuffers[.coin] = generateCoin(format: format)
        chiptuneBuffers[.jump] = generateJump(format: format)
        chiptuneBuffers[.laser] = generateLaser(format: format)
        chiptuneBuffers[.powerUp] = generatePowerUp(format: format)
        chiptuneBuffers[.blip] = generateBlip(format: format)
        
        // Setup Chiptune Mixer
        if chiptuneMixer.engine == nil {
            engine.attach(chiptuneMixer)
        }
        engine.connect(chiptuneMixer, to: mainMixer, format: format)
        
        // Create player pool
        for _ in 0..<10 {
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: chiptuneMixer, format: format)
            chiptunePlayers.append(player)
        }
    }
    
    func setChiptuneVolume(_ volume: Float) {
        chiptuneMixer.outputVolume = volume
    }
    
    func playChiptune(_ type: ChiptuneType) {
        guard let buffer = chiptuneBuffers[type] else { return }
        let player = chiptunePlayers.first(where: { !$0.isPlaying }) ?? chiptunePlayers.randomElement()!
        if player.isPlaying { player.stop() }
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        player.play()
    }
    
    // --- Pitched SFX for Strum Pad Taps ---
    
    enum SFXType {
        case laser, melody, explosion
    }
    
    private var pitchedSFXBuffers: [Int: [SFXType: AVAudioPCMBuffer]] = [:]
    
    func playPitchedSFX(type: SFXType, note: Int) {
        guard let buffers = pitchedSFXBuffers[note], let buffer = buffers[type] else { return }
        
        // Use chiptune mixer for these
        let player = chiptunePlayers.first(where: { !$0.isPlaying }) ?? chiptunePlayers.randomElement()!
        if player.isPlaying { player.stop() }
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        player.play()
    }
    
    private func generatePitchedSFXBuffers(format: AVAudioFormat) {
        for noteNumber in 36...96 {
            let freq = frequency(for: noteNumber)
            var buffers: [SFXType: AVAudioPCMBuffer] = [:]
            
            buffers[.laser] = generatePitchedLaser(format: format, frequency: freq)
            buffers[.melody] = generatePitchedMelody(format: format, frequency: freq)
            buffers[.explosion] = generatePitchedExplosion(format: format, frequency: freq)
            
            pitchedSFXBuffers[noteNumber] = buffers
        }
    }
    
    private func generatePitchedLaser(format: AVAudioFormat, frequency: Double) -> AVAudioPCMBuffer? {
        // "PEW" - Fast pitch drop from freq
        let duration = 0.15
        let length = UInt32(format.sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length) else { return nil }
        buffer.frameLength = length
        let channels = buffer.floatChannelData!
        
        for i in 0..<Int(length) {
            let t = Double(i) / format.sampleRate
            // Drop from 2x freq to 0.5x freq
            let f = (frequency * 2.0) * exp(-15.0 * t)
            let sine = sin(2.0 * .pi * f * t)
            let square = sine > 0 ? 0.5 : -0.5
            let env = exp(-10.0 * t)
            let val = Float(square * env) * 0.4
            channels[0][i] = val
            channels[1][i] = val
        }
        return buffer
    }
    
    private func generatePitchedMelody(format: AVAudioFormat, frequency: Double) -> AVAudioPCMBuffer? {
        // "DUN du DUn" - Rapid Arpeggio (Root - 5th - Octave)
        let duration = 0.2
        let length = UInt32(format.sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length) else { return nil }
        buffer.frameLength = length
        let channels = buffer.floatChannelData!
        
        for i in 0..<Int(length) {
            let t = Double(i) / format.sampleRate
            let phase = Int(t / 0.05) // Change every 50ms
            let f: Double
            switch phase {
            case 0: f = frequency
            case 1: f = frequency * 1.5 // 5th
            case 2: f = frequency * 2.0 // Octave
            default: f = frequency
            }
            
            let sine = sin(2.0 * .pi * f * t)
            let pulse = sine > 0.2 ? 0.5 : -0.5 // Pulse width
            let env = exp(-5.0 * t)
            let val = Float(pulse * env) * 0.4
            channels[0][i] = val
            channels[1][i] = val
        }
        return buffer
    }
    
    private func generatePitchedExplosion(format: AVAudioFormat, frequency: Double) -> AVAudioPCMBuffer? {
        // "Explosion" - Low pass noise + pitch drop
        let duration = 0.3
        let length = UInt32(format.sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length) else { return nil }
        buffer.frameLength = length
        let channels = buffer.floatChannelData!
        
        for i in 0..<Int(length) {
            let t = Double(i) / format.sampleRate
            let noise = Double.random(in: -1...1)
            // AM modulation with frequency to give it "pitch"
            let carrier = sin(2.0 * .pi * (frequency * 0.5) * t)
            let val = Float(noise * carrier) * Float(exp(-8.0 * t)) * 0.5
            channels[0][i] = val
            channels[1][i] = val
        }
        return buffer
    }
    
    // 8-Bit Synthesis Methods (Square/Triangle Waves)
    private func generateCoin(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        // B5 -> E6 rapid arpeggio
        let duration = 0.1
        let length = UInt32(format.sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length) else { return nil }
        buffer.frameLength = length
        let channels = buffer.floatChannelData!
        
        for i in 0..<Int(length) {
            let t = Double(i) / format.sampleRate
            let freq = t < 0.05 ? 987.77 : 1318.51 // B5 -> E6
            let sine = sin(2.0 * .pi * freq * t)
            let square = sine > 0 ? 0.5 : -0.5
            let env = exp(-10.0 * t)
            let val = Float(square * env) * 0.4
            channels[0][i] = val
            channels[1][i] = val
        }
        return buffer
    }
    
    private func generateJump(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        // Rising pitch slide
        let duration = 0.15
        let length = UInt32(format.sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length) else { return nil }
        buffer.frameLength = length
        let channels = buffer.floatChannelData!
        
        for i in 0..<Int(length) {
            let t = Double(i) / format.sampleRate
            let freq = 150.0 + (400.0 * (t / duration)) // Slide up
            let sine = sin(2.0 * .pi * freq * t)
            let square = sine > 0 ? 0.5 : -0.5
            let env = 1.0 - (t / duration)
            let val = Float(square * env) * 0.4
            channels[0][i] = val
            channels[1][i] = val
        }
        return buffer
    }
    
    private func generateLaser(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        // Fast falling pitch
        let duration = 0.15
        let length = UInt32(format.sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length) else { return nil }
        buffer.frameLength = length
        let channels = buffer.floatChannelData!
        
        for i in 0..<Int(length) {
            let t = Double(i) / format.sampleRate
            let freq = 1000.0 * exp(-20.0 * t)
            let sine = sin(2.0 * .pi * freq * t)
            let square = sine > 0 ? 0.5 : -0.5
            let env = exp(-10.0 * t)
            let val = Float(square * env) * 0.3
            channels[0][i] = val
            channels[1][i] = val
        }
        return buffer
    }
    
    private func generatePowerUp(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        // Major arpeggio C-E-G-C
        let duration = 0.4
        let length = UInt32(format.sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length) else { return nil }
        buffer.frameLength = length
        let channels = buffer.floatChannelData!
        
        for i in 0..<Int(length) {
            let t = Double(i) / format.sampleRate
            let phase = Int(t / 0.1)
            let freq: Double
            switch phase {
            case 0: freq = 261.63 // C4
            case 1: freq = 329.63 // E4
            case 2: freq = 392.00 // G4
            default: freq = 523.25 // C5
            }
            let sine = sin(2.0 * .pi * freq * t)
            let square = sine > 0 ? 0.5 : -0.5
            let val = Float(square) * 0.3
            channels[0][i] = val
            channels[1][i] = val
        }
        return buffer
    }
    
    private func generateBlip(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        // Short high blip
        let duration = 0.05
        let length = UInt32(format.sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length) else { return nil }
        buffer.frameLength = length
        let channels = buffer.floatChannelData!
        
        for i in 0..<Int(length) {
            let t = Double(i) / format.sampleRate
            let freq = 800.0
            let sine = sin(2.0 * .pi * freq * t)
            let square = sine > 0 ? 0.5 : -0.5
            let env = exp(-50.0 * t)
            let val = Float(square * env) * 0.3
            channels[0][i] = val
            channels[1][i] = val
        }
        return buffer
    }
}
    

