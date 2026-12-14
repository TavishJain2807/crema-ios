import SwiftUI

struct BeansView: View {
    @EnvironmentObject private var store: CremaStore

    @State private var showArchived = false
    @State private var showAddSheet = false
    @State private var editingBean: Bean?
    @State private var deletingBean: Bean?

    private var visibleBeans: [Bean] {
        store.beans.filter { $0.archived == showArchived }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                CremaTheme.cream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Picker("Beans", selection: $showArchived) {
                            Text("Active (\(store.beans.filter { !$0.archived }.count))").tag(false)
                            Text("Archived (\(store.beans.filter { $0.archived }.count))").tag(true)
                        }
                        .pickerStyle(.segmented)

                        if visibleBeans.isEmpty {
                            CremaCard {
                                VStack(spacing: 10) {
                                    Image(systemName: "leaf")
                                        .font(.title2)
                                        .foregroundStyle(CremaTheme.muted)
                                    Text(showArchived ? "No archived bags" : "Your cellar is empty")
                                        .font(.headline)
                                        .foregroundStyle(CremaTheme.ink)
                                    Text(showArchived ? "Finished bags you archive live here." : "Add a coffee bag to track roast dates, origin, and remaining shots.")
                                        .font(.subheadline)
                                        .foregroundStyle(CremaTheme.muted)
                                        .multilineTextAlignment(.center)
                                    if !showArchived {
                                        Button {
                                            showAddSheet = true
                                        } label: {
                                            Label("Add bean", systemImage: "plus")
                                        }
                                        .buttonStyle(.borderedProminent)
                                        .tint(CremaTheme.copper)
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                            }
                        } else {
                            LazyVStack(spacing: 12) {
                                ForEach(visibleBeans) { bean in
                                    beanCard(bean)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 28)
                }
                .refreshable {
                    await store.refreshSilently()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Bean cellar")
                        .font(.system(size: 19, weight: .semibold, design: .serif))
                        .foregroundStyle(CremaTheme.ink)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(CremaTheme.copper)
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) {
                BeanEditorSheet()
            }
            .sheet(item: $editingBean) { bean in
                BeanEditorSheet(bean: bean)
            }
            .alert("Delete bean bag?", isPresented: Binding(
                get: { deletingBean != nil },
                set: { if !$0 { deletingBean = nil } }
            )) {
                Button("Cancel", role: .cancel) { deletingBean = nil }
                Button("Delete", role: .destructive) {
                    if let b = deletingBean {
                        Task {
                            try? await CremaAPIClient.shared.deleteBean(id: b.id)
                            await store.refreshSilently()
                            store.showToast("Bean deleted")
                        }
                    }
                    deletingBean = nil
                }
            } message: {
                Text("Shots logged with this bag stay in your history.")
            }
        }
    }

    private func beanCard(_ bean: Bean) -> some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(bean.name)
                            .font(.headline)
                            .foregroundStyle(CremaTheme.ink)
                        if !bean.roaster.isEmpty {
                            Text(bean.roaster)
                                .font(.subheadline)
                                .foregroundStyle(CremaTheme.muted)
                        }
                    }
                    Spacer()
                    Menu {
                        if !bean.archived {
                            Button {
                                store.openLog(prefill: LogPrefill(beanId: bean.id))
                            } label: {
                                Label("Log shot with this bean", systemImage: "cup.and.saucer")
                            }
                        }
                        Button {
                            editingBean = bean
                        } label: {
                            Label("Edit", systemImage: "pencil")
                        }
                        Button {
                            Task {
                                _ = try? await CremaAPIClient.shared.updateBean(id: bean.id, body: ["archived": !bean.archived])
                                await store.refreshSilently()
                                store.showToast(bean.archived ? "Bean restored" : "Bean archived")
                            }
                        } label: {
                            Label(bean.archived ? "Restore" : "Archive", systemImage: "archivebox")
                        }
                        Button(role: .destructive) {
                            deletingBean = bean
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.title3)
                            .foregroundStyle(CremaTheme.muted)
                    }
                }

                let tags = [
                    bean.origin,
                    bean.process,
                    bean.varietal,
                    bean.roastLevel.isEmpty ? "" : "\(bean.roastLevel.capitalized) roast",
                    bean.roastAgeBadge ?? "",
                ].filter { !$0.isEmpty }

                if !tags.isEmpty {
                    FlowTagLayout(spacing: 6) {
                        ForEach(tags, id: \.self) { t in
                            Text(t)
                                .font(.caption2.weight(.medium))
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(CremaTheme.cream)
                                .foregroundStyle(CremaTheme.inkSoft)
                                .clipShape(Capsule())
                        }
                    }
                }

