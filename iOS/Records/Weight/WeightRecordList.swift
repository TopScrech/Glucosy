import ScrechKit

struct WeightRecordList: View {
    @Environment(HealthKit.self) private var vm
    
    @State private var sheetNewEntry = false
    @State private var editingRecord: Weight?
    
    var body: some View {
        List {
            Section {
                WeightChart(vm.weightRecords)
                    .listRowInsets(.init())
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }
            
            ForEach(vm.weightDays) { day in
                Section(Utils.formattedDate(day.date)) {
                    ForEach(day.records) { record in
                        WeightRecordCard(record) {
                            editingRecord = record
                        }
                    }
                }
            }
        }
        .navigationTitle("Weight")
        .task {
            _ = try? await vm.reloadWeightRecords(fullHistory: true, ifStale: true)
        }
        .refreshable {
            _ = try? await vm.reloadWeightRecords(fullHistory: true)
        }
        .sheet(item: $editingRecord) { record in
            NavigationStack {
                LogWeightSheet(editing: record)
            }
            .environment(vm)
            .presentationDetents([.medium])
        }
        .sheet($sheetNewEntry) {
            NewRecordSheet(.weight)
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
        WeightRecordList()
    }
    .darkSchemePreferred()
    .environment(HealthKit())
}
