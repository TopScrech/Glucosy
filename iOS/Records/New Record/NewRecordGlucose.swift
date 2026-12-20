import ScrechKit

struct NewRecordGlucose: View {
    @Environment(HealthKit.self) private var vm
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: ValueStore
    
    @State private var date = Date()
    @State private var unitsString = ""
    @State private var mealTime: MealType = .unspecified
    @State private var errorMessage: String?
    @State private var isSaving = false
    @State private var showsError = false
    @FocusState private var isUnitsFieldFocused: Bool
    
    private let record: Glucose?
    
    init() {
        record = nil
    }
    
    init(editing record: Glucose) {
        self.record = record
        _date = State(initialValue: record.date)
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
                    Text("Blood Glucose")
                        .secondary()
                    
                    Spacer()
                    
                    TextField("", text: $unitsString)
                        .focused($isUnitsFieldFocused)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.decimalPad)
                    
                    Text(store.glucoseUnit.title)
                }
                
                Picker("Meal Time", selection: $mealTime) {
                    ForEach(MealType.allCases) {
                        Text($0.title)
                            .tag($0)
                    }
                }
                .secondary()
            }
        }
        .navigationTitle("Blood Glucose")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if let record, unitsString.isEmpty {
                unitsString = store.glucoseUnit
                    .displayValue(fromMilligramsPerDeciliter: record.value)
                    .formatted(.number.precision(.fractionLength(0...2)).grouping(.never))
            }
            
            await Task.yield()
            isUnitsFieldFocused = true
        }
        .alert("Could Not Edit Blood Glucose", isPresented: $showsError) {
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
            vm.writeGlucose(
                value: store.glucoseUnit.milligramsPerDeciliter(fromDisplayValue: units),
                date: date
            )
            dismiss()
            return
        }
        
        isSaving = true
        defer { isSaving = false }
        
        do {
            try await vm.updateGlucose(
                record,
                value: store.glucoseUnit.milligramsPerDeciliter(fromDisplayValue: units),
                date: date
            )
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            showsError = true
        }
    }
}

#Preview {
    NewRecordGlucose()
        .darkSchemePreferred()
        .environment(HealthKit())
        .environmentObject(ValueStore())
}
