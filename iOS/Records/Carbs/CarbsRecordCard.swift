import ScrechKit
import HealthKit

struct CarbsRecordCard: View {
    @Environment(HealthKit.self) private var vm
    @EnvironmentObject private var store: ValueStore
    
    private let record: Carbs
    private let onEdit: () -> Void
    
    init(_ record: Carbs, onEdit: @escaping () -> Void) {
        self.record = record
        self.onEdit = onEdit
    }
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "fork.knife")
                .foregroundStyle(record.color)
                .title3()
            
            VStack(alignment: .leading) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(record.value, format: .number.precision(.fractionLength(0)))
                        .title3(.semibold, design: .rounded)
                    
                    Text("g")
                        .caption()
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
                    vm.deleteCarbs(record)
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
                Text(String("Copy Source"))
                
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
                        vm.deleteCarbs(record)
                    }
                }
            }
        }
    }
}

#Preview {
    List {
        CarbsRecordCard(
            Carbs(
                value: 32,
                sample: .init(
                    type: .quantityType(forIdentifier: .dietaryCarbohydrates)!,
                    quantity: .init(unit: .gram(), doubleValue: 32),
                    start: Date(),
                    end: Date()
                )
            )
        ) {}
    }
    .darkSchemePreferred()
    .environmentObject(ValueStore())
}
