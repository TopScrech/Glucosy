import ScrechKit
import HealthKit

struct BMIRecordCard: View {
    @Environment(HealthKit.self) private var vm
    @EnvironmentObject private var store: ValueStore
    
    private let record: BMI
    private let onEdit: () -> Void
    
    init(_ record: BMI, onEdit: @escaping () -> Void) {
        self.record = record
        self.onEdit = onEdit
    }
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "figure")
                .foregroundStyle(.mint)
                .title3()
            
            VStack(alignment: .leading) {
                Text(Utils.formatTenths(record.value))
                    .title3(.semibold, design: .rounded)
                    .monospacedDigit()
                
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
                    vm.deleteBMI(record)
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
                        vm.deleteBMI(record)
                    }
                }
            }
        }
    }
}

#Preview {
    List {
        BMIRecordCard(
            BMI(
                value: 22.4,
                sample: .init(
                    type: .quantityType(forIdentifier: .bodyMassIndex)!,
                    quantity: .init(unit: .count(), doubleValue: 22.4),
                    start: Date(),
                    end: Date()
                )
            )
        ) {}
    }
    .darkSchemePreferred()
    .environmentObject(ValueStore())
}
