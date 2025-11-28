//
//  Theme.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/26/25.
//

import SwiftUI

struct Theme {
    // Chassis Colors
    static let chassis = Color(red: 0.85, green: 0.85, blue: 0.87) // Silver/Aluminum
    static let chassisDark = Color(red: 0.75, green: 0.75, blue: 0.77)
    
    // Button Colors
    static let buttonCream = Color(red: 0.96, green: 0.96, blue: 0.86) // Cream/Beige
    static let buttonCreamDark = Color(red: 0.90, green: 0.90, blue: 0.80)
    
    // Accents
    static let textDark = Color(red: 0.2, green: 0.2, blue: 0.2)
    static let strumPlate = Color(red: 0.15, green: 0.15, blue: 0.18) // Dark Gray
    static let ledOn = Color(red: 1.0, green: 0.3, blue: 0.3) // Red LED
    static let accent = Color(red: 0.2, green: 0.8, blue: 0.2) // Retro Green Display
    
    // Shadows
    static let shadowLight = Color.white.opacity(0.8)
    static let shadowDark = Color.black.opacity(0.2)
}
