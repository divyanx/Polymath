import Foundation
import SwiftData

// Generic repository protocol for basic CRUD operations
protocol Repository {
    associatedtype Entity: PersistentModel
    
    func fetch(descriptor: FetchDescriptor<Entity>) throws -> [Entity]
    func fetchOne(id: UUID) throws -> Entity?
    func insert(_ entity: Entity) throws
    func delete(_ entity: Entity) throws
    func save() throws
}

