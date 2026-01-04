import SwiftUI
import SwiftData

struct DomainDetailView: View {
    let domain: Domain
    
    var body: some View {
        Text("Domain: \(domain.name)")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppColors.background)
    }
}

#Preview {
    DomainDetailView(domain: Domain.previews[0])
        .modelContainer(for: Domain.self, inMemory: true)
}