                if let size = bean.bagSizeG, size > 0, let rem = bean.remainingG, let shotsLeft = bean.shotsLeft {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("\(Int(rem.rounded()))g of \(Int(size.rounded()))g remaining")
                                .font(.caption.weight(.medium))
                                .monospacedDigit()
                                .foregroundStyle(CremaTheme.inkSoft)
                            Spacer()
                            Text("~\(shotsLeft) shots left")
                                .font(.caption.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(shotsLeft <= 3 ? CremaTheme.warnAmber : CremaTheme.copper)
                        }
                        ProgressView(value: max(0, min(1, rem / size)))
                            .tint(rem / size < 0.2 ? CremaTheme.warnAmber : CremaTheme.copper)
                    }
                } else if let shots = bean.shotCount, shots > 0 {
                    Text("\(shots) shot\(shots == 1 ? "" : "s") pulled")
                        .font(.caption)
                        .foregroundStyle(CremaTheme.muted)
                }

                if !bean.notes.isEmpty {
                    Text(bean.notes)
                        .font(.caption)
                        .foregroundStyle(CremaTheme.muted)
                }

                if !bean.archived {
                    Button {
                        store.openLog(prefill: LogPrefill(beanId: bean.id))
                    } label: {
                        Label("Pull shot", systemImage: "cup.and.saucer")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .tint(CremaTheme.copper)
                }
            }
        }
    }
}

struct BeanEditorSheet: View {
    @EnvironmentObject private var store: CremaStore
    @Environment(\.dismiss) private var dismiss

    var bean: Bean? = nil
    var onCreated: ((Bean) -> Void)? = nil

    @State private var name = ""
    @State private var roaster = ""
    @State private var origin = ""
    @State private var process = ""
    @State private var varietal = ""
    @State private var roastLevel = ""
    @State private var hasRoastDate = false
    @State private var roastDate = Date()
    @State private var bagSizeText = ""
    @State private var notes = ""
    @State private var isSaving = false
    @State private var errorMsg = ""

    var body: some View {
        NavigationStack {
            Form {
                if !errorMsg.isEmpty {
                    Text(errorMsg).foregroundStyle(.red)
                }

                Section("Coffee") {
                    TextField("Name (e.g. Ratnagiri Estate)", text: $name)
                    TextField("Roaster", text: $roaster)
                    TextField("Origin", text: $origin)
                    TextField("Process (e.g. Washed, Natural)", text: $process)
                    TextField("Varietal (e.g. SL28, Bourbon)", text: $varietal)
                    Picker("Roast level", selection: $roastLevel) {
                        ForEach(CremaDomain.roastLevels, id: \.self) { level in
                            Text(level.isEmpty ? "Not set" : level.capitalized).tag(level)
                        }
                    }
                }

                Section("Bag & Roast") {
                    TextField("Bag size (g, e.g. 250)", text: $bagSizeText)
                        .keyboardType(.decimalPad)
                    Toggle("Track roast date", isOn: $hasRoastDate)
                    if hasRoastDate {
                        DatePicker("Roast date", selection: $roastDate, displayedComponents: .date)
                    }
                }

                Section("Notes") {
                    TextField("Tasting notes on the bag…", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle(bean == nil ? "New Bean" : "Edit Bean")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task { await save() }
                    }
                    .disabled(isSaving)
                }
            }
            .onAppear {
                if let bean {
                    name = bean.name
                    roaster = bean.roaster
                    origin = bean.origin
                    process = bean.process
                    varietal = bean.varietal
                    roastLevel = bean.roastLevel
                    if let sz = bean.bagSizeG {
                        bagSizeText = sz.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(sz))" : String(format: "%.1f", sz)
                    }
                    notes = bean.notes
                    if !bean.roastDate.isEmpty {
                        let df = DateFormatter()
                        df.dateFormat = "yyyy-MM-dd"
                        if let d = df.date(from: bean.roastDate) {
                            roastDate = d
                            hasRoastDate = true
                        }
                    }
                }
            }
        }
    }

    private func save() async {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorMsg = "Bean name is required."
            return
        }
        isSaving = true
        defer { isSaving = false }

        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        let payload: [String: Any] = [
            "name": trimmed,
            "roaster": roaster,
            "origin": origin,
            "process": process,
            "varietal": varietal,
            "roast_level": roastLevel,
            "roast_date": hasRoastDate ? df.string(from: roastDate) : "",
            "bag_size_g": Double(bagSizeText.replacingOccurrences(of: ",", with: ".")) ?? NSNull(),
            "notes": notes,
        ]

        do {
            let result: Bean
            if let bean {
                result = try await CremaAPIClient.shared.updateBean(id: bean.id, body: payload)
            } else {
                result = try await CremaAPIClient.shared.createBean(payload)
            }
            await store.refreshSilently()
            onCreated?(result)
            store.showToast(bean == nil ? "Bean added" : "Bean updated")
            dismiss()
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}
