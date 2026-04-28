//
//  Item.swift
//  SmarTrack
//
//  Created by Nicolás Díaz Ulloa on 28/04/2026.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
