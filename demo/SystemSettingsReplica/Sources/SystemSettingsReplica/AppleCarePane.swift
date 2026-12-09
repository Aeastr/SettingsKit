import AppKit
import SwiftUI

/// The coverage screen has richer rows than the catalog's ordinary setting controls.
struct AppleCarePane: View {
    @Bindable var model: ReplicaModel
    @State private var showsAllDevices = false

    var body: some View {
        Section {
            HStack(alignment: .top, spacing: 12) {
                ReplicaIcon(symbol: "apple.logo", title: "AppleCare & Warranty", size: 26)
                VStack(alignment: .leading, spacing: 3) {
                    Text("AppleCare & Warranty").fontWeight(.semibold)
                    Text(introduction)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .environment(\.openURL, OpenURLAction { _ in
                            model.message = "View each device’s coverage, review your AppleCare One plan, or choose a device to see its warranty details."
                            return .handled
                        })
                }
            }
        }
        Section("This Device") {
            deviceRow("Alex’s M4 MacBook Air", coverage: "Limited Warranty", icon: .mac) {
                showCoverage("Alex’s M4 MacBook Air", coverage: "Limited Warranty")
            }
        }
        Section("AppleCare One") {
            Button {
                model.sheet = ReplicaPage(
                    id: "applecare/plan", title: "Individual", parent: "", symbol: "checkmark.shield",
                    sections: [ReplicaSection(title: "AppleCare One", rows: [
                        textRow("Devices Covered", value: "3"),
                        textRow("Plan", value: "Individual"),
                        textRow("Coverage", value: "Hardware service and technical support")
                    ])]
                )
            } label: {
                HStack(spacing: 12) {
                    VStack(spacing: 2) {
                        Capsule().fill(.red).frame(width: 10, height: 1.5)
                        Capsule().fill(.red).frame(width: 14, height: 1.5)
                        Image(systemName: "apple.logo")
                            .font(.system(size: 11)).foregroundStyle(.red)
                            .frame(width: 16, height: 20)
                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(.red, lineWidth: 1.5))
                    }.frame(width: 26)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Individual")
                        Text("3 Devices Covered").font(.system(size: 12)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    disclosure
                }.padding(.vertical, 3).contentShape(Rectangle())
            }.buttonStyle(.plain)
            Text("Your Plan includes coverage for up to 3 devices. You can add more anytime.")
                .font(.system(size: 12)).foregroundStyle(.secondary)
        }
        Section("All Devices") {
            deviceRow("Living Room Display (3)", coverage: "Limited Warranty", icon: .display,
                      eligibility: "Eligible for AppleCare") {
                showCoverage("Living Room Display", coverage: "Limited Warranty", eligible: true)
            }
            deviceRow("Alex’s AirPods Pro", coverage: "AppleCare One", icon: .airpods) {
                showCoverage("Alex’s AirPods Pro", coverage: "AppleCare One")
            }
            deviceRow("Alex’s iPhone", coverage: "AppleCare One", icon: .phone) {
                showCoverage("Alex’s iPhone", coverage: "AppleCare One")
            }
            if showsAllDevices {
                deviceRow("Family iPad", coverage: "Limited Warranty", icon: .tablet) {
                    showCoverage("Family iPad", coverage: "Limited Warranty")
                }
                deviceRow("Family MacBook Air", coverage: "AppleCare One", icon: .mac) {
                    showCoverage("Family MacBook Air", coverage: "AppleCare One")
                }
            }
            HStack {
                Text("Includes Family")
                Spacer()
                Button(showsAllDevices ? "Show Less" : "Show All") { showsAllDevices.toggle() }
            }
        }
    }

    private var introduction: AttributedString {
        var text = AttributedString("View coverage status for all your devices, and manage devices covered by your AppleCare One plan. ")
        var link = AttributedString("Learn more about coverage…")
        link.link = URL(string: "settings-demo://applecare/learn")
        text.append(link)
        return text
    }

    private var disclosure: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 11, weight: .semibold)).foregroundStyle(.tertiary)
    }

    private func deviceRow(_ title: String, coverage: String, icon: CoverageDeviceIcon.Kind,
                           eligibility: String? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                CoverageDeviceIcon(kind: icon).frame(width: 26, height: 28)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                    Text(coverage).font(.system(size: 12)).foregroundStyle(.secondary)
                    if let eligibility { Text(eligibility).font(.system(size: 12)).foregroundStyle(.orange) }
                }
                Spacer()
                disclosure
            }
            .padding(.vertical, title == "Alex’s M4 MacBook Air" || eligibility != nil ? 3 : 0)
            .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }

    private func showCoverage(_ title: String, coverage: String, eligible: Bool = false) {
        var rows = [textRow("Coverage", value: coverage), textRow("Device", value: title)]
        if eligible { rows.append(textRow("AppleCare", value: "Eligible")) }
        model.sheet = ReplicaPage(id: "applecare/" + title, title: title, parent: "", symbol: "checkmark.shield",
                                  sections: [ReplicaSection(title: "Coverage Details", rows: rows)])
    }

    private func textRow(_ label: String, value: String) -> ReplicaRow {
        ReplicaRow(id: "applecare/" + label, kind: "text", label: label, value: value,
                   enabled: true, initial: false, options: [], destination: "")
    }
}

private struct CoverageDeviceIcon: View {
    enum Kind { case mac, phone, airpods, display, tablet }
    let kind: Kind

    var body: some View {
        if let image {
            Image(nsImage: image).resizable().scaledToFit()
        } else {
            Image(systemName: symbol).resizable().scaledToFit().foregroundStyle(.primary)
        }
    }
    private var image: NSImage? {
        let filename: String
        switch kind {
        case .mac: filename = "com.apple.macbookair-13-2022-space-gray"
        case .phone: filename = "com.apple.iphone-x-1"
        case .display: return nil
        default: return nil
        }
        return NSImage(contentsOfFile: "/System/Library/CoreServices/CoreTypes.bundle/Contents/Resources/" + filename + ".icns")
    }
    private var symbol: String {
        switch kind {
        case .mac: "laptopcomputer"
        case .phone: "iphone"
        case .airpods: "airpodspro"
        case .display: "display"
        case .tablet: "ipad"
        }
    }
}
