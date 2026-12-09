import SwiftUI

/// A group’s semantic metadata and live content, resolved by a settings host.
public struct SettingsGroupConfiguration: @unchecked Sendable, Hashable {
    /// The ancestor-scoped identity of the group in the current index.
    public let id: UUID

    /// The title of the group.
    public let title: String

    /// The SF Symbol associated with the group, if any.
    public let systemImage: String?

    /// The footer text of the group, if any.
    public let footer: String?

    /// The presentation mode of the group.
    public let presentation: SettingsGroupPresentation

    /// Live content resolved through the originating host when the destination mounts.
    public let content: AnyView

    /// The group's child metadata, including entries excluded from search.
    public let children: [SettingsNode]

    /// A standard label composed from the title and optional SF Symbol.
    @ViewBuilder
    public var label: some View {
        if let systemImage {
            Label(title, systemImage: systemImage)
        } else {
            Text(title)
        }
    }

    /// Returns whether two configurations represent the same group identity.
    public static func == (lhs: SettingsGroupConfiguration, rhs: SettingsGroupConfiguration) -> Bool {
        lhs.id == rhs.id
    }

    /// Hashes the configuration by its group identifier.
    ///
    /// - Parameter hasher: The hasher to update.
    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
