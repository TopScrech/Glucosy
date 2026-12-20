import ScrechKit

struct NewRecordInsulin: View {
    @Environment(HealthKit.self) private var vm
    @Environment(\.dismiss) private var dismiss
    
    @State private var date = Date()
    @State private var errorMessage: String?
    @State private var isAdding = false
    @State private var showsError = false
    @State private var unitsString = ""
    @State private var purpose: InsulinType
    @FocusState private var isUnitsFieldFocused: Bool
    
    private let record: Insulin?
    
    init(insulinType: InsulinType = .bolus, initialAmount: Double? = nil) {
        record = nil
        _purpose = State(initialValue: insulinType)
        if let initialAmount {
            _unitsString = State(initialValue: initialAmount.formatted(.number.grouping(.never)))
        }
    }
    
    init(editing record: Insulin) {
        self.record = record
        _date = State(initialValue: record.date)
        _purpose = State(initialValue: record.type)
        _unitsString = State(initialValue: record.value.formatted(.number.grouping(.never)))
    }
    
    private var errorTitle: LocalizedStringKey {
        record == nil ? "Could Not Add Insulin" : "Could Not Edit Insulin"
    }
    
    private var units: Double? {
        Double(unitsString.replacing(",", with: "."))
    }
    
    var body: some View {
        List {
            Section {
                DatePicker("Date", selection: $date)
                    .secondary()
                
                HStack {
                    Text("Units of Insulin")
                        .secondary()
                    
                    Spacer()
                    
                    TextField("", text: $unitsString)
                        .focused($isUnitsFieldFocused)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.decimalPad)
                }
                
                VStack(alignment: .leading) {
                    Text("Purpose")
                    
                    Picker("Purpose", selection: $purpose) {
                        ForEach(InsulinType.allCases) {
                            Text($0.title)
                                .tag($0)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                .secondary()
            } footer: {
                Text("Basal insulin refers to the insulin used to regulate blood glucose between meals including during sleep. Bolus insulin refers to the insulin used to regulate blood glucose at meals and or to acutely address high blood glucose")
            }
        }
        .navigationTitle("Insulin Delivery")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await Task.yield()
            isUnitsFieldFocused = true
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
                .disabled(units == nil || isAdding)
            }
        }
        .alert(errorTitle, isPresented: $showsError) {
            Button("OK") {
                errorMessage = nil
                isAdding = false
            }
        } message: {
            if let errorMessage {
                Text(errorMessage)
            }
        }
    }
    
    private func saveRecord() async {
        guard let units else { return }
        
        do {
            isAdding = true
            if let record {
                try await vm.updateInsulin(record, value: units, type: purpose, date: date)
            } else {
                _ = try await vm.writeInsulin(value: units, type: purpose, date: date)
            }
            
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            showsError = true
            isAdding = false
        }
    }
}

#Preview {
    NavigationStack {
        NewRecordInsulin()
    }
    .darkSchemePreferred()
    .environment(HealthKit())
}
