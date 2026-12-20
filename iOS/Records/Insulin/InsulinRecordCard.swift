import ScrechKit
import HealthKit

struct InsulinRecordCard: View {
    @Environment(HealthKit.self) private var vm
    @EnvironmentObject private var store: ValueStore
    
    private let record: Insulin
    private let onEdit: () -> Void
    
    init(_ record: Insulin, onEdit: @escaping () -> Void) {
        self.record = record
        self.onEdit = onEdit
    }
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: record.icon)
                .foregroundStyle(record.color)
                .title3()
            
            VStack(alignment: .leading) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        Text(Utils.formatNumber(record.value))
                            .title3(.semibold, design: .rounded)
                            .monospacedDigit()
                        
                        Text("U")
                            .caption()
                            .secondary()
                    }
                    
                    Text(record.type.title)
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
                    vm.deleteInsulin(record)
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
                        vm.deleteInsulin(record)
                    }
                }
            }
        }
    }
}

#Preview {
    List {
        InsulinRecordCard(
            Insulin(
                value: 16,
                type: .basal,
                sample: .init(
                    type: .quantityType(forIdentifier: .insulinDelivery)!,
                    quantity: .init(unit: .internationalUnit(), doubleValue: 5),
                    start: Date(),
                    end: Date()
                )
            )
        ) {}
    }
    .darkSchemePreferred()
    .environmentObject(ValueStore())
}
