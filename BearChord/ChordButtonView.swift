//
//  ChordButtonView.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/26/25.
//

import SwiftUI

struct ChordButtonView: View {
    let chord: Chord
    let isSelected: Bool
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // Key Body
            RoundedRectangle(cornerRadius: 4)
                .fill(isSelected ? Color.blue : Color.white)
                .shadow(color: Color.black.opacity(0.2), radius: 2, x: 0, y: 1)
            
            // Label
            VStack(spacing: 2) {
                Text(chord.root.rawValue)
                    .font(.system(size: 20, weight: .bold, design: .monospaced))
                    .foregroundColor(isSelected ? .white : .black)
                
                Text(chord.quality.rawValue)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(isSelected ? .white.opacity(0.8) : .gray)
            }
            .padding(.bottom, 8)
        }
        .frame(maxHeight: .infinity) // Adapt to container height
    }
}
