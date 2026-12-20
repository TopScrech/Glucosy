import ScrechKit

struct LogWeightSheet: View {
    @Environment(HealthKit.self) private var vm
    @Environment(\.dismiss) private var dismiss
    
    @State private var date = Date()
    @State private var weightString = ""
    @State private var errorMessage: String?
    @State private var isSaving = false
    @State private var showsError = false
    @FocusState private var isWeightFieldFocused: Bool
    
    private let record: Weight?
    
    init() {
        record = nil
    }
    
    init(editing record: Weight) {
        self.record = record
        _date = State(initialValue: record.date)
        _weightString = State(initialValue: record.value.formatted(.number.grouping(.never)))
    }
    
    private var weight: Double? {
        Double(weightString.replacing(",", with: "."))
    }
    
    var body: some View {
        List {
            Section {
                DatePicker("Date", selection: $date, displayedComponents: .date)
                    .secondary()

                DatePicker("Time", selection: $date, displayedComponents: .hourAndMinute)
                    .secondary()

                HStack {
                    Text("Weight")
                        .secondary()
                    
                    Spacer()

                    TextField("", text: $weightString)
                        .focused($isWeightFieldFocused)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.decimalPad)

                    Text("KG")
                }
            }
        }
        .navigationTitle("Weight")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await Task.yield()
            isWeightFieldFocused = true
        }
        .alert("Could Not Edit Weight", isPresented: $showsError) {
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
                .disabled(weight == nil || isSaving)
            }
        }
    }
    
    private func saveRecord() async {
        guard let weight else { return }
        
        guard let record else {
            vm.writeWeight(value: weight, date: date)
            dismiss()
            return
        }
        
        isSaving = true
        defer { isSaving = false }
        
        do {
            try await vm.updateWeight(record, value: weight, date: date)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            showsError = true
        }
    }
}

#Preview {
    NavigationStack {
        LogWeightSheet()
    }
    .darkSchemePreferred()
    .environment(HealthKit())
}
