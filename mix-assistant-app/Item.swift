//
//  Item.swift
//  mix-assistant-app
//
//  Created by Arturo Garza on 02/06/26.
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
