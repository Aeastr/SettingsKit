import SwiftUI

struct ReplicaPageView: View {
    @Bindable var model: ReplicaModel
    let page: ReplicaPage

    var body: some View {
        Form {
            switch page.id {
            case "wi-fi": WifiPane(model: model)
            case "general-applecare-warranty": AppleCarePane(model: model)
            case "network": network
            case "bluetooth": bluetooth
            case "appearance": appearance
            case "displays": displays
            case "sound": sound
            case "battery": battery
            case "vpn": vpn
            case "icloud": cloud
            case "wallpaper": wallpaper
            default: catalog
            }
            if !["wi-fi", "general-applecare-warranty"].contains(page.id) {
                Section {} footer: {
                    HStack {
                        Spacer()
                        HelpLink { model.message = "Explore the settings in this demo. Changes are saved locally. Use Reset Demo Settings from the app menu to start again." }
                    }
                    .controlSize(.regular)
                }
            }
        }
        .formStyle(.grouped)
        .contentMargins(.top, -8, for: .scrollContent)
        .controlSize(.regular)
        .buttonStyle(.bordered)
    }

    private var catalog: some View {
        Group {
            if ["General", "Accessibility", "Notifications", "Screen Time", "Siri", "Spotlight"].contains(page.title), page.parent.isEmpty {
                introduction
            }
            if page.id == "apple-account" {
                VStack(spacing: 8) { Image(systemName: "person.crop.circle.fill").font(.system(size: 72)).foregroundStyle(.gray); Text("Alex Morgan").font(.title.bold()); Text("alex@example.com").foregroundStyle(.secondary) }.frame(maxWidth: .infinity).padding(.vertical, 20)
            }
            ForEach(Array(page.sections.enumerated()), id: \.offset) { _, section in
                Section {
                    ForEach(section.rows) { row in
                        ReplicaControl(model: model, page: page, row: row)
                    }
                } header: {
                    if !section.title.isEmpty { Text(section.title) }
                }
            }
        }
    }

    private var introduction: some View {
        Section {
            VStack(spacing: 10) {
                ReplicaIcon(symbol: page.symbol, title: page.title, color: iconColor(page.title), size: 48)
                Text(page.title).font(.system(size: 22, weight: .bold))
                Text(summary).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }.frame(maxWidth: .infinity).padding(.vertical, 25)
        }
    }
    private var summary: String {
        switch page.title {
        case "General": "Manage your overall setup and preferences for Mac, such as software updates, device language, AirDrop, and more."
        case "Accessibility": "Personalize Mac in ways that work best for you with accessibility features for vision, hearing, motor, speech, and cognition."
        case "Notifications": "Customize when and how notifications appear, if they play a sound, and which apps can send them."
        case "Screen Time": "Adults can set parental controls for a child's device, including app limits, content and web access, and approval requests."
        case "Siri": "Siri is an intelligent assistant that helps you find information and get things done."
        default: "Spotlight helps you quickly find things on your computer and shows suggestions from the Internet."
        }
    }

    private var network: some View {
        Group {
            Section {
                navigationRow("Wi-Fi", symbol: "wifi", subtitle: model.online ? "Connected" : model.wifi ? "Not Connected" : "Off", active: model.online) { model.open("wi-fi") }
            }
            Section { Toggle("Firewall", isOn: model.toggleBinding("firewall")).toggleStyle(.switch).controlSize(.mini) }
            Section("Other Services") {
                navigationRow("USB 10/100/1000 LAN", symbol: "network", subtitle: "Not connected") { showService("USB 10/100/1000 LAN") }
                                navigationRow("Thunderbolt Bridge", symbol: "bolt.fill", subtitle: "Not connected") { showService("Thunderbolt Bridge") }
                                navigationRow("iPhone USB", symbol: "cable.connector", subtitle: "Not connected") { showService("iPhone USB") }
            }
        }
    }

