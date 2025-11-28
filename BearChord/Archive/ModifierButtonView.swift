//
//  ModifierButtonView.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/26/25.
//

import SwiftUI

struct ModifierButtonView: View {
    let label: String
    let quality: ChordQuality
    let isActive: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            ZStack {
                // Button Body
                RoundedRectangle(cornerRadius: 8)
                    .fill(isActive ? Theme.accent.opacity(0.8) : Theme.chassisDark)
                    .shadow(color: isActive ? .clear : Theme.shadowDark, radius: isActive ? 0 : 2, x: 0, y: isActive ? 0 : 1)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.white.opacity(0.2), lineWidth: 1)
                    )
                    .scaleEffect(isActive ? 0.95 : 1.0)
                
                // Text
                Text(label)
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundColor(isActive ? .black : Theme.textDark)
            }
        }
        .buttonStyle(PlainButtonStyle())
        .frame(height: 40)
        .animation(.easeInOut(duration: 0.2), value: isActive)
    }
}
