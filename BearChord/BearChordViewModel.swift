//
//  BearChordViewModel.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/26/25.
//

import SwiftUI
import Combine
import AVFoundation

// MetronomePreset removed in favor of manual BPM

// SongSection struct removed.

class BearChordViewModel: ObservableObject {
    static let shared = BearChordViewModel()
    
    // Single Pattern State
    @Published var drumGrid: [[Bool]] = Array(repeating: Array(repeating: false, count: 16), count: 6)
    @Published var chiptuneGrid: [[Bool]] = Array(repeating: Array(repeating: false, count: 16), count: 5)
    
    // Global Settings
    @Published var selectedKey: NoteName = .C {
        didSet {
            // Update chords when key changes
            stopAll()
            activeStrumChord = Chord(root: selectedKey, quality: .major)
        }
    }
    
    @Published var drumBPM: Double = 120.0 {
        didSet {
            if isDrumRunning {
                soundManager.startDrumSequencer(bpm: drumBPM)
            }
        }
    }
    
    @Published var isDrumRunning: Bool = false {
        didSet {
            if isDrumRunning {
                soundManager.startDrumSequencer(bpm: drumBPM)
            } else {
                soundManager.stopDrumSequencer()
            }
        }
    }
    
    @Published var chiptuneBPM: Double = 120.0 {
        didSet {
            if isChiptuneRunning {
                soundManager.startChiptuneSequencer(bpm: chiptuneBPM)
            }
        }
    }
    
    @Published var isChiptuneRunning: Bool = false {
        didSet {
            if isChiptuneRunning {
                soundManager.startChiptuneSequencer(bpm: chiptuneBPM)
            } else {
                soundManager.stopChiptuneSequencer()
            }
        }
    }
    
    @Published var wobbleAmount: Float = 0.0 {
        didSet {
            soundManager.setPitchBend(wobbleAmount)
        }
    }
    
    @Published var selectedChords: Set<Chord> = []
    @Published var activeStrumChord: Chord = Chord(root: .C, quality: .major) // Persists for strumming
    @Published var volume: Float = 0.8 {
        didSet {
            soundManager.setMasterVolume(volume)
        }
    }
    @Published var isSustainMode: Bool = false {
        didSet {
            stopAll()
        }
    }
    @Published var isChordAutoPlay: Bool = true // Default On
    @Published var isChipStrum: Bool = true // Chip Strum Toggle (Default On)
    
    // ...
    
