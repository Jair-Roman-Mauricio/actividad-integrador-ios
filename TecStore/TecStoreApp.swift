//
//  TecStoreApp.swift
//  TecStore
//
//  Created by Jair Dayan Roman Mauricio on 8/06/26.
//

import SwiftUI
import CoreData

@main
struct TecStoreApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