    private var bluetooth: some View {
        Group {
            Section {
                HStack(alignment: .top, spacing: 10) {
                    ReplicaIcon(symbol: "antenna.radiowaves.left.and.right", size: 26)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Bluetooth").fontWeight(.semibold)
                        Text("Connect to accessories you can use for activities such as streaming music, typing, and gaming. ").foregroundStyle(.secondary) + Text("Learn more…").foregroundStyle(.blue)
                    }
                    Toggle("Bluetooth", isOn: Binding(get: { model.bluetooth }, set: { model.bluetooth = $0 })).labelsHidden().toggleStyle(.switch).controlSize(.mini)
                }
                Text(model.bluetooth ? "This Mac is discoverable as “Alex’s MacBook Air” while Bluetooth Settings is open." : "Bluetooth is off.").font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 12)
            }
            if model.bluetooth {
                Section("My Devices") {
                    ForEach(["Alex’s AirPods Pro", "Magic Mouse", "Wireless Controller"], id: \.self) { device in
                        HStack(spacing: 12) {
                            Image(systemName: device.contains("AirPods") ? "airpodspro" : device.contains("Mouse") ? "computermouse" : "gamecontroller").font(.system(size: 22)).frame(width: 30)
                            VStack(alignment: .leading, spacing: 3) { Text(device); Text(model.bluetoothConnections.contains(device) ? "Connected" : "Not Connected").foregroundStyle(.secondary) }
                            Spacer()
                            Button(model.bluetoothConnections.contains(device) ? "Disconnect" : "Connect") {
                                if model.bluetoothConnections.contains(device) { model.bluetoothConnections.remove(device) } else { model.bluetoothConnections.insert(device) }
                            }
                        }
                        
                    }
                }
                Section("Nearby Devices") { navigationRow("Wireless Headphones", symbol: "headphones", subtitle: model.bluetoothConnections.contains("Wireless Headphones") ? "Connected" : "Not Connected") { model.bluetoothConnections.insert("Wireless Headphones") } }
            }
        }
    }

    private var appearance: some View {
        Group {
            Section {
                HStack(alignment: .top) {
                    Text("Appearance").padding(.top, 14)
                    Spacer()
                    HStack(spacing: 12) {
                        ForEach(["Light", "Dark", "Auto"], id: \.self) { style in
                            Button { model.appearance = style } label: {
                                VStack(spacing: 5) {
                                    ZStack(alignment: .bottom) {
                                        RoundedRectangle(cornerRadius: 5).fill(LinearGradient(colors: [.blue.opacity(0.6), .cyan.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                        HStack(spacing: 0) { Rectangle().fill(style == "Dark" ? Color(white: 0.2) : Color(white: 0.9)).frame(width: 17); Rectangle().fill(style == "Light" ? .white : Color(white: 0.15)) }.frame(height: 28).padding(5)
                                    }.frame(width: 65, height: 44).overlay(RoundedRectangle(cornerRadius: 6).stroke(model.appearance == style ? model.accent : .clear, lineWidth: 3))
                                    Text(style).font(.caption)
                                }
                            }.buttonStyle(.plain)
                        }
                    }
                }
                                HStack { Text("Liquid Glass"); Spacer(); Image(systemName: "rectangle.on.rectangle"); Slider(value: model.numberBinding("glass"), in: 0...1).frame(width: 180); Image(systemName: "rectangle.fill") }
            }
            Section("Theme") {
                HStack { Text("Color"); Spacer(); ForEach(["Multicolor", "Blue", "Purple", "Pink", "Red", "Orange", "Yellow", "Green", "Graphite"], id: \.self) { name in
                    Button { model.values["accent"] = name } label: { Circle().fill(accentColor(name)).frame(width: 17, height: 17).overlay(Circle().strokeBorder(.white.opacity(model.values["accent"] == name ? 1 : 0), lineWidth: 2)) }.buttonStyle(.plain).accessibilityLabel(name)
                } }
                                picker("Text highlight color", key: "highlight", options: ["Automatic", "Blue", "Purple", "Pink", "Red", "Orange", "Yellow", "Green", "Graphite"])
            }
            Section {
                picker("Icon & widget style", key: "widget-style", options: ["Default", "Dark", "Clear", "Tinted"])
                picker("Folder color", key: "folder-color", options: ["Automatic", "Blue", "Purple", "Pink", "Green"])
            }
            Section("Windows") {
                picker("Sidebar icon size", key: "sidebar-size", options: ["Medium", "Small", "Large"])
                Toggle("Tint window background with wallpaper color", isOn: model.toggleBinding("window-tint", fallback: true)).toggleStyle(.switch).controlSize(.mini)
            }
            Section {
                picker("Show scroll bars", key: "scrollbars", options: ["Automatically based on mouse or trackpad", "When scrolling", "Always"])
                picker("Click in the scroll bar to", key: "scroll-click", options: ["Jump to the next page", "Jump to the spot that’s clicked"])
            }
            HStack { Spacer(); Button("More in Accessibility Settings…") { model.open("accessibility-display") } }
        }
    }

    private var displays: some View {
        Group {
            VStack(spacing: 10) { Image(systemName: "laptopcomputer").font(.system(size: 86)).foregroundStyle(.gray); Text("Built-in Display").fontWeight(.semibold) }.frame(maxWidth: .infinity).padding(20)
            Section {
                HStack { ForEach(["Larger Text", "Default", "More Space"], id: \.self) { size in
                    Button { model.values["resolution"] = size } label: { VStack { Text("Aa").font(.system(size: size == "Larger Text" ? 28 : size == "Default" ? 22 : 15)).frame(width: 90, height: 55).background(.quaternary, in: RoundedRectangle(cornerRadius: 6)); Text(size).font(.caption) }.foregroundStyle((model.values["resolution"] ?? "Default") == size ? model.accent : .primary) }.buttonStyle(.plain)
                } }.frame(maxWidth: .infinity)
                Toggle("Show all resolutions", isOn: model.toggleBinding("all-resolutions")).toggleStyle(.switch).controlSize(.mini)
            }
            Section {
                slider("Brightness", key: "brightness", symbol: "sun.max.fill")
                Toggle("Automatically adjust brightness", isOn: model.toggleBinding("auto-brightness", fallback: true)).toggleStyle(.switch).controlSize(.mini)
                Toggle("True Tone", isOn: model.toggleBinding("true-tone", fallback: true)).toggleStyle(.switch).controlSize(.mini)
            }
            Section { picker("Color profile", key: "color-profile", options: ["Color LCD", "sRGB IEC61966-2.1", "Display P3"]) }
            HStack { Button("Advanced…") { showService("Display Options") }; Spacer(); Button("Night Shift…") { showService("Night Shift") } }
        }
    }

    private var sound: some View {
        Group {
            Section("Sound Effects") {
                picker("Alert sound", key: "alert-sound", options: ["Boop", "Breeze", "Bubble", "Crystal", "Funky", "Glass", "Hero", "Jump", "Ping", "Pop"])
                picker("Play sound effects through", key: "sound-device", options: ["MacBook Air Speakers", "Headphones"])
                slider("Alert volume", key: "alert-volume", symbol: "speaker.wave.3.fill")
                Toggle("Play sound on startup", isOn: model.toggleBinding("startup-sound", fallback: true)).toggleStyle(.switch).controlSize(.mini)
                Toggle("Play user interface sound effects", isOn: model.toggleBinding("ui-sounds", fallback: true)).toggleStyle(.switch).controlSize(.mini)
                Toggle("Play feedback when volume is changed", isOn: model.toggleBinding("volume-feedback", fallback: true)).toggleStyle(.switch).controlSize(.mini)
            }
            Section("Output & Input") {
                Picker("Output & Input", selection: model.textBinding("audio-tab", fallback: "Output")) { Text("Output").tag("Output"); Text("Input").tag("Input") }.pickerStyle(.segmented).labelsHidden()
                ForEach((model.values["audio-tab"] ?? "Output") == "Output" ? ["MacBook Air Speakers", "Headphones"] : ["MacBook Air Microphone"], id: \.self) { device in
                    Button { model.values["audio-device"] = device } label: { HStack { Text(device); Spacer(); Text(device.contains("MacBook") ? "Built-in" : "Bluetooth").foregroundStyle(.secondary); if (model.values["audio-device"] ?? "MacBook Air Speakers") == device { Image(systemName: "checkmark").foregroundStyle(model.accent) } } }.buttonStyle(.plain)
                }
            }
            Section {
                slider((model.values["audio-tab"] ?? "Output") == "Output" ? "Output volume" : "Input volume", key: "volume", symbol: model.bool("mute") ? "speaker.slash.fill" : "speaker.wave.3.fill")
                Toggle("Mute", isOn: model.toggleBinding("mute"))
                slider("Balance", key: "balance", symbol: "speaker.wave.2")
            }
        }
    }

    private var battery: some View {
        Group {
            Section { picker("Low Power Mode", key: "low-power", options: ["Never", "Always", "Only on Battery", "Only on Power Adapter"]) }
            Section { navigationRow("Battery Health", symbol: "battery.100", subtitle: "Normal") { model.message = "Battery Condition: Normal\nMaximum Capacity: 100%" }; navigationRow("Charging", symbol: "bolt.fill", subtitle: "Fully Charged") { showService("Charging") } }
            Section {
                Picker("Usage History", selection: model.textBinding("battery-period", fallback: "Last 24 Hours")) { Text("Last 24 Hours").tag("Last 24 Hours"); Text("Last 10 Days").tag("Last 10 Days") }.pickerStyle(.segmented)
                Text("Fully Charged Today, 9:00 AM").font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                batteryChart(title: "Battery Level", green: true)
                batteryChart(title: "Screen On Usage", green: false)
            }
            HStack { Spacer(); Button("Options…") { showService("Battery Options") } }
        }
    }
    private func batteryChart(title: String, green: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).fontWeight(.semibold)
            HStack(alignment: .bottom, spacing: 3) { ForEach(0..<24) { i in Rectangle().fill(green ? .green : .blue).frame(height: green ? CGFloat(50 + (i * 7) % 42) : CGFloat(8 + (i * 13) % 55)) } }.frame(height: 105).overlay(alignment: .bottom) { Rectangle().fill(.secondary.opacity(0.3)).frame(height: 0.5) }
            HStack { Text("12 AM"); Spacer(); Text("6 AM"); Spacer(); Text("12 PM"); Spacer(); Text("6 PM") }.font(.caption2).foregroundStyle(.secondary)
        }.padding(.vertical, 15)
    }

    private var vpn: some View {
        Section {
            HStack { VStack(alignment: .leading, spacing: 3) { Text("Example VPN"); Text(model.bool("vpn") && model.online ? "Connected" : "Disconnected").foregroundStyle(.secondary) }; Spacer(); Toggle("Example VPN", isOn: model.toggleBinding("vpn")).labelsHidden().toggleStyle(.switch).controlSize(.mini).disabled(!model.online) }
            if !model.online { Text("Connect to a network to use VPN.").foregroundStyle(.secondary) }
        }
    }
    private var cloud: some View {
        Group {
            VStack(spacing: 8) { Image(systemName: "icloud.fill").font(.system(size: 60)).foregroundStyle(.blue.gradient); Text("iCloud+").font(.title.bold()); Text("Alex Morgan").foregroundStyle(.secondary) }.frame(maxWidth: .infinity).padding(.vertical, 18)
            Section {
                HStack { Text("Storage: 124.5 GB of 200 GB Used"); Spacer(); Button("Manage…") { showService("iCloud Storage") } }
                GeometryReader { g in HStack(spacing: 2) { Color.orange.frame(width: g.size.width * 0.30); Color.yellow.frame(width: g.size.width * 0.15); Color.blue.frame(width: g.size.width * 0.17); Color.gray.opacity(0.2) } }.frame(height: 14).clipShape(Capsule()).padding(.bottom, 14)
            }
            Section("Saved to iCloud") { ForEach(["Photos", "Drive", "Passwords", "Notes", "Messages", "Mail"], id: \.self) { item in Toggle(item, isOn: model.toggleBinding("icloud/" + item, fallback: true)).toggleStyle(.switch).controlSize(.mini);  } }
            Section { Toggle("Private Relay", isOn: model.toggleBinding("private-relay")).toggleStyle(.switch).controlSize(.mini); Toggle("Data Access on iCloud.com", isOn: model.toggleBinding("icloud-web", fallback: true)).toggleStyle(.switch).controlSize(.mini) }
        }
    }
    private var wallpaper: some View {
        Group {
            RoundedRectangle(cornerRadius: 10).fill(wallpaperGradient(model.values["wallpaper"] ?? "Tahoe")).frame(height: 190).overlay(alignment: .bottomLeading) { Text(model.values["wallpaper"] ?? "Tahoe").font(.title2.bold()).foregroundStyle(.white).padding(16) }
            Section { picker("Wallpaper", key: "wallpaper", options: ["Tahoe", "Sequoia", "Sonoma", "Monterey"]); Toggle("Show on all Spaces", isOn: model.toggleBinding("wallpaper-spaces", fallback: true)).toggleStyle(.switch).controlSize(.mini) }
            HStack { Button("Screen Saver…") { showService("Screen Saver") }; Spacer(); Button("Clock Appearance…") { showService("Clock Appearance") } }
            ForEach(["Dynamic Wallpapers", "Landscape", "Cityscape", "Colors"], id: \.self) { title in
                Section(title) {
                HStack(spacing: 10) { ForEach(["Tahoe", "Sequoia", "Sonoma"], id: \.self) { name in Button { model.values["wallpaper"] = name } label: { RoundedRectangle(cornerRadius: 8).fill(wallpaperGradient(name)).frame(height: 74).overlay(alignment: .bottomLeading) { Text(name).font(.caption).foregroundStyle(.white).padding(8) } }.buttonStyle(.plain) } }
                }
            }
        }
    }
    private func wallpaperGradient(_ name: String) -> LinearGradient { LinearGradient(colors: name == "Sequoia" ? [.orange, .pink, .purple] : name == "Sonoma" ? [.purple, .indigo, .mint] : [.cyan, .blue, .indigo], startPoint: .topLeading, endPoint: .bottomTrailing) }
    private func accentColor(_ name: String) -> Color { switch name { case "Purple": .purple; case "Pink": .pink; case "Red": .red; case "Orange": .orange; case "Yellow": .yellow; case "Green": .green; case "Graphite": .gray; default: .blue } }
    private func picker(_ label: String, key: String, options: [String]) -> some View { Picker(label, selection: model.textBinding(key, fallback: options[0])) { ForEach(options, id: \.self) { Text($0).tag($0) } } }
    private func slider(_ label: String, key: String, symbol: String) -> some View { HStack { Text(label); Spacer(); Image(systemName: symbol).foregroundStyle(.secondary); Slider(value: model.numberBinding(key), in: 0...1).frame(width: 200).disabled(key == "volume" && model.bool("mute")) } }
    private func navigationRow(_ title: String, symbol: String, subtitle: String, active: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) { HStack(spacing: 12) { Image(systemName: symbol).font(.system(size: 24)).frame(width: 28); VStack(alignment: .leading, spacing: 3) { Text(title); HStack(spacing: 5) { Circle().fill(active ? .green : .gray).frame(width: 7, height: 7); Text(subtitle).foregroundStyle(.secondary) } }; Spacer(); Image(systemName: "chevron.right").foregroundStyle(.tertiary) }.contentShape(Rectangle()) }.buttonStyle(.plain)
    }
    private func showService(_ title: String) { model.sheet = makeOptionsPage(title) }
}

