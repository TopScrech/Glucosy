import ScrechKit
import HealthKit

struct WeightRecordCard: View {
    @Environment(HealthKit.self) private var vm
    @EnvironmentObject private var store: ValueStore
    
    private let record: Weight
    private let onEdit: () -> Void
    
    init(_ record: Weight, onEdit: @escaping () -> Void) {
        self.record = record
        self.onEdit = onEdit
    }
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "scalemass")
                .foregroundStyle(.blue)
                .title3()
            
            VStack(alignment: .leading) {
                HStack(spacing: 5) {
                    Text(Utils.formatTenths(record.value))
                        .title3(.semibold, design: .rounded)
                    
                    Text("kg")
                        .secondary()
                }
                
                if store.debugMode {
                    SourceName(record.source)
                }
            }
            
            Spacer()
            
            HStack(spacing: 4) {
                if store.debugMode {
                    SourceImage(record.sourceID)
                }
                
                Text(record.date, format: .dateTime.hour().minute())
                    .secondary()
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            if record.isEditable {
                Button("Delete", systemImage: "trash", role: .destructive) {
                    vm.deleteWeight(record)
                }
                .labelStyle(.iconOnly)
                
                Button("Edit", systemImage: "pencil") {
                    onEdit()
                }
                .labelStyle(.iconOnly)
                .tint(.blue)
            }
        }
        .contextMenu {
#if DEBUG
            Button {
                UIPasteboard.general.string = record.source
            } label: {
                Text("Copy Source")
                Text(record.source)
                Image(systemName: "doc.on.doc")
            }
#endif
            if record.isEditable {
                Section {
                    Button("Edit", systemImage: "pencil") {
                        onEdit()
                    }
                    
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        vm.deleteWeight(record)
                    }
                }
            }
        }
    }
}

#Preview {
    List {
        WeightRecordCard(
            Weight(
                value: 64,
                sample: .init(
                    type: .quantityType(forIdentifier: .bodyMass)!,
                    quantity: .init(unit: .gramUnit(with: .kilo), doubleValue: 64),
                    start: Date(),
                    end: Date()
                )
            )
        ) {}
    }
    .darkSchemePreferred()
    .environmentObject(ValueStore())
}
