import PhotosUI
import SwiftUI
import UIKit

struct LogShotView: View {
    @EnvironmentObject private var store: CremaStore
    @Environment(\.dismiss) private var dismiss

    var editingShot: Shot? = nil
    var onSaved: ((Shot) -> Void)? = nil

    @State private var isCafe = false
    @State private var method = "espresso"
    @State private var selectedBeanId: Int? = nil
    @State private var brewedAt = Date()
    @State private var favorite = false

    // Home recipe
    @State private var activeStyleId = ""
    @State private var doseText = ""
    @State private var yieldText = ""
    @State private var timeText = ""
    @State private var grindText = ""
    @State private var tempText = ""
    @State private var pressureText = ""
    @State private var preinfusionText = ""
    @State private var tdsText = ""
    @State private var eyText = ""

    // Milk
    @State private var milkType = ""
    @State private var milkVolumeText = ""
    @State private var showMilkForOtherMethod = false
    @FocusState private var keyboardFocused: Bool

    // Cafe fields
    @State private var cafeName = ""
    @State private var drinkName = ""

    // Tasting & Notes
    @State private var rating = 0
    @State private var acidity = 0
    @State private var bodyScore = 0
    @State private var sweetness = 0
    @State private var bitterness = 0
    @State private var aftertaste = 0
    @State private var selectedTags: Set<String> = []
    @State private var tastingNotes = ""
    @State private var notes = ""

    // Gear
    @State private var machine = ""
    @State private var grinder = ""
    @State private var basket = ""

    // Photo
    @State private var pickedPhotoItem: PhotosPickerItem?
    @State private var pickedImage: UIImage?
    @State private var showCamera = false
    @State private var removeExistingPhoto = false

    // Stopwatch timer
    @State private var targetSecondsText = "27"
    @State private var timerRunning = false
    @State private var timerStartedAt = Date()
    @State private var timerAccumulated: TimeInterval = 0

    // State
    @State private var showAdvanced = false
    @State private var isSaving = false
    @State private var formError = ""
    @State private var showAddBeanSheet = false
    @State private var showNFCWriter = false
    @State private var hasAppliedInitial = false

    private var doseVal: Double? { parseDecimal(doseText) }
    private var yieldVal: Double? { parseDecimal(yieldText) }
    private var timeVal: Double? { parseDecimal(timeText) }

