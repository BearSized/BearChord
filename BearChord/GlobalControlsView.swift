//
//  GlobalControlsView.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/26/25.
//

import SwiftUI

struct GlobalControlsView: View {
    @ObservedObject var viewModel: BearChordViewModel
    
    // Helper bindings for Int-based sliders
    private var volumeBinding: Binding<Int> {
        Binding(
            get: { Int(viewModel.volume * 100) },
            set: { viewModel.volume = Float($0) / 100.0 }
        )
    }
    
    private var bpmBinding: Binding<Int> {
        Binding(
            get: { Int(viewModel.drumBPM) },
            set: { viewModel.drumBPM = Double($0) }
        )
    }
    
    private var keyBinding: Binding<Int> {
        Binding(
            get: { NoteName.allCases.firstIndex(of: viewModel.selectedKey) ?? 0 },
            set: { index in
                if index >= 0 && index < NoteName.allCases.count {
                    viewModel.selectedKey = NoteName.allCases[index]
                }
            }
        )
    }

    var body: some View {
        GeometryReader { geometry in
            let isSmallScreen = geometry.size.width < 410 // Increased to include Pro Max width (approx 390-430 depending on padding)
            let spacing: CGFloat = isSmallScreen ? 8 : 16
            let sliderSpacing: CGFloat = isSmallScreen ? 12 : 24
            
            VStack(spacing: spacing) {
                // Row 1: Sliders (Key, Scale, Octave) - Adaptive Grid
                // On small screens, split into two rows
                if isSmallScreen {
                    VStack(spacing: 12) {
                        HStack(spacing: 12) {
                            keyControl(isSmall: true)
                            scaleControl(isSmall: true)
                        }
                        HStack(spacing: 12) {
                            octaveControl(isSmall: true)
                            Menu {
                                Button("New Song", action: {
                                    viewModel.createNewProject()
                                })
                                
                                Button("My Songs", action: {
                                    viewModel.isShowingProjectList = true
                                })
                                
                                Button("Save Now", action: {
                                    viewModel.saveProject()
                                })
                            } label: {
                                Image(systemName: "folder")
                                    .font(.system(size: 20))
                                    .foregroundColor(.white)
                                    .frame(width: 44, height: 44)
                                    .background(Color.white.opacity(0.2))
                                    .clipShape(Circle())
                            }
                            .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
                            latchToggle
                            autoToggle
                            chipStrumToggle
                        }
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(12)
                    .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
                } else {
                    HStack(spacing: sliderSpacing) {
                        keyControl(isSmall: false)
                        scaleControl(isSmall: false)
                        octaveControl(isSmall: false)
                        latchToggle
                        autoToggle
                        chipStrumToggle
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(12)
                    .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
                }
                
                // Row 3: Volume & BPM
                HStack(spacing: sliderSpacing) {
                    // Master Volume
                    VStack(alignment: .leading, spacing: 4) {
                        Text("MASTER: \(Int(viewModel.volume * 100))%")
                            .font(.caption)
                            .bold()
                            .foregroundColor(.gray)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        
                        Slider(value: $viewModel.volume, in: 0...1)
                            .accentColor(.green)
                    }
                    
                    // Channel Volume
                    VStack(alignment: .leading, spacing: 4) {
                        Text("CH \(viewModel.selectedChannelIndex + 1): \(Int(viewModel.channels[viewModel.selectedChannelIndex].volume * 100))%")
                            .font(.caption)
                            .bold()
                            .foregroundColor(.gray)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        
                        Slider(value: $viewModel.channels[viewModel.selectedChannelIndex].volume, in: 0...1)
                            .accentColor(.orange)
                    }
                    
                    // BPM
                    VStack(alignment: .leading, spacing: 4) {
                        Text("BPM: \(Int(viewModel.drumBPM))")
                            .font(.caption)
                            .bold()
                            .foregroundColor(.gray)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        
                        Slider(value: $viewModel.drumBPM, in: 40...240, step: 1)
                            .accentColor(.red)
                    }
                }
                .padding()
                .background(Color.white)
                .cornerRadius(12)
                .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
                
                Spacer()
            }
            .padding(isSmallScreen ? 8 : 16)
            // Removed background/shadow/frame to allow inline embedding
            // .background(Color.white)
            // .cornerRadius(12)
            // .shadow(...)
            // .frame(...)
        }
    }
    
    // Extracted Views for cleaner body
    @ViewBuilder
    func keyControl(isSmall: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("KEY: \(viewModel.selectedKey.rawValue)")
                .font(.caption)
                .bold()
                .foregroundColor(.gray)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            
            if isSmall {
                Picker("Key", selection: $viewModel.selectedKey) {
                    ForEach(NoteName.allCases, id: \.self) { note in
                        Text(note.rawValue).tag(note)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
            } else {
                Slider(value: Binding(
                    get: { Double(viewModel.selectedKey.index) },
                    set: { viewModel.selectedKey = NoteName.allCases[Int($0)] }
                ), in: 0...11, step: 1)
                .accentColor(.blue)
            }
        }
    }
    
    @ViewBuilder
    func scaleControl(isSmall: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("SCALE: \(viewModel.selectedScale.rawValue)")
                .font(.caption)
                .bold()
                .foregroundColor(.gray)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            
            if isSmall {
                Picker("Scale", selection: $viewModel.selectedScale) {
                    ForEach(ScaleType.allCases, id: \.self) { scale in
                        Text(scale.rawValue).tag(scale)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
            } else {
                Slider(value: Binding(
                    get: { Double(ScaleType.allCases.firstIndex(of: viewModel.selectedScale) ?? 0) },
                    set: { viewModel.selectedScale = ScaleType.allCases[Int($0)] }
                ), in: 0...Double(ScaleType.allCases.count - 1), step: 1)
                .accentColor(.purple)
            }
        }
    }
    
    @ViewBuilder
    func octaveControl(isSmall: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("OCT: \(viewModel.octaveShift)")
                .font(.caption)
                .bold()
                .foregroundColor(.gray)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            
            if isSmall {
                Picker("Octave", selection: $viewModel.octaveShift) {
                    ForEach(-2...2, id: \.self) { oct in
                        Text("\(oct)").tag(oct)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
            } else {
                Slider(value: Binding(
                    get: { Double(viewModel.octaveShift) },
                    set: { viewModel.octaveShift = Int($0) }
                ), in: -2...2, step: 1)
                .accentColor(.blue)
            }
        }
    }
    
    var latchToggle: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("LATCH")
                .font(.caption)
                .bold()
                .foregroundColor(.gray)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            
            Toggle("", isOn: $viewModel.isSustainMode)
                .labelsHidden()
                .toggleStyle(SwitchToggleStyle(tint: .blue))
        }
    }
    
    var autoToggle: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("AUTO")
                .font(.caption)
                .bold()
                .foregroundColor(.gray)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            
            Toggle("", isOn: $viewModel.isChordAutoPlay)
                .labelsHidden()
                .toggleStyle(SwitchToggleStyle(tint: .green))
        }
    }
    
    var chipStrumToggle: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("CHIP")
                .font(.caption)
                .bold()
                .foregroundColor(.gray)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            
            Toggle("", isOn: $viewModel.isChipStrum)
                .labelsHidden()
                .toggleStyle(SwitchToggleStyle(tint: .orange))
        }
    }
}