    func strumNote(_ note: Int) {
        // Swipe Gesture (Short Note)
        strumNoteOn(note)
        
        // Auto-release after short duration
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.strumNoteOff(note)
        }
    }
    
    func strumNoteOn(_ note: Int) {
        if isChipStrum {
            // Determine range for SFX or Play Note
             if note < 55 {
                soundManager.playPitchedSFX(type: .explosion, note: note)
            } else if note > 75 {
                soundManager.playPitchedSFX(type: .laser, note: note)
            } else {
                soundManager.playPitchedSFX(type: .melody, note: note)
            }
            // Note: SFX are "fire and forget", they don't sustain well usually, 
            // but if we want to record the duration, we record the event.
        } else {
            soundManager.playNote(note)
        }
        
        if isRecording {
            let noteOn = LoopEvent(note: note, isNoteOn: true, timestamp: currentTime, isSustain: false)
            
            var channel = channels[selectedChannelIndex]
            channel.events.append(noteOn)
            channels[selectedChannelIndex] = channel
            
            print("DEBUG: Recorded Strum NoteOn \(note) at \(currentTime)")
        }
    }
    
    func strumNoteOff(_ note: Int) {
        if !isChipStrum {
            soundManager.stopNote(note)
        }
        
        if isRecording {
            let noteOff = LoopEvent(note: note, isNoteOn: false, timestamp: currentTime, isSustain: false)
            
            var channel = channels[selectedChannelIndex]
            channel.events.append(noteOff)
            channels[selectedChannelIndex] = channel
            
            print("DEBUG: Recorded Strum NoteOff \(note) at \(currentTime)")
        }
    }
    
    @Published var activeModifier: ChordQuality? // The currently held modifier
    
    @Published var selectedScale: ScaleType = .major {
        didSet {
            stopAll()
            activeStrumChord = Chord(root: selectedKey, quality: .major) // Reset strum chord
        }
    }
    
    let soundManager = SoundManager.shared
    
    // ... (existing code) ...


    
    // Diatonic Chords for the selected key and scale
    var currentChords: [Chord] {
        return Scale(root: selectedKey, type: selectedScale).diatonicChords
    }
    
    // Display Properties
    var displayChordName: String {
        if selectedChords.isEmpty {
            return "READY"
        }
        return activeStrumChord.name
    }
    
    var displayNotes: String {
        if selectedChords.isEmpty {
            return "Select a Chord"
        }
        let noteNames = activeStrumChord.notes.map { note -> String in
            let noteIndex = note.midiNote % 12
            return NoteName.allCases[noteIndex].rawValue
        }
        return noteNames.joined(separator: " ")
    }
    
    // Sequencer UI State
    var sequencerGrid: [[Bool]] {
        get { return drumGrid }
        set { drumGrid = newValue }
    }
    
    @Published var currentStep: Int = 0
    @Published var isSequencerOpen: Bool = false
    @Published var drumVolume: Float = 1.0 {
        didSet { soundManager.setDrumVolume(drumVolume) }
    }
    
    @Published var currentChiptuneStep: Int = 0
    @Published var isChiptuneOpen: Bool = false
    @Published var chiptuneVolume: Float = 1.0 {
        didSet { soundManager.setChiptuneVolume(chiptuneVolume) }
    }
    
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        // Setup Audio Session (Fix for Mic Crash)
        setupAudio()
        
        // Start engine
        soundManager.start()
        
        // Forward SoundManager changes
        soundManager.objectWillChange
            .sink { [weak self] (_: Void) in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
            
        // Setup Sequencer Callbacks
        soundManager.onDrumStep = { [weak self] step in
            DispatchQueue.main.async {
                self?.handleStep(step)
            }
        }
        
        soundManager.onChiptuneStep = { [weak self] step in
            DispatchQueue.main.async {
                self?.handleChiptuneStep(step)
            }
        }
        
        // Load Last Project or Create New
        if let projects = projectManager.listSongs().first {
             loadProject(url: projects)
        } else {
             createNewProject()
        }
        
        // Start Loop Timer
        startPlaybackLoop()
    }
    
    // ... (existing code) ...

    func togglePlayback() {
        if isPlaying {
            pauseAll()
        } else {
            isPlaying = true
        }
    }
    
    func pauseAll() {
        isPlaying = false
        stopAll()
        
        // Stop all audio players
        for player in audioPlayers.values {
            player.stop()
        }
    }
    
    // MARK: - Sequencer Logic
    
    func handleStep(_ step: Int) {
        currentStep = step
        
        // Play Drums
        // Row 0: Kick, 1: Snare, 2: Hat, 3: Clap, 4: Tom, 5: Shaker
        let drumTypes: [SoundManager.DrumType] = [.kick, .snare, .hat, .clap, .tom, .shaker]
        for (row, type) in drumTypes.enumerated() {
            if row < drumGrid.count && drumGrid[row][step] {
                soundManager.playDrum(type)
            }
        }
    }
    
    func handleChiptuneStep(_ step: Int) {
        currentChiptuneStep = step
        
        // Check grid and play chiptunes
        // Row 0: Coin, 1: Jump, 2: Laser, 3: PowerUp, 4: Blip
        let chiptuneTypes: [SoundManager.ChiptuneType] = [.coin, .jump, .laser, .powerUp, .blip]
        for (row, type) in chiptuneTypes.enumerated() {
            if row < chiptuneGrid.count && chiptuneGrid[row][step] {
                soundManager.playChiptune(type)
            }
        }
    }
    
    // MARK: - Loop & Channel State
    @Published var channels: [Channel] = [
        Channel(id: UUID(), name: "Channel 1", color: .blue)
    ]
    @Published var selectedChannelIndex: Int = 0
    @Published var isRecording: Bool = false
    
    // Timeline State
    @Published var masterLoopLength: TimeInterval = 0.0 // 0 = Free/Unset
    @Published var currentTime: TimeInterval = 0.0
    @Published var isPlaying: Bool = true // Global Play/Pause
    @Published var isSettingsOpen: Bool = false // Settings Toggle
    
    // Recording State
    @Published var recordingStartTime: Date?
    
    // Audio Recording
    private var audioRecorder: AVAudioRecorder?
    private var audioPlayers: [UUID: AVAudioPlayer] = [:] // Map channel ID to player
    
    // Playback State
    private var playbackTimer: Timer?
    private var lastTickTime: Date?
    
    // Octave Shift
    @Published var octaveShift: Int = 0 {
        didSet {
            // Update drones if playing
            if isSustainMode && !selectedChords.isEmpty {
                updateDrones()
            }
        }
    }
    
    func addChannel() {
        guard channels.count < 6 else { return } // Increased limit for vocal
        let newIndex = channels.count + 1
        let colors: [Color] = [.blue, .orange, .purple, .green, .red, .pink]
        let color = colors[(newIndex - 1) % colors.count]
        
        let newChannel = Channel(id: UUID(), name: "Channel \(newIndex)", color: color)
        channels.append(newChannel)
        selectedChannelIndex = channels.count - 1 // Select new channel
    }
    
    func addVocalChannel() {
        guard channels.count < 6 else { return }
        let newChannel = Channel(id: UUID(), name: "Vocals", color: .pink, type: .audio)
        channels.append(newChannel)
        selectedChannelIndex = channels.count - 1
    }
    
    // MARK: - Initialization (Merged with existing init)
    private func setupAudio() {
        // This function is a placeholder. The actual audio engine setup is in SoundManager.start()
        // Setup Audio Session for Playback (High Quality Bluetooth)
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Failed to setup audio session: \(error)")
        }
    }
    
    // MARK: - Loop Logic
    
    private func startPlaybackLoop() {
        print("DEBUG: Starting Playback Loop")
        lastTickTime = Date()
        // High frequency timer for checking loop events
        playbackTimer = Timer.scheduledTimer(withTimeInterval: 0.01, repeats: true) { [weak self] _ in
            self?.checkLoopEvents()
        }
    }
    
    private func checkLoopEvents() {
        guard isPlaying else {
            lastTickTime = Date() // Reset tick time so we don't jump when resuming
            return
        }
        
        let now = Date()
        let deltaTime = now.timeIntervalSince(lastTickTime ?? now)
        lastTickTime = now
        
        // Advance Global Time ONLY if we have a loop or are recording
        let prevTime = currentTime
        
        if masterLoopLength > 0 || isRecording {
            currentTime += deltaTime
        } else {
            currentTime = 0
            return // Nothing to play if no loop and not recording
        }
        
        // Handle Looping
        var didWrap = false
        if masterLoopLength > 0 && currentTime >= masterLoopLength {
            currentTime = 0
            didWrap = true
        }
        
        for i in 0..<channels.count {
            let channel = channels[i]
            
            // Skip if muted
            if channel.isMuted {
                // Also stop audio player if muted
                if channel.type == .audio, let player = audioPlayers[channel.id], player.isPlaying {
                    player.stop()
                }
                continue
            }
            
            // Audio Channel Playback Logic
            if channel.type == .audio {
                // If recording, don't play
                if channel.isRecording { continue }
                
                guard let url = channel.audioURL else { continue }
                
                // Create player if missing
                if audioPlayers[channel.id] == nil {
                    do {
                        let newPlayer = try AVAudioPlayer(contentsOf: url)
                        newPlayer.volume = channel.volume
                        newPlayer.prepareToPlay()
                        audioPlayers[channel.id] = newPlayer
                        print("DEBUG: Created player for \(channel.name)")
                    } catch {
                        print("DEBUG: Failed to create player for \(channel.name): \(error)")
                        continue
                    }
                }
                
                let player = audioPlayers[channel.id]
                
                // Trigger Logic
                // 1. Loop Wrap
                // 2. Start of Playback (prevTime == 0 && currentTime > 0)
                // 3. Just loaded and playing?
                
                if didWrap || (prevTime == 0 && currentTime > 0) {
                    print("DEBUG: Triggering Audio for \(channel.name) at \(currentTime)")
                    player?.currentTime = 0
                    player?.play()
                }
                continue
            }
            
            // Instrument Channel Logic (Events)
            if channel.events.isEmpty { continue }
            
            // If recording this channel, don't play back its own events (unless overdub?)
            if channel.isRecording { continue }
            
            // Check for events
            for event in channel.events {
                var shouldTrigger = false
                
                if didWrap {
                    // Check end of loop (prevTime ... masterLoopLength)
                    if event.timestamp > prevTime && event.timestamp <= masterLoopLength {
                        shouldTrigger = true
                    }
                    // Check start of loop (0 ... currentTime)
                    else if event.timestamp >= 0 && event.timestamp <= currentTime {
                        shouldTrigger = true
                    }
                } else {
                    // Normal case
                    if event.timestamp > prevTime && event.timestamp <= currentTime {
                        shouldTrigger = true
                    }
                }
                
                if shouldTrigger {
                    // Trigger Event
                    if event.isNoteOn {
                        print("DEBUG: Playing Event Note \(event.note) at \(currentTime) (Sustain: \(event.isSustain))")
                        if event.isSustain {
                            soundManager.playDroneNote(event.note)
                        } else if isChipStrum {
                            // Match logic from strumNoteOn
                            if event.note < 55 {
                                soundManager.playPitchedSFX(type: .explosion, note: event.note)
                            } else if event.note > 75 {
                                soundManager.playPitchedSFX(type: .laser, note: event.note)
                            } else {
                                soundManager.playPitchedSFX(type: .melody, note: event.note)
                            }
                        } else {
                            soundManager.playNote(event.note)
                        }
                    } else {
                        // print("DEBUG: Stopping Event Note \(event.note)")
                        if event.isSustain {
                            soundManager.stopDroneNote(event.note)
                        } else {
                            soundManager.stopNote(event.note)
                        }
                    }
                }
            }
        }
        
        // Auto-Stop Recording if we hit loop end (and not first track)
        if isRecording && masterLoopLength > 0 && didWrap {
             // Optional: Stop recording automatically at loop end?
             // For now, let's keep it manual or maybe just loop record (overdub)?
             // User requested "creates a timeline... based on what was recorded".
        }
    }
    
    // MARK: - Channel Controls
    
    func toggleRecording() {
        guard selectedChannelIndex < channels.count else { return }
        
        if isRecording {
            // STOP Recording
            stopRecording()
        } else {
            // START Recording
            startRecording()
        }
    }
    
    private func startRecording() {
        isRecording = true
        recordingStartTime = Date()
        
        // If this is the first recording (masterLoopLength == 0), we start from 0
        if masterLoopLength == 0 {
            currentTime = 0
        }
        
        var channel = channels[selectedChannelIndex]
        channel.isRecording = true
        
        if channel.type == .audio {
            // Switch to PlayAndRecord Session for Mic Access
            soundManager.pauseEngine()
            do {
                try AVAudioSession.sharedInstance().setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothHFP, .allowBluetoothA2DP])
                try AVAudioSession.sharedInstance().setActive(true)
            } catch {
                print("Failed to switch to PlayAndRecord: \(error)")
            }
            soundManager.resumeEngine()
            
            // Start Audio Recording
            guard let url = getRecordingURL(for: channel.id) else {
                print("Error: No active project to record to.")
                return
            }
            
            print("DEBUG: Starting Recording to \(url.path)")
            
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 44100,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]
            
            do {
                audioRecorder = try AVAudioRecorder(url: url, settings: settings)
                let success = audioRecorder?.record() ?? false
                if success {
                    channel.audioURL = url
                    print("DEBUG: Audio Recorder Started Successfully")
                } else {
                    print("DEBUG: Audio Recorder Failed to Start")
                }
            } catch {
                print("Could not start audio recording: \(error)")
            }
        } else {
            // Instrument Recording
            channel.events = []
            
            // Ensure we are in Playback mode (Mic Off)
            if AVAudioSession.sharedInstance().category == .playAndRecord {
                soundManager.pauseEngine()
                do {
                    try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [])
                    try AVAudioSession.sharedInstance().setActive(true)
                } catch {
                    print("Failed to ensure Playback session: \(error)")
                }
                soundManager.resumeEngine()
            }
        }
        channels[selectedChannelIndex] = channel
    }
    
    private func stopRecording() {
        guard let startTime = recordingStartTime else { return }
        isRecording = false
        
        var channel = channels[selectedChannelIndex] // Get a mutable copy
        channel.isRecording = false
        
        // Common Loop Length Logic (Moved out of Audio block)
        let elapsed = Date().timeIntervalSince(startTime)
        
        // If this was the first recording, set the Master Loop Length
        if masterLoopLength == 0 {
            masterLoopLength = elapsed
            print("Master Loop Length Set: \(masterLoopLength)")
        }
        
        channel.loopLength = masterLoopLength > 0 ? masterLoopLength : elapsed

        if channel.type == .audio {
            // Stop Audio Recorder
            audioRecorder?.stop()
            audioRecorder = nil // Release file handle
            print("DEBUG: Stopped audio recording")
            
            // Verify File
            if let url = channel.audioURL {
                let exists = FileManager.default.fileExists(atPath: url.path)
                if exists {
                    if let attr = try? FileManager.default.attributesOfItem(atPath: url.path),
                       let size = attr[.size] as? UInt64 {
                        print("DEBUG: Audio File Exists. Size: \(size) bytes")
                    } else {
                        print("DEBUG: Audio File Exists but size unknown")
                    }
                } else {
                    print("DEBUG: ERROR - Audio File DOES NOT EXIST at \(url.path)")
                }
            }
            
            // Switch back to Playback Session (High Quality)
            soundManager.pauseEngine()
            do {
                try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [])
                try AVAudioSession.sharedInstance().setActive(true)
            } catch {
                print("Failed to switch back to Playback: \(error)")
            }
            soundManager.resumeEngine()
        }
        
        print("Recorded Channel \(selectedChannelIndex + 1). Loop Length: \(channel.loopLength)")
        print("DEBUG: Event Count: \(channel.events.count)")
        for event in channel.events {
            print("DEBUG: Event: \(event.isNoteOn ? "ON" : "OFF") Note: \(event.note) Time: \(event.timestamp)")
        }
        
        // Update Channel in Array
        channels[selectedChannelIndex] = channel
        
        // Auto-Save
        saveProject()
    }
    
    func deleteChannel() {
        if channels.count > 1 {
            // Delete the channel
            let channelToRemove = channels[selectedChannelIndex]
            
            // Stop audio if playing
            if let player = audioPlayers[channelToRemove.id] {
                player.stop()
                audioPlayers.removeValue(forKey: channelToRemove.id)
            }
            
            channels.remove(at: selectedChannelIndex)
            
            // Adjust selection
            if selectedChannelIndex >= channels.count {
                selectedChannelIndex = channels.count - 1
            }
        } else {
            // Only 1 channel, just clear it
            clearChannel()
        }
    }
    
    func clearAllChannels() {
        stopAll()
        
        // Stop all audio players
        for player in audioPlayers.values {
            player.stop()
        }
        audioPlayers.removeAll()
        
        // Reset to single empty channel
        channels = [Channel(id: UUID(), name: "Channel 1", color: .blue)]
        selectedChannelIndex = 0
        
        // Reset Timeline
        masterLoopLength = 0
        currentTime = 0
        isRecording = false
        recordingStartTime = nil
        
        print("All Channels Cleared")
    }
    
    func clearChannel() {
        channels[selectedChannelIndex].events = []
        channels[selectedChannelIndex].loopLength = 0
        channels[selectedChannelIndex].isRecording = false
        isRecording = false // Safety
        
        // If clearing the first channel, reset the timeline
        if selectedChannelIndex == 0 && channels.count == 1 {
            masterLoopLength = 0
            currentTime = 0
            print("Timeline Cleared (Channel 1 Cleared)")
        }
    }
    
    func toggleMute() {
        channels[selectedChannelIndex].isMuted.toggle()
    }
    
    func recordNewMicLayer() {
        if isRecording {
            // If already recording, stop it
            stopRecording()
        } else {
            // 1. Add new vocal channel
            addVocalChannel()
            
            // 2. Start Recording
            startRecording()
        }
    }
    
    // MARK: - Audio Control Wrappers
    
    func padDown(_ chord: Chord) {
        print("DEBUG: padDown \(chord.name)")
        // Apply modifier if active
        let effectiveChord: Chord
        if let modifier = activeModifier {
            effectiveChord = Chord(root: chord.root, quality: modifier)
        } else {
            effectiveChord = chord
        }
        
        activeStrumChord = effectiveChord
        
        // Update Selection State (Visuals & Strum Pad)
        if isSustainMode {
            // Latch Mode: Stop previous if replacing
             for oldChord in selectedChords {
                let notesToStop = oldChord.notes.map { $0.midiNote + (octaveShift * 12) }
                for note in notesToStop {
                    soundManager.stopNote(note)
                    
                    // Record NoteOff if Recording
                    if isRecording {
                        let event = LoopEvent(note: note, isNoteOn: false, timestamp: currentTime)
                        channels[selectedChannelIndex].events.append(event)
                    }
                }
            }
            selectedChords.removeAll()
            selectedChords.insert(effectiveChord)
        } else {
            // Momentary
            let sameRoot = selectedChords.filter { $0.root == effectiveChord.root }
            for c in sameRoot { selectedChords.remove(c) }
            selectedChords.insert(effectiveChord)
        }
        
        // Audio Playback (Only if Auto Play is On)
        if isChordAutoPlay {
            // Play New Notes (Attack) - REDUCED VOLUME (0.2)
            let notesToPlay = effectiveChord.notes.map { $0.midiNote + (octaveShift * 12) }
            for note in notesToPlay {
                soundManager.playNote(note, volume: 0.2)
                
                // Record Event if Recording
                if isRecording {
                    // Use global currentTime
                    let event = LoopEvent(note: note, isNoteOn: true, timestamp: currentTime, isSustain: true)
                    
                    // Explicitly update channel to ensure @Published fires
                    var channel = channels[selectedChannelIndex]
                    channel.events.append(event)
                    channels[selectedChannelIndex] = channel
                    
                    print("DEBUG: Recorded NoteOn \(note) at \(currentTime)")
                }
            }
            
            updateDrones()
        }
    }
    
    func padUp(_ chord: Chord) {
        print("DEBUG: padUp \(chord.name)")
        if isSustainMode {
            // Latch: Do nothing on release
        } else {
            // Momentary: Remove from set
            let chordsToRemove = selectedChords.filter { $0.root == chord.root }
            for c in chordsToRemove {
                selectedChords.remove(c)
                
                // Stop notes
                let notesToStop = c.notes.map { $0.midiNote + (octaveShift * 12) }
                for note in notesToStop {
                    soundManager.stopNote(note)
                    
                    // Record NoteOff if Recording
                    if isRecording {
                        let event = LoopEvent(note: note, isNoteOn: false, timestamp: currentTime, isSustain: true)
                        
                        // Explicitly update channel
                        var channel = channels[selectedChannelIndex]
                        channel.events.append(event)
                        channels[selectedChannelIndex] = channel
                        
                        print("DEBUG: Recorded NoteOff \(note) at \(currentTime)")
                    }
                }
            }
            updateDrones()
        }
    }
    
    private func updateDrones() {
        // Calculate union of all notes from selected chords (User Input)
        var allNotes: Set<Int> = []
        for chord in selectedChords {
            let notes = chord.notes.map { $0.midiNote + (octaveShift * 12) } // Apply octave shift!
            allNotes.formUnion(notes)
        }
        
        // print("DEBUG: updateDrones active: \(allNotes)")
        soundManager.updateDrone(activeNotes: allNotes)
    }
    
    func stopAll() {
        selectedChords.removeAll()
        soundManager.stopAllDrones()
        isDrumRunning = false
        isChiptuneRunning = false
        
        // Stop all channels?
        // Maybe not stop loops, just stop live sound?
        // For "Panic" button behavior, we should probably stop everything.
    }
    
    // MARK: - Project Management (Local Storage)
    
    @Published var currentProjectURL: URL?
    @Published var isShowingProjectList = false
    
    private let projectManager = ProjectManager.shared
    
    func createNewProject() {
        if let url = projectManager.createNewSong() {
            loadProject(url: url)
        }
    }
    
    func loadProject(url: URL) {
        // Save current if needed?
        // saveProject() 
        
        guard let data = projectManager.loadSong(from: url) else {
            print("Failed to load song data from \(url)")
            return
        }
        
        stopAll()
        
        self.currentProjectURL = url
        self.drumGrid = data.drumGrid
        self.chiptuneGrid = data.chiptuneGrid
        self.drumBPM = data.bpm
        self.chiptuneBPM = data.bpm
        self.masterLoopLength = data.masterLoopLength
        
        // Restore Channels & Fixup Audio URLs
        var restoredChannels = data.channels
        let recordingsDir = projectManager.recordingsDirectory(for: url)
        
        for i in 0..<restoredChannels.count {
            if restoredChannels[i].type == .audio {
                // Reconstruct URL based on ID
                let fileName = "recording-\(restoredChannels[i].id.uuidString).m4a"
                let fileURL = recordingsDir.appendingPathComponent(fileName)
                
                // Verify existence
                if FileManager.default.fileExists(atPath: fileURL.path) {
                    restoredChannels[i].audioURL = fileURL
                } else {
                    print("Warning: Audio file missing for channel \(restoredChannels[i].name): \(fileURL.path)")
                    restoredChannels[i].audioURL = nil
                }
            }
        }
        
        self.channels = restoredChannels
        
        // Reset Selection
        if !channels.isEmpty {
            selectedChannelIndex = 0
        }
        
        print("Loaded Project: \(url.lastPathComponent)")
    }
    
    func saveProject() {
        guard let url = currentProjectURL else { return }
        
        let data = BearChordDocumentData(
            drumGrid: drumGrid,
            chiptuneGrid: chiptuneGrid,
            bpm: drumBPM,
            masterLoopLength: masterLoopLength,
            channels: channels
        )
        
        projectManager.saveSong(data: data, to: url)
    }
    
    // MARK: - Recording Logic Update
    
    // Helper to get recording URL for current project
    private func getRecordingURL(for channelID: UUID) -> URL? {
        guard let projectURL = currentProjectURL else { return nil }
        let recordingsDir = projectManager.recordingsDirectory(for: projectURL)
        let fileName = "recording-\(channelID.uuidString).m4a"
        return recordingsDir.appendingPathComponent(fileName)
    }
    // Legacy UserDefaults methods (kept for fallback/compatibility if needed, or can be removed)
    func saveSong() {
        // Save grids
        if let drumData = try? JSONEncoder().encode(drumGrid),
           let chiptuneData = try? JSONEncoder().encode(chiptuneGrid) {
            UserDefaults.standard.set(drumData, forKey: "SavedDrumGrid")
            UserDefaults.standard.set(chiptuneData, forKey: "SavedChiptuneGrid")
        }
    }
    
    func loadSong() {
        if let drumData = UserDefaults.standard.data(forKey: "SavedDrumGrid"),
           let decodedDrum = try? JSONDecoder().decode([[Bool]].self, from: drumData) {
            drumGrid = decodedDrum
        }
        
        if let chiptuneData = UserDefaults.standard.data(forKey: "SavedChiptuneGrid"),
           let decodedChiptune = try? JSONDecoder().decode([[Bool]].self, from: chiptuneData) {
            chiptuneGrid = decodedChiptune
        }
    }
    
    func clearSong() {
        clearSequencer()
        clearChiptune()
        stopAll()
        saveSong()
    }
    
    // MARK: - Editing Logic
    
    func toggleStep(row: Int, col: Int) {
        drumGrid[row][col].toggle()
        objectWillChange.send() // Force UI update
        saveSong()
    }
    
    func toggleChiptuneStep(row: Int, col: Int) {
        chiptuneGrid[row][col].toggle()
        objectWillChange.send()
        saveSong()
    }
    
    func clearSequencer() {
        drumGrid = Array(repeating: Array(repeating: false, count: 16), count: 6)
        objectWillChange.send()
        saveSong()
    }
    
    func clearChiptune() {
        chiptuneGrid = Array(repeating: Array(repeating: false, count: 16), count: 5)
        objectWillChange.send()
        saveSong()
    }
    
    // MARK: - Presets
    
    enum SequencerPreset { case rock, techno, hiphop, funk, disco }
    enum ChiptunePreset { case adventure, dungeon, boss }
    
    func loadPreset(_ preset: SequencerPreset) {
        clearSequencer()
        var grid = drumGrid
        
        switch preset {
        case .rock:
            // Kick
            grid[0][0] = true; grid[0][8] = true
            // Snare
            grid[1][4] = true; grid[1][12] = true
            // Hat 8ths
            for i in stride(from: 0, to: 16, by: 2) { grid[2][i] = true }
            
        case .techno:
            // Kick 4-on-floor
            for i in stride(from: 0, to: 16, by: 4) { grid[0][i] = true }
            // Hat off-beats
            for i in stride(from: 2, to: 16, by: 4) { grid[2][i] = true }
            // Clap
            grid[3][4] = true; grid[3][12] = true
            // Shaker 16ths
            for i in 0..<16 { grid[5][i] = true }
            
        case .hiphop:
            // Kick
            grid[0][0] = true; grid[0][7] = true; grid[0][10] = true
            // Snare
            grid[1][4] = true; grid[1][12] = true
            // Hat 16ths
            for i in 0..<16 { grid[2][i] = true }
            
        case .funk:
            // Kick syncopated
            grid[0][0] = true; grid[0][10] = true; grid[0][11] = true
            // Snare
            grid[1][4] = true; grid[1][12] = true; grid[1][15] = true // Ghost note
            // Hat 16ths
            for i in 0..<16 { grid[2][i] = true }
            // Tom fills
            grid[4][14] = true
            
        case .disco:
            // Kick 4-on-floor
            for i in stride(from: 0, to: 16, by: 4) { grid[0][i] = true }
            // Snare
            grid[1][4] = true; grid[1][12] = true
            // Hat Open/Close (simulated with Hat + Shaker)
            for i in stride(from: 2, to: 16, by: 4) { grid[2][i] = true }
            // Shaker 16ths
            for i in 0..<16 { grid[5][i] = true }
        }
        drumGrid = grid
        saveSong()
    }
    
    func loadChiptunePreset(_ preset: ChiptunePreset) {
        clearChiptune()
        var grid = chiptuneGrid
        
        switch preset {
        case .adventure:
            // Coin on 0, 8
            grid[0][0] = true; grid[0][8] = true
            // Jump on 4
            grid[1][4] = true
            // Blip 8ths
            for i in stride(from: 0, to: 16, by: 2) { grid[4][i] = true }
            
        case .dungeon:
            // Laser on 0, 4, 8, 12 (Quarter notes)
            for i in stride(from: 0, to: 16, by: 4) { grid[2][i] = true }
            // Blip random
            grid[4][2] = true; grid[4][6] = true; grid[4][10] = true
            
        case .boss:
            // PowerUp on 0
            grid[3][0] = true
            // Laser rapid fire
            for i in stride(from: 4, to: 16, by: 2) { grid[2][i] = true }
            // Jump on 12
            grid[1][12] = true
        }
        chiptuneGrid = grid
        saveSong()
    }
    
    func stopSequencer() {
        isDrumRunning = false
        isChiptuneRunning = false
    }
    
    func selectKey(_ key: NoteName) {
        selectedKey = key
        // Clear previous selection
        selectedChords.removeAll()
        updateDrones()
        
        // Default to the I chord (Root Major) for strumming
        activeStrumChord = Chord(root: key, quality: .major)
    }
    
    // Modifier Logic
    func toggleModifier(_ quality: ChordQuality) {
        if activeModifier == quality {
            // Toggle Off
            activeModifier = nil
        } else {
            // Toggle On (Switch)
            activeModifier = quality
        }
        
        // Live Update: Apply new modifier to active chords
        if isSustainMode && !selectedChords.isEmpty {
            if let currentChord = selectedChords.first {
                if let modifier = activeModifier {
                    let newChord = Chord(root: currentChord.root, quality: modifier)
                    selectedChords = [newChord]
                    activeStrumChord = newChord
                    updateDrones()
                }
            }
        }
    }
    
    // Interaction Logic
    
    // Interaction Logic
}