    private func parseDecimal(_ raw: String) -> Double? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return Double(trimmed.replacingOccurrences(of: ",", with: "."))
    }

    private var showsMilkCard: Bool {
        CremaDomain.milkMethods.contains(method)
            || showMilkForOtherMethod
            || !milkType.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !milkVolumeText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var liveDialInNotes: [CremaDomain.DialInNote] {
        CremaDomain.dialInNotes(dose: doseVal, yield: yieldVal, time: timeVal, method: method, styleId: activeStyleId)
    }

    private var liveRatioString: String {
        guard let d = doseVal, let y = yieldVal, d > 0, y > 0 else { return "—" }
        let r = y / d
        return r >= 10 ? "1:\(Int(r.rounded()))" : String(format: "1:%.1f", r)
    }

    private var liveFlowString: String {
        guard let y = yieldVal, let t = timeVal, y > 0, t > 0 else { return "—" }
        return String(format: "%.1f g/s", y / t)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                CremaTheme.cream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if editingShot == nil {
                            Picker("Mode", selection: $isCafe) {
                                Text("Home Brew").tag(false)
                                Text("Café Visit").tag(true)
                            }
                            .pickerStyle(.segmented)
                        }

                        if !formError.isEmpty {
                            Text(formError)
                                .font(.subheadline)
                                .foregroundStyle(.red)
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.red.opacity(0.08))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }

                        if !isCafe {
                            brewTimerCard
                        } else {
                            cafeDetailsCard
                        }

                        methodAndBeanCard

                        if !isCafe {
                            recipeCard
                            dialInCoachCard
                        }

                        if showsMilkCard {
                            milkCard
                        } else {
                            addMilkButton
                        }

                        photoCard
                        ratingAndBalanceCard
                        tastingNotesCard

                        if !isCafe {
                            gearCard
                        }

                        saveButton
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 36)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(editingShot != nil ? "Edit entry" : (isCafe ? "Café visit" : "Log a shot"))
                        .font(.system(size: 19, weight: .semibold, design: .serif))
                        .foregroundStyle(CremaTheme.ink)
                }
                if editingShot != nil {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                } else {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            showNFCWriter = true
                        } label: {
                            Image(systemName: "wave.3.right.circle")
                                .foregroundStyle(CremaTheme.copper)
                        }
                        .accessibilityLabel("Program NFC tag")
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Reset") {
                            resetForm(prefill: LogPrefill())
                        }
                        .font(.subheadline)
                        .foregroundStyle(CremaTheme.muted)
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        keyboardFocused = false
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(CremaTheme.copper)
                }
            }
            .onAppear {
                if !hasAppliedInitial {
                    hasAppliedInitial = true
                    if let editingShot {
                        loadEditingShot(editingShot)
                    } else if let pre = store.pendingPrefill {
                        store.pendingPrefill = nil
                        applyPrefill(pre)
                    } else {
                        resetForm(prefill: LogPrefill())
                    }
                }
            }
            .onChange(of: store.pendingPrefill) { pre in
                guard editingShot == nil, let pre else { return }
                store.pendingPrefill = nil
                applyPrefill(pre)
            }
            .onChange(of: pickedPhotoItem) { item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let img = UIImage(data: data) {
                        self.pickedImage = img
                        self.removeExistingPhoto = false
                    }
                }
            }
            .sheet(isPresented: $showCamera) {
                CameraImagePicker { img in
                    self.pickedImage = img
                    self.removeExistingPhoto = false
                }
            }
            .sheet(isPresented: $showAddBeanSheet) {
                BeanEditorSheet { created in
                    self.selectedBeanId = created.id
                }
            }
            .sheet(isPresented: $showNFCWriter) {
                NFCWriterSheet()
            }
        }
    }

    // MARK: - Sections

    private var brewTimerCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Brew Timer")
                            .font(.headline)
                            .foregroundStyle(CremaTheme.ink)
                        Text("Tap start as the pump kicks in")
                            .font(.caption)
                            .foregroundStyle(CremaTheme.muted)
                    }
                    Spacer()
                    HStack(spacing: 4) {
                        Text("Target")
                            .font(.caption)
                            .foregroundStyle(CremaTheme.muted)
                        TextField("27", text: $targetSecondsText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 44)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(CremaTheme.cream)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        Text("s")
                            .font(.caption)
                            .foregroundStyle(CremaTheme.muted)
                    }
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(CremaDomain.espressoStyles) { style in
                            let selected = activeStyleId == style.id
                            Button {
                                applyStyle(style)
                            } label: {
                                Text(style.label)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(selected ? CremaTheme.copper : CremaTheme.cream)
                                    .foregroundStyle(selected ? .white : CremaTheme.ink)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }

                if let st = CremaDomain.style(id: activeStyleId) {
                    Text(st.recipeSubtitle)
                        .font(.caption)
                        .foregroundStyle(CremaTheme.muted)
                }

                TimelineView(.animation(minimumInterval: 0.05, paused: !timerRunning)) { ctx in
                    let elapsed = currentElapsed(at: ctx.date)
                    let target = Double(targetSecondsText) ?? 0
                    let over = target > 0 && elapsed > target
                    Text(formatTimer(elapsed))
                        .font(.system(size: 46, weight: .semibold, design: .serif))
                        .monospacedDigit()
                        .foregroundStyle(over ? CremaTheme.warnAmber : CremaTheme.ink)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 4)
                }

                HStack(spacing: 10) {
                    Button {
                        toggleTimer()
                    } label: {
                        Label(timerRunning ? "Stop" : "Start", systemImage: timerRunning ? "stop.fill" : "play.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(timerRunning ? Color.red.opacity(0.88) : CremaTheme.copper)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    Button {
                        timerRunning = false
                        timerAccumulated = 0
                    } label: {
                        Text("Reset")
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 18)
                            .padding(.vertical, 11)
                            .background(CremaTheme.creamDeep)
                            .foregroundStyle(CremaTheme.ink)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
        }
    }

    private var cafeDetailsCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Café details")
                    .font(.headline)
                    .foregroundStyle(CremaTheme.ink)
                inputField("Café / Roastery", placeholder: "e.g. Subko, Blue Tokai", text: $cafeName)
                inputField("Drink ordered", placeholder: "e.g. Cortado, Iced Pour-Over", text: $drinkName)
            }
        }
    }

    private var methodAndBeanCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("Brew Method")
                    .font(.headline)
                    .foregroundStyle(CremaTheme.ink)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(CremaDomain.methods, id: \.self) { m in
                            let on = method == m
                            Button {
                                method = m
                                if editingShot == nil && CremaDomain.milkMethods.contains(m)
                                    && milkType.isEmpty && milkVolumeText.isEmpty {
                                    let prefs = store.user?.preferences
                                    let previous = store.shots.first(where: { !$0.isCafe })
                                    milkType = prefs?.milkType ?? previous?.milkType ?? ""
                                    milkVolumeText = (prefs?.milkVolumeMl ?? previous?.milkVolumeMl).map(formatInput) ?? ""
                                }
                            } label: {
                                Text(m.capitalized)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(on ? CremaTheme.ink : CremaTheme.cream)
                                    .foregroundStyle(on ? CremaTheme.cream : CremaTheme.ink)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }

                if !isCafe {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Bean")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(CremaTheme.muted)
                            Spacer()
                            Button {
                                showAddBeanSheet = true
                            } label: {
                                Label("New bag", systemImage: "plus")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(CremaTheme.copper)
                            }
                        }

                        Menu {
                            Button("No bean selected") { selectedBeanId = nil }
                            ForEach(store.activeBeans) { bean in
                                Button {
                                    selectedBeanId = bean.id
                                } label: {
                                    Text(bean.roaster.isEmpty ? bean.name : "\(bean.name) · \(bean.roaster)")
                                }
                            }
                        } label: {
                            HStack {
                                Text(selectedBeanLabel)
                                    .foregroundStyle(selectedBeanId == nil ? CremaTheme.muted : CremaTheme.ink)
                                Spacer()
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.caption)
                                    .foregroundStyle(CremaTheme.muted)
                            }
                            .padding(12)
                            .background(CremaTheme.cream)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }

                        if let beanId = selectedBeanId, let best = store.bestShot(for: beanId) {
                            HStack(spacing: 8) {
                                Image(systemName: "sparkles")
                                    .foregroundStyle(CremaTheme.copper)
                                Text(bestHintText(best))
                                    .font(.caption)
                                    .foregroundStyle(CremaTheme.inkSoft)
                                Spacer()
                                Button("Apply") {
                                    applyBestShot(best)
                                }
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(CremaTheme.copper)
                            }
                            .padding(10)
                            .background(CremaTheme.copper.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    }
                }

                DatePicker("When", selection: $brewedAt)
                    .font(.subheadline)
                    .tint(CremaTheme.copper)

                Toggle(isOn: $favorite) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Favourite")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(CremaTheme.ink)
                        Text("Pin this cup for quick filtering")
                            .font(.caption)
                            .foregroundStyle(CremaTheme.muted)
                    }
                }
                .tint(CremaTheme.copper)
            }
        }
    }

    private var recipeCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Recipe")
                        .font(.headline)
                        .foregroundStyle(CremaTheme.ink)
                    Spacer()
                    Text("\(liveRatioString) · \(liveFlowString)")
                        .font(.caption.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(CremaTheme.copper)
                }

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    numericField("Dose (g)", placeholder: "18.0", text: $doseText)
                    numericField("Yield (g)", placeholder: "36.0", text: $yieldText)
                    numericField("Shot time (s)", placeholder: "28.0", text: $timeText)
                    inputField("Grind setting", placeholder: "e.g. 14.5", text: $grindText)
                }

                DisclosureGroup("Advanced metrics (temp, pressure, TDS)", isExpanded: $showAdvanced) {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        numericField("Temp (°C)", placeholder: "93", text: $tempText)
                        numericField("Pressure (bar)", placeholder: "9.0", text: $pressureText)
                        numericField("Pre-infusion (s)", placeholder: "4.0", text: $preinfusionText)
                        numericField("TDS (%)", placeholder: "8.5", text: $tdsText)
                        numericField("Extraction (%)", placeholder: "20.0", text: $eyText)
                    }
                    .padding(.top, 8)
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(CremaTheme.muted)
                .tint(CremaTheme.copper)
            }
        }
    }

    @ViewBuilder
    private var dialInCoachCard: some View {
        if !liveDialInNotes.isEmpty {
            CremaCard {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Label("Dial-in coach", systemImage: "wand.and.stars")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(CremaTheme.ink)
                        Spacer()
                        Button("Add to notes") {
                            let added = liveDialInNotes.map { "• \($0.text)" }.joined(separator: "\n")
                            notes = notes.isEmpty ? added : notes + "\n" + added
                            store.showToast("Coaching added to notes")
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(CremaTheme.copper)
                    }

                    ForEach(liveDialInNotes) { note in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: iconForDialNote(note.kind))
                                .font(.caption)
                                .foregroundStyle(colorForDialNote(note.kind))
                                .padding(.top, 2)
                            Text(note.text)
                                .font(.caption)
                                .foregroundStyle(CremaTheme.inkSoft)
                        }
                    }
                }
            }
        }
    }

    private var addMilkButton: some View {
        Button {
            showMilkForOtherMethod = true
            if editingShot == nil && milkType.isEmpty && milkVolumeText.isEmpty {
                let prefs = store.user?.preferences
                let previous = store.shots.first(where: { !$0.isCafe })
                milkType = prefs?.milkType ?? previous?.milkType ?? ""
                milkVolumeText = (prefs?.milkVolumeMl ?? previous?.milkVolumeMl).map(formatInput) ?? ""
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus.circle")
                    .foregroundStyle(CremaTheme.copper)
                Text("Add milk (type & volume)")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(CremaTheme.ink)
                Spacer()
            }
            .padding(14)
            .background(CremaTheme.paper)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(CremaTheme.line, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var milkCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Milk")
                        .font(.headline)
                        .foregroundStyle(CremaTheme.ink)
                    Spacer()
                    if !milkType.isEmpty || !milkVolumeText.isEmpty || showMilkForOtherMethod {
                        Button("Clear") {
                            milkType = ""
                            milkVolumeText = ""
                            showMilkForOtherMethod = false
                            keyboardFocused = false
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(CremaTheme.muted)
                    }
                }

                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Milk type")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(CremaTheme.muted)
                        Menu {
                            ForEach(CremaDomain.milkTypes, id: \.self) { m in
                                Button {
                                    milkType = m
                                } label: {
                                    if milkType == m {
                                        Label(m.isEmpty ? "Not specified" : m, systemImage: "checkmark")
                                    } else {
                                        Text(m.isEmpty ? "Not specified" : m)
                                    }
                                }
                            }
                        } label: {
                            HStack {
                                Text(milkType.isEmpty ? "Not specified" : milkType)
                                    .foregroundStyle(milkType.isEmpty ? CremaTheme.muted : CremaTheme.ink)
                                    .lineLimit(1)
                                Spacer(minLength: 4)
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.caption)
                                    .foregroundStyle(CremaTheme.muted)
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, minHeight: 42, alignment: .leading)
                            .background(CremaTheme.cream)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .contentShape(Rectangle())
                        }
                        .accessibilityIdentifier("milk_type_picker")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Volume (ml)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(CremaTheme.muted)
                        TextField("140", text: $milkVolumeText)
                            .keyboardType(.decimalPad)
                            .monospacedDigit()
                            .focused($keyboardFocused)
                            .padding(10)
                            .frame(maxWidth: .infinity, minHeight: 42, alignment: .leading)
                            .background(CremaTheme.cream)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .accessibilityIdentifier("milk_volume_field")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private var photoCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Photo")
                    .font(.headline)
                    .foregroundStyle(CremaTheme.ink)

                if let pickedImage {
                    ZStack(alignment: .topTrailing) {
                        Color.clear
                            .overlay(
                                Image(uiImage: pickedImage)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                            )
                            .frame(maxWidth: .infinity)
                            .frame(height: 190)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .allowsHitTesting(false)
                        Button {
                            self.pickedImage = nil
                            self.pickedPhotoItem = nil
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.white, .black.opacity(0.6))
                        }
                        .padding(8)
                    }
                } else if let existing = editingShot?.photo, !removeExistingPhoto {
                    ZStack(alignment: .topTrailing) {
                        CremaRemoteImage(relativePath: existing.url)
                            .frame(maxWidth: .infinity)
                            .frame(height: 190)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .allowsHitTesting(false)
                        Button {
                            self.removeExistingPhoto = true
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.white, .black.opacity(0.6))
                        }
                        .padding(8)
                    }
                } else {
                    HStack(spacing: 10) {
                        PhotosPicker(selection: $pickedPhotoItem, matching: .images) {
                            Label("Library", systemImage: "photo.on.rectangle")
                                .font(.subheadline.weight(.medium))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(CremaTheme.cream)
                                .foregroundStyle(CremaTheme.ink)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        Button {
                            showCamera = true
                        } label: {
                            Label("Camera", systemImage: "camera")
                                .font(.subheadline.weight(.medium))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(CremaTheme.cream)
                                .foregroundStyle(CremaTheme.ink)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
            }
        }
    }

    private var ratingAndBalanceCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Rating")
                        .font(.headline)
                        .foregroundStyle(CremaTheme.ink)
                    Spacer()
                    Text(rating > 0 ? "\(rating) of 5" : "Optional")
                        .font(.caption)
                        .foregroundStyle(CremaTheme.muted)
                }

                HStack(spacing: 12) {
                    ForEach(1...5, id: \.self) { star in
                        Button {
                            rating = (rating == star) ? 0 : star
                            store.hapticTap()
                        } label: {
                            Image(systemName: star <= rating ? "star.fill" : "star")
                                .font(.title2)
                                .foregroundStyle(star <= rating ? CremaTheme.copper : CremaTheme.muted.opacity(0.4))
                        }
                    }
                }

                Divider().overlay(CremaTheme.line)

                Text("Taste balance (0 to skip)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(CremaTheme.muted)

                tasteSlider("Acidity", value: $acidity)
                tasteSlider("Body", value: $bodyScore)
                tasteSlider("Sweetness", value: $sweetness)
                tasteSlider("Bitterness", value: $bitterness)
                tasteSlider("Aftertaste", value: $aftertaste)
            }
        }
    }

    private var tastingNotesCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Tasting notes & Flavour")
                    .font(.headline)
                    .foregroundStyle(CremaTheme.ink)

                FlowTagLayout(spacing: 8) {
                    ForEach(CremaDomain.flavorTags, id: \.self) { tag in
                        let on = selectedTags.contains(tag)
                        Button {
                            if on { selectedTags.remove(tag) } else { selectedTags.insert(tag) }
                        } label: {
                            Text(tag)
                                .font(.caption.weight(.medium))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .background(on ? CremaTheme.copper : CremaTheme.cream)
                                .foregroundStyle(on ? .white : CremaTheme.inkSoft)
                                .clipShape(Capsule())
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text("What did it taste like?")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(CremaTheme.muted)
                    TextField("Bright citrus up front, caramel as it cooled…", text: $tastingNotes, axis: .vertical)
                        .lineLimit(2...5)
                        .padding(11)
                        .background(CremaTheme.cream)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text("Dial-in notes / next time")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(CremaTheme.muted)
                    TextField("What worked, or what to adjust tomorrow", text: $notes, axis: .vertical)
                        .lineLimit(2...5)
                        .padding(11)
                        .background(CremaTheme.cream)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
        }
    }

    private var gearCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Gear")
                    .font(.headline)
                    .foregroundStyle(CremaTheme.ink)
                inputField("Machine", placeholder: "e.g. Gaggia Classic", text: $machine)
                HStack(spacing: 10) {
                    inputField("Grinder", placeholder: "e.g. Niche Zero", text: $grinder)
                    inputField("Basket", placeholder: "e.g. IMS 18g", text: $basket)
                }
            }
        }
    }

    private var saveButton: some View {
        Button {
            Task { await save() }
        } label: {
            HStack {
                if isSaving { ProgressView().tint(.white) }
                Text(editingShot != nil ? "Save changes" : "Save shot")
                    .font(.headline)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(CremaTheme.copper)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .disabled(isSaving)
    }

    // MARK: - Helper Views

    private func inputField(_ title: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(CremaTheme.muted)
            TextField(placeholder, text: text)
                .focused($keyboardFocused)
                .padding(10)
                .background(CremaTheme.cream)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }

    private func numericField(_ title: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(CremaTheme.muted)
            TextField(placeholder, text: text)
                .keyboardType(.decimalPad)
                .monospacedDigit()
                .focused($keyboardFocused)
                .padding(10)
                .background(CremaTheme.cream)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }

    private func tasteSlider(_ label: String, value: Binding<Int>) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(CremaTheme.inkSoft)
                .frame(width: 84, alignment: .leading)
            Slider(
                value: Binding(
                    get: { Double(value.wrappedValue) },
                    set: { value.wrappedValue = Int($0.rounded()) }
                ),
                in: 0...5,
                step: 1
            )
            .tint(CremaTheme.copper)
            Text(value.wrappedValue > 0 ? "\(value.wrappedValue)" : "—")
                .font(.caption.weight(.semibold))
                .monospacedDigit()
                .frame(width: 24, alignment: .trailing)
                .foregroundStyle(CremaTheme.muted)
        }
    }

    private var selectedBeanLabel: String {
        guard let id = selectedBeanId, let b = store.beans.first(where: { $0.id == id }) else {
            return "Select a bean bag"
        }
        return b.roaster.isEmpty ? b.name : "\(b.name) · \(b.roaster)"
    }

    private func bestHintText(_ s: Shot) -> String {
        var bits: [String] = ["Best:"]
        if let d = s.doseG, let y = s.yieldG {
            bits.append("\(Int(d.rounded()))→\(Int(y.rounded()))g")
        }
        if let t = s.timeS { bits.append("\(Int(t.rounded()))s") }
        if !s.grind.isEmpty { bits.append("grind \(s.grind)") }
        if let r = s.rating { bits.append("★\(r)") }
        return bits.joined(separator: " ")
    }

    private func iconForDialNote(_ kind: CremaDomain.DialInNote.Kind) -> String {
        switch kind {
        case .ok: return "checkmark.circle.fill"
        case .warn: return "exclamationmark.triangle.fill"
        case .tip: return "lightbulb.fill"
        }
    }

    private func colorForDialNote(_ kind: CremaDomain.DialInNote.Kind) -> Color {
        switch kind {
        case .ok: return CremaTheme.okGreen
        case .warn, .tip: return CremaTheme.warnAmber
        }
    }

    // MARK: - Timer Logic

    private func currentElapsed(at date: Date) -> TimeInterval {
        timerRunning ? timerAccumulated + max(0, date.timeIntervalSince(timerStartedAt)) : timerAccumulated
    }

    private func formatTimer(_ interval: TimeInterval) -> String {
        let mins = Int(interval) / 60
        let secs = interval - Double(mins * 60)
        return String(format: "%d:%04.1f", mins, secs)
    }

    private func startTimerIfNeeded() {
        guard !timerRunning else { return }
        timerStartedAt = Date()
        timerRunning = true
    }

    private func toggleTimer() {
        if timerRunning {
            let elapsed = timerAccumulated + max(0, Date().timeIntervalSince(timerStartedAt))
            timerAccumulated = elapsed
            timerRunning = false
            if elapsed >= 0.5 {
                timeText = String(format: "%.1f", elapsed)
                store.hapticTap()
            }
        } else {
            timerStartedAt = Date()
            timerRunning = true
            store.hapticTap()
        }
    }

    // MARK: - Form Loading & Saving

    private func applyStyle(_ style: CremaDomain.EspressoStyle) {
        activeStyleId = style.id
        targetSecondsText = "\(Int(style.time))"
        doseText = "\(Int(style.dose))"
        yieldText = "\(Int(style.yield))"
        store.hapticTap()
    }

    private func applyBestShot(_ shot: Shot) {
        if let d = shot.doseG { doseText = formatInput(d) }
        if let y = shot.yieldG { yieldText = formatInput(y) }
        if !shot.grind.isEmpty { grindText = shot.grind }
        if let t = shot.tempC { tempText = formatInput(t) }
        method = shot.method
        store.hapticTap()
        store.showToast("Applied best recipe")
    }

    private func formatInput(_ v: Double) -> String {
        v.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(v))" : String(format: "%.1f", v)
    }

    private func applyPrefill(_ pre: LogPrefill) {
        if let fromId = pre.fromShotId, let src = store.shots.first(where: { $0.id == fromId }) {
            resetForm(prefill: pre, sourceShot: src)
            return
        }
        resetForm(prefill: pre)
    }

    private func loadEditingShot(_ shot: Shot) {
        isCafe = shot.isCafe
        method = shot.method
        selectedBeanId = shot.beanId
        brewedAt = shot.brewedDate ?? Date()
        favorite = shot.favorite
        doseText = shot.doseG.map(formatInput) ?? ""
        yieldText = shot.yieldG.map(formatInput) ?? ""
        timeText = shot.timeS.map(formatInput) ?? ""
        grindText = shot.grind
        tempText = shot.tempC.map(formatInput) ?? ""
        pressureText = shot.pressureBar.map(formatInput) ?? ""
        preinfusionText = shot.preinfusionS.map(formatInput) ?? ""
        tdsText = shot.tds.map(formatInput) ?? ""
        eyText = shot.ey.map(formatInput) ?? ""
        milkType = shot.milkType
        milkVolumeText = shot.milkVolumeMl.map(formatInput) ?? ""
        showMilkForOtherMethod = !shot.milkType.isEmpty || shot.milkVolumeMl != nil
        cafeName = shot.cafeName
        drinkName = shot.drinkName
        rating = shot.rating ?? 0
        acidity = shot.acidity ?? 0
        bodyScore = shot.body ?? 0
        sweetness = shot.sweetness ?? 0
        bitterness = shot.bitterness ?? 0
        aftertaste = shot.aftertaste ?? 0
        selectedTags = Set(shot.flavorTags)
        tastingNotes = shot.tastingNotes
        notes = shot.notes
        machine = shot.machine
        grinder = shot.grinder
        basket = shot.basket
    }

    private func resetForm(prefill: LogPrefill, sourceShot: Shot? = nil) {
        let prefs = store.user?.preferences
        let previous = sourceShot ?? store.shots.first(where: { !$0.isCafe })
        let style = CremaDomain.style(id: prefill.styleId ?? prefs?.espressoStyle)

        isCafe = prefill.isCafe
        method = prefill.method ?? sourceShot?.method ?? "espresso"
        activeStyleId = style?.id ?? ""
        targetSecondsText = style != nil ? "\(Int(style!.time))" : "27"

        if let bid = prefill.beanId, store.activeBeans.contains(where: { $0.id == bid }) {
            selectedBeanId = bid
        } else if let prevId = previous?.beanId, store.activeBeans.contains(where: { $0.id == prevId }) {
            selectedBeanId = prevId
        } else {
            selectedBeanId = store.activeBeans.first?.id
        }

        let d = sourceShot?.doseG ?? prefs?.doseG ?? previous?.doseG ?? style?.dose
        let y = sourceShot?.yieldG ?? prefs?.yieldG ?? previous?.yieldG ?? style?.yield
        doseText = d.map(formatInput) ?? ""
        yieldText = y.map(formatInput) ?? ""
        timeText = ""
        grindText = sourceShot?.grind ?? previous?.grind ?? ""
        tempText = (sourceShot?.tempC ?? prefs?.tempC ?? previous?.tempC).map(formatInput) ?? ""
        pressureText = (sourceShot?.pressureBar ?? previous?.pressureBar).map(formatInput) ?? ""
        preinfusionText = (sourceShot?.preinfusionS ?? previous?.preinfusionS).map(formatInput) ?? ""
        tdsText = ""
        eyText = ""

        if CremaDomain.milkMethods.contains(method) || sourceShot != nil {
            milkType = sourceShot?.milkType ?? prefs?.milkType ?? previous?.milkType ?? ""
            milkVolumeText = (sourceShot?.milkVolumeMl ?? prefs?.milkVolumeMl ?? previous?.milkVolumeMl).map(formatInput) ?? ""
        } else {
            milkType = ""
            milkVolumeText = ""
        }
        showMilkForOtherMethod = false
        cafeName = ""
        drinkName = ""

        rating = 0
        acidity = 0
        bodyScore = 0
        sweetness = 0
        bitterness = 0
        aftertaste = 0
        selectedTags = sourceShot != nil ? Set(sourceShot!.flavorTags) : []
        tastingNotes = ""
        notes = ""

        machine = sourceShot?.machine ?? prefs?.machine ?? previous?.machine ?? ""
        grinder = sourceShot?.grinder ?? prefs?.grinder ?? previous?.grinder ?? ""
        basket = sourceShot?.basket ?? prefs?.basket ?? previous?.basket ?? ""

        brewedAt = Date()
        favorite = false
        pickedImage = nil
        pickedPhotoItem = nil
        removeExistingPhoto = false
        formError = ""

        timerRunning = false
        timerAccumulated = 0
        if prefill.autoStartTimer && !isCafe {
            startTimerIfNeeded()
        }
    }

    private func save() async {
        formError = ""
        isSaving = true
        defer { isSaving = false }

        var payload: [String: Any] = [
            "method": method,
            "is_cafe": isCafe,
            "favorite": favorite,
            "brewed_at": ISO8601DateFormatter.cremaBasic.string(from: brewedAt),
            "flavor_tags": Array(selectedTags).sorted(),
            "tasting_notes": tastingNotes,
            "notes": notes,
            "rating": rating > 0 ? rating : NSNull(),
            "acidity": acidity > 0 ? acidity : NSNull(),
            "body": bodyScore > 0 ? bodyScore : NSNull(),
            "sweetness": sweetness > 0 ? sweetness : NSNull(),
            "bitterness": bitterness > 0 ? bitterness : NSNull(),
            "aftertaste": aftertaste > 0 ? aftertaste : NSNull(),
        ]

        if editingShot == nil {
            payload["client_id"] = UUID().uuidString
        }

        if isCafe {
            payload["cafe_name"] = cafeName
            payload["drink_name"] = drinkName
            if showsMilkCard {
                payload["milk_type"] = milkType.trimmingCharacters(in: .whitespacesAndNewlines)
                payload["milk_volume_ml"] = parseDecimal(milkVolumeText) ?? NSNull()
            } else {
                payload["milk_type"] = ""
                payload["milk_volume_ml"] = NSNull()
            }
        } else {
            payload["bean_id"] = selectedBeanId ?? NSNull()
            payload["dose_g"] = doseVal ?? NSNull()
            payload["yield_g"] = yieldVal ?? NSNull()
            payload["time_s"] = timeVal ?? NSNull()
            payload["grind"] = grindText
            payload["temp_c"] = parseDecimal(tempText) ?? NSNull()
            payload["pressure_bar"] = parseDecimal(pressureText) ?? NSNull()
            payload["preinfusion_s"] = parseDecimal(preinfusionText) ?? NSNull()
            payload["tds"] = parseDecimal(tdsText) ?? NSNull()
            payload["ey"] = parseDecimal(eyText) ?? NSNull()
            payload["machine"] = machine
            payload["grinder"] = grinder
            payload["basket"] = basket
            if showsMilkCard {
                payload["milk_type"] = milkType.trimmingCharacters(in: .whitespacesAndNewlines)
                payload["milk_volume_ml"] = parseDecimal(milkVolumeText) ?? NSNull()
            } else {
                payload["milk_type"] = ""
                payload["milk_volume_ml"] = NSNull()
            }
        }

        do {
            var saved: Shot
            if let edit = editingShot {
                saved = try await CremaAPIClient.shared.updateShot(id: edit.id, body: payload)
                if removeExistingPhoto && pickedImage == nil {
                    try? await CremaAPIClient.shared.deleteShotPhoto(shotId: saved.id)
                }
            } else {
                saved = try await CremaAPIClient.shared.createShot(payload)
            }

            if let img = pickedImage {
                saved = try await CremaAPIClient.shared.uploadShotPhoto(shotId: saved.id, image: img)
            }

            store.hapticSuccess()
            await store.refreshSilently()
            if let onSaved {
                onSaved(saved)
            }
            if editingShot != nil {
                store.showToast("Shot updated")
                dismiss()
            } else {
                resetForm(prefill: LogPrefill())
                store.selectedTab = .history
                store.showToast("Shot logged")
            }
        } catch {
            formError = error.localizedDescription
        }
    }
}
