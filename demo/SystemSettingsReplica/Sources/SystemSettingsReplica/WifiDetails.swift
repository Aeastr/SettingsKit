import SwiftUI

struct WifiDetailsSheet: View {
    @Bindable var model: ReplicaModel
    let name: String
    @State private var tab = "Network"
    @State private var draft: [String: String] = [:]
    @State private var dns = ["192.0.2.1"]
    @State private var domains: [String] = []
    @State private var forget = false
    private let tabs = ["Network", "TCP/IP", "DNS", "WINS", "802.1X", "Proxies", "Hardware"]
    var body: some View {
        VStack(spacing: 0) {
            NavigationSplitView {
                List(selection: $tab) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(name).fontWeight(.semibold)
                        Label(model.connectedNetwork == name ? "Connected" : "Not Connected", systemImage: "circle.fill").font(.caption).foregroundStyle(model.connectedNetwork == name ? .green : .secondary)
                    }.padding(.vertical, 6).tag("Network")
                    ForEach(Array(tabs.dropFirst()), id: \.self) { Text($0).tag($0) }
                }.listStyle(.sidebar)
                    .navigationSplitViewColumnWidth(min: 180, ideal: 200, max: 220)
                    .toolbar(removing: .sidebarToggle)
            } detail: {
                Form {
                    switch tab {
                    case "Network":
                        Section {
                            Toggle("Automatically join this network", isOn: bool("auto", initial: true)).toggleStyle(.switch).controlSize(.mini)
                            Picker("Private Wi-Fi address", selection: string("private", initial: "Fixed")) { ForEach(["Off", "Fixed", "Rotating"], id: \.self) { Text($0).tag($0) } }
                            LabeledContent("Wi-Fi address", value: "02:00:00:00:00:10")
                        }
                        Section {
                            Toggle("Low Data Mode", isOn: bool("low-data")).toggleStyle(.switch).controlSize(.mini)
                            Picker("Wi-Fi 6E mode", selection: string("6e", initial: "Automatic")) { Text("Automatic").tag("Automatic"); Text("Off").tag("Off") }
                            Toggle("Limit IP address tracking", isOn: bool("tracking", initial: true)).toggleStyle(.switch).controlSize(.mini)
                        }
                        Section { LabeledContent("IP address", value: "192.0.2.10"); LabeledContent("Router", value: "192.0.2.1") }
                    case "TCP/IP":
                        Section {
                            Picker("Configure IPv4", selection: string("ipv4", initial: "Using DHCP")) { ForEach(["Using DHCP", "Using DHCP with manual address", "Manually", "Off"], id: \.self) { Text($0).tag($0) } }
                            if draft["ipv4"] == "Manually" { TextField("IP address", text: string("ip", initial: "192.0.2.10")); TextField("Subnet mask", text: string("subnet", initial: "255.255.255.0")); TextField("Router", text: string("router", initial: "192.0.2.1")) }
                            else { LabeledContent("IP address", value: "192.0.2.10"); LabeledContent("Subnet mask", value: "255.255.255.0"); LabeledContent("Router", value: "192.0.2.1") }
                        }
                        Section { Button("Renew DHCP Lease") { draft["renewed"] = "true" }; TextField("DHCP client ID (if required)", text: string("dhcp")) }
                        Section { Picker("Configure IPv6", selection: string("ipv6", initial: "Automatically")) { ForEach(["Automatically", "Manually", "Link-local only"], id: \.self) { Text($0).tag($0) } }; LabeledContent("Router", value: "2001:db8::1") }
                    case "DNS":
                        Section("DNS Servers") { ForEach(dns.indices, id: \.self) { i in TextField("DNS server", text: $dns[i]) }; HStack { Button { dns.append("") } label: { Image(systemName: "plus") }; Button { if !dns.isEmpty { dns.removeLast() } } label: { Image(systemName: "minus") }.disabled(dns.isEmpty) } }
                        Section("Search Domains") { ForEach(domains.indices, id: \.self) { i in TextField("Search domain", text: $domains[i]) }; HStack { Button { domains.append("") } label: { Image(systemName: "plus") }; Button { if !domains.isEmpty { domains.removeLast() } } label: { Image(systemName: "minus") }.disabled(domains.isEmpty) } }
                    case "WINS":
                        Section { TextField("NetBIOS name", text: string("netbios", initial: "ALEX-MAC")); TextField("Workgroup", text: string("workgroup", initial: "WORKGROUP")) }
                        Section("WINS Servers") { TextField("Server", text: string("wins")) }
                    case "802.1X":
                        Text("Use a configuration profile to add an 802.1X profile to your system. Contact your system administrator for more information.").foregroundStyle(.secondary)
                    case "Proxies":
                        Section { ForEach(["Auto proxy discovery", "Automatic proxy configuration", "Web proxy (HTTP)", "Secure web proxy (HTTPS)", "SOCKS proxy", "Exclude simple hostnames"], id: \.self) { label in
                            Toggle(label, isOn: bool(label)).toggleStyle(.switch).controlSize(.mini)
                            if draft[label] == "true" && label != "Auto proxy discovery" && label != "Exclude simple hostnames" { TextField("Server", text: string(label + "/server")); TextField("Port", text: string(label + "/port")) }
                        } }
                        Section { TextField("Bypass proxy settings for these hosts & domains", text: string("bypass", initial: "*.local,169.254/16")) }
                    default:
                        Section {
                            LabeledContent("MAC address", value: "02:00:00:00:00:10")
                            Picker("Configure", selection: string("hardware", initial: "Automatically")) { Text("Automatically").tag("Automatically"); Text("Manually").tag("Manually") }
                            Picker("MTU", selection: string("mtu", initial: "Standard (1500)")) { Text("Standard (1500)").tag("Standard (1500)"); Text("Custom").tag("Custom") }.disabled((draft["hardware"] ?? "Automatically") == "Automatically")
                        }
                    }
                }.formStyle(.grouped)
                    .toggleStyle(.switch)
                    .controlSize(.regular)
                    .buttonStyle(.bordered)
                    .frame(maxWidth: .infinity)
            }
            .toolbar(removing: .sidebarToggle)
            Divider()
            HStack {
                Button("Forget This Network…") { forget = true }
                Spacer()
                Button("Cancel") { model.sheet = nil }.keyboardShortcut(.cancelAction)
                Button("OK") { save(); model.sheet = nil }.keyboardShortcut(.defaultAction)
            }.buttonStyle(.bordered).controlSize(.regular).padding(16)
        }
        .frame(width: 680, height: 500)
        .onAppear {
            let prefix = "wifi/" + name + "/"
            draft = Dictionary(uniqueKeysWithValues: model.values.filter { $0.key.hasPrefix(prefix) }.map { (String($0.key.dropFirst(prefix.count)), $0.value) })
            dns = (draft["dns"] ?? "192.0.2.1").components(separatedBy: ",").filter { !$0.isEmpty }
            domains = (draft["domains"] ?? "").components(separatedBy: ",").filter { !$0.isEmpty }
        }
        .confirmationDialog("Forget “\(name)”?", isPresented: $forget) {
            Button("Forget", role: .destructive) {
                model.joinedNetworks.removeAll { $0 == name }
                if model.connectedNetwork == name { model.connectedNetwork = "" }
                model.sheet = nil
            }
        } message: { Text("Your Mac will no longer automatically join this network.") }
    }
    private func string(_ key: String, initial: String = "") -> Binding<String> { Binding(get: { draft[key] ?? initial }, set: { draft[key] = $0 }) }
    private func bool(_ key: String, initial: Bool = false) -> Binding<Bool> { Binding(get: { draft[key].map { $0 == "true" } ?? initial }, set: { draft[key] = String($0) }) }
    private func save() {
        draft["dns"] = dns.joined(separator: ","); draft["domains"] = domains.joined(separator: ",")
        for (key, value) in draft { model.values["wifi/" + name + "/" + key] = value }
    }
}
