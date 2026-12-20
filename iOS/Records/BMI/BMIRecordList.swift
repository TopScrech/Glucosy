import ScrechKit

struct BMIRecordList: View {
    @Environment(HealthKit.self) private var vm
    
    @State private var sheetNewEntry = false
    @State private var editingRecord: BMI?
    
    var body: some View {
        List {
            Section {
                BMIChart(vm.bmiRecords)
                    .listRowInsets(.init())
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }
            
            ForEach(vm.bmiDays) { day in
                Section(Utils.formattedDate(day.date)) {
                    ForEach(day.records) { record in
                        BMIRecordCard(record) {
                            editingRecord = record
                        }
                    }
                }
            }
        }
        .navigationTitle("BMI")
        .task {
            _ = try? await vm.reloadBMIRecords(fullHistory: true, ifStale: true)
        }
        .refreshable {
            _ = try? await vm.reloadBMIRecords(fullHistory: true)
        }
        .sheet(item: $editingRecord) { record in
            NavigationStack {
                LogBMISheet(editing: record)
            }
            .environment(vm)
            .presentationDetents([.medium])
        }
        .sheet($sheetNewEntry) {
            NewRecordSheet(.bmi)
        }
        .toolbar {
            SFButton("plus") {
                sheetNewEntry = true
            }
        }
    }
}

#Preview {
    NavigationStack {
        BMIRecordList()
    }
    .darkSchemePreferred()
    .environment(HealthKit())
}
