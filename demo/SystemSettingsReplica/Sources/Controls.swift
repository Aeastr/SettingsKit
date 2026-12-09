import SwiftUI

struct ReplicaControl: View {
    @Bindable var model: ReplicaModel
    let page: ReplicaPage
    let row: ReplicaRow
    @State private var confirming = false
    private var text: String { row.label }
    private var value: String { model.values[row.id] ?? row.value }

    var body: some View {
        Group {
            switch row.kind {
            case "toggle":
                Toggle(text, isOn: model.toggleBinding(row.id, fallback: row.initial)).toggleStyle(.switch).controlSize(.mini)
                    .disabled(dependencyDisabled)
            case "picker":
                Picker(text, selection: model.textBinding(row.id, fallback: row.options.first ?? row.value)) {
                    ForEach(pickerOptions, id: \.self) { Text($0).tag($0) }
                }.disabled(dependencyDisabled)
            case "slider":
                HStack { Text(text); Spacer(); Slider(value: model.numberBinding(row.id, fallback: Double(row.value).map { $0 > 1 ? $0 / 8 : $0 } ?? 0.5), in: 0...1).frame(width: 190) }
            case "field":
                TextField(text, text: model.textBinding(row.id, fallback: row.value)).textFieldStyle(.roundedBorder)
            case "radio":
                HStack {
                    Image(systemName: (model.values[page.id + "/radio"] ?? (row.initial ? row.id : "")) == row.id ? "largecircle.fill.circle" : "circle").foregroundStyle(model.accent)
                    Button(text) { model.values[page.id + "/radio"] = row.id }.buttonStyle(.plain)
                    Spacer()
                }
            case "text":
                if !isRepeatedIntroduction {
                    HStack(alignment: .top) { Text(text).foregroundStyle(.secondary); if !row.value.isEmpty && row.value != text { Spacer(); Text(row.value).foregroundStyle(.secondary) } }.font(text.count > 140 ? .caption : .body)
                }
            default:
                Button(action: activate) {
                    HStack(spacing: 12) {
                        if page.id == "general" || page.id == "accessibility" {
                            ReplicaIcon(symbol: destinationSymbol, title: text, color: iconColor(text), size: 23)
                        }
                        Text(text)
                        Spacer(minLength: 8)
                        if !value.isEmpty { Text(value).foregroundStyle(.secondary).lineLimit(1) }
                        Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)).foregroundStyle(.tertiary)
                    }.contentShape(Rectangle())
                }.buttonStyle(.plain)
            }
        }
        .accessibilityIdentifier(row.id)
        .confirmationDialog("\(text)?", isPresented: $confirming) {
            Button(text) { model.values[row.id] = "Completed"; model.message = "\(text.replacingOccurrences(of: "…", with: "")) completed for this demo." }
            Button("Cancel", role: .cancel) {}
        }
    }
    private var isRepeatedIntroduction: Bool {
        page.parent.isEmpty && ["general", "accessibility", "notifications", "screen-time", "siri", "spotlight"].contains(page.id) && (text.hasPrefix(page.title + " ") || text.hasPrefix("ID:"))
    }
    private var destinationSymbol: String {
        if let target = model.pages.first(where: { $0.id == row.destination }) { return target.symbol }
        switch text { case "About": return "laptopcomputer"; case "Storage": return "internaldrive.fill"; case "Software Update": return "gear.badge"; default: return "gearshape" }
    }
    private var pickerOptions: [String] {
        let lower = text.lowercased()
        if lower.contains("inactive") || lower.contains("after inactivity") { return Array(Set([row.value] + ["For 1 minute", "For 2 minutes", "For 5 minutes", "For 10 minutes", "For 30 minutes", "Never"])).sorted() }
        if lower.contains("password after") { return ["Immediately", "After 5 seconds", "After 1 minute", "After 5 minutes", "After 15 minutes", "After 1 hour", "After 4 hours", "After 8 hours"] }
        if lower.contains("position") { return ["Bottom", "Left", "Right"] }
        if lower.contains("animation") { return ["Genie Effect", "Scale Effect"] }
        if lower.contains("secondary click") { return ["Click with Two Fingers", "Click in Bottom Right Corner", "Click in Bottom Left Corner", "Off"] }
        if lower.contains("previews") { return ["When Unlocked", "Always", "Never"] }
        if lower.contains("paper size") { return ["US Letter", "A4", "A5", "Legal"] }
        return row.options.isEmpty ? [row.value.isEmpty ? "Automatic" : row.value] : row.options
    }
    private var dependencyDisabled: Bool {
        let rows = page.sections.flatMap(\.rows)
        if page.title == "Notifications" && !page.parent.isEmpty,
           let allow = rows.first(where: { $0.kind == "toggle" }), allow.id != row.id { return !model.bool(allow.id, fallback: allow.initial) }
        if text == "Show recent apps in Stage Manager", let toggle = rows.first(where: { $0.kind == "toggle" && $0.label.contains("Stage Manager arranges") }) { return !model.bool(toggle.id, fallback: toggle.initial) }
        if text.contains("Microphone source"), let toggle = rows.first(where: { $0.kind == "toggle" && $0.label.contains("Dictation") }) { return !model.bool(toggle.id, fallback: toggle.initial) }
        return false
    }
    private func activate() {
        if !row.destination.isEmpty { model.open(row.destination); return }
        let lower = text.lowercased()
        if lower.contains("erase") || lower.contains("reset") || lower.contains("delete") || lower.contains("sign out") || lower.contains("remove") { confirming = true; return }
        if lower.contains("software update") { model.open("general-software-update"); return }
        if page.id == "notifications" {
            model.sheet = ReplicaPage(id: "notifications/" + text, title: text, parent: "Notifications", symbol: "bell.badge.fill", sections: [ReplicaSection(title: "", rows: ["Allow Notifications", "Play sound for notification", "Badge application icon", "Show in Notification Center", "Show on Lock Screen"].enumerated().map { i, label in ReplicaRow(id: "notifications/" + text + "/" + label, kind: "toggle", label: label, value: "", enabled: true, initial: i == 0, options: [], destination: "") })]); return
        }
        if page.id == "focus" {
            model.sheet = ReplicaPage(id: "focus/" + text, title: text, parent: "Focus", symbol: "moon.fill", sections: [ReplicaSection(title: "", rows: ["Enable " + text, "Share Focus Status", "Allow Time Sensitive Notifications"].map { label in ReplicaRow(id: "focus/" + text + "/" + label, kind: "toggle", label: label, value: "", enabled: true, initial: false, options: [], destination: "") })]); return
        }
        if text == "Add User…" || text == "Add Group…" || text.contains("Add Card") || text == "Debit or Credit Card" || text.contains("Add Account") {
            model.sheet = ReplicaPage(id: row.id + "/add", title: text, parent: "", symbol: "plus.circle", sections: [ReplicaSection(title: "Details", rows: [ReplicaRow(id: row.id + "/name", kind: "field", label: text.contains("Card") ? "Cardholder name" : "Name", value: "", enabled: true, initial: false, options: [], destination: ""), ReplicaRow(id: row.id + "/email", kind: "field", label: "Email", value: "", enabled: true, initial: false, options: [], destination: "")])]); return
        }
        model.sheet = makeOptionsPage(text.replacingOccurrences(of: "…", with: ""))
    }
}

