import Foundation
import SwiftData
import SwiftUI

@MainActor
final class DomainRepository {
    private let modelContext: ModelContext
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }
    
    // MARK: - Fetch Operations
    
    func fetchAll() throws -> [Domain] {
        let descriptor = FetchDescriptor<Domain>(
            sortBy: [SortDescriptor(\.sortOrder)]
        )
        return try modelContext.fetch(descriptor)
    }
    
    func fetchActive() throws -> [Domain] {
        let descriptor = FetchDescriptor<Domain>(
            predicate: #Predicate { $0.isActive == true },
            sortBy: [SortDescriptor(\.sortOrder)]
        )
        return try modelContext.fetch(descriptor)
    }
    
    func fetch(byType type: DomainType) throws -> [Domain] {
        let typeRaw = type.rawValue
        let descriptor = FetchDescriptor<Domain>(
            predicate: #Predicate { $0.typeRaw == typeRaw }
        )
        return try modelContext.fetch(descriptor)
    }
    
    func fetchOne(id: UUID) throws -> Domain? {
        let descriptor = FetchDescriptor<Domain>(
            predicate: #Predicate { $0.id == id }
        )
        return try modelContext.fetch(descriptor).first
    }
    
    // MARK: - Create Operations
    
    func create(
        name: String,
        type: DomainType,
        icon: String? = nil,
        successMetric: String = "",
        vision: Vision? = nil
    ) throws -> Domain {
        let allDomains = try fetchAll()
        let nextOrder = (allDomains.map(\.sortOrder).max() ?? -1) + 1
        
        let domain = Domain(
            name: name,
            type: type,
            icon: icon,
            successMetric: successMetric,
            sortOrder: nextOrder
        )
        domain.vision = vision
        
        modelContext.insert(domain)
        try modelContext.save()
        
        return domain
    }
    
    // MARK: - Update Operations
    
    func update(_ domain: Domain) throws {
        domain.updatedAt = Date()
        try modelContext.save()
    }
    
    func reorder(domains: [Domain]) throws {
        for (index, domain) in domains.enumerated() {
            domain.sortOrder = index
        }
        try modelContext.save()
    }
    
    // MARK: - Delete Operations
    
    func delete(_ domain: Domain) throws {
        modelContext.delete(domain)
        try modelContext.save()
    }
    
    // MARK: - Stats & Aggregates
    
    func calculateRadarChartData() throws -> [RadarDataPoint] {
        let domains = try fetchActive()
        return domains.map { domain in
            RadarDataPoint(
                label: domain.name,
                value: domain.progress,
                color: domain.type.accentColor
            )
        }
    }
}

struct RadarDataPoint: Identifiable {
    let id = UUID()
    let label: String
    let value: Double
    let color: Color
}

