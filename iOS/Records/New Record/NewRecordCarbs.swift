import ScrechKit

struct NewRecordCarbs: View {
    @Environment(HealthKit.self) private var vm
    @Environment(\.dismiss) private var dismiss
    
    @State private var date = Date()
    @State private var unitsString = ""
    @State private var errorMessage: String?
    @State private var isSaving = false
    @State private var showsError = false
    @FocusState private var isUnitsFieldFocused: Bool
    
    private let record: Carbs?
    
    init() {
        record = nil
    }
    
    init(editing record: Carbs) {
        self.record = record
        _date = State(initialValue: record.date)
        _unitsString = State(initialValue: Self.initialUnitsString(for: record.value))
    }
    
    init(initialAmount: Double) {
        record = nil
        _unitsString = State(initialValue: Self.initialUnitsString(for: initialAmount))
    }
    
    private var units: Double? {
        Double(unitsString.replacing(",", with: "."))
    }
    
    var body: some View {
        List {
            Section {
                DatePicker("Date", selection: $date, displayedComponents: .date)
                    .secondary()
                
                DatePicker("Time", selection: $date, displayedComponents: .hourAndMinute)
                    .secondary()
                
                HStack {
                    Text("g")
                        .secondary()
                    
                    Spacer()
                    
                    TextField("", text: $unitsString)
                        .focused($isUnitsFieldFocused)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.decimalPad)
                }
            }
        }
        .navigationTitle("Carbohydrates")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await Task.yield()
            isUnitsFieldFocused = true
        }
        .alert("Could Not Edit Carbohydrates", isPresented: $showsError) {
            Button("OK") {
                errorMessage = nil
            }
        } message: {
            if let errorMessage {
                Text(errorMessage)
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(role: .destructive) {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                }
                .tint(.red)
            }
            
            ToolbarItem(placement: .topBarTrailing) {
                AsyncButton(action: saveRecord) {
                    Image(systemName: "checkmark")
                }
                .disabled(units == nil || isSaving)
            }
        }
    }
    
    private func saveRecord() async {
        guard let units else { return }
        
        guard let record else {
            vm.writeCarbs(value: units, date: date)
            dismiss()
            return
        }
        
        isSaving = true
        defer { isSaving = false }
        
        do {
            try await vm.updateCarbs(record, value: units, date: date)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            showsError = true
        }
    }
    
    private static func initialUnitsString(for amount: Double) -> String {
        return amount.formatted(.number.grouping(.never))
    }
}

#Preview {
    NewRecordCarbs()
        .darkSchemePreferred()
        .environment(HealthKit())
}
