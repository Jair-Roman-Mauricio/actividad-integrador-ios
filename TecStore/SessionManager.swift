import Foundation
import CoreData

class SessionManager {
    static let shared = SessionManager()
    var currentUsername: String? = "Admin"
}

class AuditLogger {
    static let shared = AuditLogger()
    
    func log(action: String, details: String, username: String? = nil, context: NSManagedObjectContext) {
        context.perform {
            let logEntry = AuditLog(context: context)
            logEntry.id = UUID()
            logEntry.action = action
            logEntry.details = details
            logEntry.timestamp = Date()
            logEntry.username = username ?? SessionManager.shared.currentUsername ?? "Admin"
            
            do {
                try context.save()
                print("Audit log successfully saved: [\(action)] \(details)")
            } catch {
                print("Error saving audit log: \(error.localizedDescription)")
            }
        }
    }
}