struct WifiPane: View {
    @Bindable var model: ReplicaModel
    @State private var otherNetwork = ""
    @State private var showOther = false

    var body: some View {
        Group {
            Section {
                HStack(alignment: .top, spacing: 11) {
                    ReplicaIcon(symbol: "wifi", title: "Wi-Fi", size: 26).padding(.top, 3)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Wi-Fi").fontWeight(.semibold)
                        (Text("Set up Wi-Fi to wirelessly connect your Mac to the internet. Turn on Wi-Fi, then choose a network to join. ").foregroundStyle(.secondary)
                         + Text("Learn More…").foregroundStyle(.blue))
                            .font(.system(size: 12))
                    }
                    Toggle("Wi-Fi", isOn: Binding(get: { model.wifi }, set: { model.wifi = $0 }))
                        .labelsHidden().toggleStyle(.switch).controlSize(.mini)
                }
                if model.online {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(model.connectedNetwork)
                            HStack(spacing: 6) {
                                Circle().fill(.green).frame(width: 9, height: 9)
                                Text("Connected").foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Image(systemName: "lock.fill").font(.system(size: 13)).foregroundStyle(.secondary)
                        Image(systemName: "wifi").font(.system(size: 14)).padding(.horizontal, 8)
                        Button("Details…") { details(model.connectedNetwork) }
                    }
                }
            }
            if model.wifi {
                Section("Personal Hotspots") {
                    network("Alex’s iPhone", hotspot: true)
                }
                if !model.joinedNetworks.isEmpty {
                    Section(model.joinedNetworks.count == 1 ? "Known Network" : "Known Networks") {
                        ForEach(model.joinedNetworks, id: \.self) { name in
                            network(name, known: true)
                        }
                    }
                }
                Section {
                    ForEach(["Guest Network", "Coffee Shop", "Office Network", "Studio", "Library Wi-Fi", "Workshop", "Guest Upstairs"].filter { !model.joinedNetworks.contains($0) }, id: \.self) { name in
                        network(name)
                    }
                } header: {
                    Text("Other Networks")
                } footer: {
                    HStack {
                        Spacer()
                        Button("Other…") { showOther = true }
                    }
                    .font(.body)
                    .controlSize(.regular)
                    .padding(.trailing, -10)
                    .padding(.bottom, -35)
                }
                Section {
                    VStack(alignment: .leading, spacing: 0) {
                        Picker("Ask to join networks", selection: model.textBinding("ask-networks", fallback: "Notify")) {
                            ForEach(["Off", "Notify", "Ask"], id: \.self) { Text($0).tag($0) }
                        }
                        Text("Known networks will be joined automatically. If no known networks are available, you will be notified of available networks.")
                            .font(.system(size: 12)).foregroundStyle(.secondary)
                            .frame(maxWidth: 400, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        Picker("Ask to join hotspots", selection: model.textBinding("ask-hotspots", fallback: "Ask To Join")) {
                            ForEach(["Never", "Ask To Join", "Automatic"], id: \.self) { Text($0).tag($0) }
                        }
                        Text("Allow this Mac to automatically discover nearby personal hotspots when no Wi-Fi network is available.")
                            .font(.system(size: 12)).foregroundStyle(.secondary)
                            .frame(maxWidth: 360, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } footer: {
                    actions
                }
            } else {
                Section {
                    Text("Wi-Fi is off.").foregroundStyle(.secondary)
                } footer: {
                    actions
                }
            }
        }
        .sheet(isPresented: $showOther) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Find and join a Wi-Fi network").font(.headline)
                TextField("Network name", text: $otherNetwork).textFieldStyle(.roundedBorder)
                HStack {
                    Spacer()
                    Button("Cancel") { showOther = false }
                    Button("Join") { showOther = false; model.pendingNetwork = otherNetwork }
                        .disabled(otherNetwork.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }.controlSize(.regular).padding(24).frame(width: 360)
        }
    }

    private var actions: some View {
        HStack(spacing: 10) {
            Spacer()
            Button("Advanced…") {
                model.sheet = ReplicaPage(id: "wifi-advanced", title: "Wi-Fi", parent: "", symbol: "wifi", sections: [
                    ReplicaSection(title: "Advanced", rows: [
                        ReplicaRow(id: "wifi-admin", kind: "toggle", label: "Require administrator authorization to turn Wi-Fi on or off", value: "", enabled: true, initial: false, options: [], destination: ""),
                        ReplicaRow(id: "wifi-remember", kind: "toggle", label: "Remember networks this computer has joined", value: "", enabled: true, initial: true, options: [], destination: "")
                    ])
                ])
            }
            HelpLink { model.message = "Choose a Wi-Fi network to connect. Use Details to change its network settings." }
        }
        .font(.body)
        .controlSize(.regular)
        .padding(.trailing, -10)
        .padding(.top, 10)
    }

    private func network(_ name: String, hotspot: Bool = false, known: Bool = false) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark")
                .frame(width: 20).opacity(model.connectedNetwork == name ? 1 : 0)
            Button {
                if known || hotspot || name == "Guest Network" { model.connect(name) }
                else { model.pendingNetwork = name }
            } label: {
                HStack { Text(name); Spacer() }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            if name != "Guest Network" {
                Image(systemName: "lock.fill")
                    .font(.system(size: 13)).foregroundStyle(.secondary).frame(width: 14)
                    .offset(x: 4.5)
            }
            Image(systemName: hotspot ? "personalhotspot" : "wifi")
                .font(.system(size: 14)).foregroundStyle(.secondary).frame(width: 20)
                .offset(x: 0.5)
            if !hotspot {
                Menu {
                    Button("Connect") {
                        if known || name == "Guest Network" { model.connect(name) }
                        else { model.pendingNetwork = name }
                    }
                    Button("Details…") { details(name) }
                    if known {
                        Button("Forget This Network", role: .destructive) {
                            model.joinedNetworks.removeAll { $0 == name }
                            if model.connectedNetwork == name { model.connectedNetwork = "" }
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .resizable().aspectRatio(contentMode: .fit).frame(width: 16, height: 16)
                }
                .menuStyle(.borderlessButton).menuIndicator(.hidden)
                .controlSize(.regular).imageScale(.large).fixedSize()
                .scaleEffect(1.27).offset(x: -1.25).frame(width: 18).tint(.secondary)
            }
        }
    }
    private func details(_ name: String) {
        model.sheet = ReplicaPage(id: "wifi/" + name, title: name, parent: "", symbol: "wifi", sections: [
            ReplicaSection(title: model.connectedNetwork == name ? "Connected" : "Not Connected", rows: [
                ReplicaRow(id: "wifi/" + name + "/auto", kind: "toggle", label: "Automatically join this network", value: "", enabled: true, initial: true, options: [], destination: ""),
                ReplicaRow(id: "wifi/" + name + "/private", kind: "picker", label: "Private Wi-Fi address", value: "Fixed", enabled: true, initial: false, options: ["Off", "Fixed", "Rotating"], destination: ""),
                ReplicaRow(id: "wifi/" + name + "/tracking", kind: "toggle", label: "Limit IP address tracking", value: "", enabled: true, initial: true, options: [], destination: "")]),
            ReplicaSection(title: "TCP/IP", rows: [ReplicaRow(id: "ip", kind: "text", label: "IP Address", value: "192.0.2.10", enabled: true, initial: false, options: [], destination: ""), ReplicaRow(id: "router", kind: "text", label: "Router", value: "192.0.2.1", enabled: true, initial: false, options: [], destination: "")])])
    }
}
