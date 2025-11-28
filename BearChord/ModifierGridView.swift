//
//  ModifierGridView.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/26/25.
//

import SwiftUI

struct ModifierGridView: View {
    @ObservedObject var viewModel: BearChordViewModel
    
    // 3x3 Grid Layout
    let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]
    
    // Modifiers in order
    let modifiers: [ChordQuality] = [
        .major, .minor, .dominant7,
        .major7, .minor7, .diminished,
        .augmented, .sus2, .sus4
    ]
    
    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(modifiers) { quality in
                Button(action: {
                    viewModel.toggleModifier(quality)
                }) {
                    Text(quality.rawValue)
                        .font(.system(.body, design: .monospaced))
                        .fontWeight(.bold)
                        .foregroundColor(viewModel.activeModifier == quality ? .white : .black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 60)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(viewModel.activeModifier == quality ? Color.blue : Color.white)
                                .shadow(color: Color.black.opacity(0.1), radius: 2, x: 0, y: 2)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.black.opacity(0.2), lineWidth: 1)
                        )
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(12)
    }
}
