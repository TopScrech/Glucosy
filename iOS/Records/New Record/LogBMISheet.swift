import ScrechKit

struct LogBMISheet: View {
    @Environment(HealthKit.self) private var vm
    @Environment(\.dismiss) private var dismiss
    
    @State private var date = Date()
    @State private var bmiString = ""
    @State private var errorMessage: String?
    @State private var isSaving = false
    @State private var showsError = false
    @FocusState private var isBMIFieldFocused: Bool
    
    private let record: BMI?
    
    init() {
        record = nil
    }
    
    init(editing record: BMI) {
        self.record = record
        _date = State(initialValue: record.date)
        _bmiString = State(initialValue: record.value.formatted(.number.grouping(.never)))
    }
    
    private var bmi: Double? {
        Double(bmiString.replacing(",", with: "."))
    }
    
    var body: some View {
        List {
            Section {
                DatePicker("Date", selection: $date, displayedComponents: .date)
                    .secondary()
                
                DatePicker("Time", selection: $date, displayedComponents: .hourAndMinute)
                    .secondary()
                
                HStack {
                    Text("BMI")
                        .secondary()
                    
                    Spacer()
                    
                    TextField("", text: $bmiString)
                        .focused($isBMIFieldFocused)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.decimalPad)
                }
            }
        }
        .navigationTitle("BMI")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await Task.yield()
            isBMIFieldFocused = true
        }
        .alert("Could Not Edit BMI", isPresented: $showsError) {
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
                .disabled(bmi == nil || isSaving)
            }
        }
    }
    
    private func saveRecord() async {
        guard let bmi else { return }
        
        guard let record else {
            vm.writeBMI(value: bmi, date: date)
            dismiss()
            return
        }
        
        isSaving = true
        defer { isSaving = false }
        
        do {
            try await vm.updateBMI(record, value: bmi, date: date)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            showsError = true
        }
    }
}

#Preview {
    NavigationStack {
        LogBMISheet()
    }
    .darkSchemePreferred()
    .environment(HealthKit())
}