func makeOptionsPage(_ title: String) -> ReplicaPage {
    let labels: [String]
    switch title {
    case "Night Shift": labels = ["Schedule", "Turn On Until Tomorrow", "Color Temperature"]
    case "Battery Options": labels = ["Slightly dim the display on battery", "Prevent automatic sleeping on power adapter when the display is off", "Wake for network access", "Optimize video streaming while on battery"]
    case "Charging": labels = ["Optimized Battery Charging", "Charge Limit"]
    case "Display Options": labels = ["Show resolutions as list", "Allow your pointer and keyboard to move between any nearby Mac or iPad", "Automatically reconnect to any nearby Mac or iPad"]
    case "Screen Saver": labels = ["Show screen saver", "Show as wallpaper", "Show on all Spaces"]
    case "Clock Appearance": labels = ["Show clock", "Show the date", "Use a 24-hour clock", "Display the time with seconds"]
    default: labels = ["Enabled", "Allow connections", "Automatically connect"]
    }
    return ReplicaPage(id: "options/" + title, title: title, parent: "", symbol: "gearshape", sections: [ReplicaSection(title: "", rows: labels.enumerated().map { i, label in ReplicaRow(id: "options/" + title + "/" + label, kind: label == "Color Temperature" || label == "Charge Limit" ? "slider" : "toggle", label: label, value: "", enabled: true, initial: i == 0, options: [], destination: "") })])
}
