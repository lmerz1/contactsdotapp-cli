import Contacts
import Foundation
import ContactsCore

public final class ContactsFrameworkStore: ContactStore, @unchecked Sendable {
    private let store: CNContactStore

    public init(store: CNContactStore = CNContactStore()) {
        self.store = store
    }

    public func authorizationStatus() -> ContactAuthorizationStatus {
        switch CNContactStore.authorizationStatus(for: .contacts) {
        case .authorized:
            return .authorized
        case .denied:
            return .denied
        case .restricted:
            return .restricted
        case .notDetermined:
            return .notDetermined
        @unknown default:
            return .unknown
        }
    }

    public func requestAccess() async throws -> Bool {
        try await withCheckedThrowingContinuation { continuation in
            store.requestAccess(for: .contacts) { granted, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                continuation.resume(returning: granted)
            }
        }
    }

    public func fetchAllContacts() throws -> [ContactDetail] {
        try fetchContacts(matching: nil)
    }

    public func fetchContact(id: ContactID) throws -> ContactDetail? {
        let predicate = CNContact.predicateForContacts(withIdentifiers: [id.value])
        let contacts = try store.unifiedContacts(matching: predicate, keysToFetch: Self.detailKeys)
        return contacts.first.map(Self.makeDetail(from:))
    }

    private func fetchContacts(matching query: ContactQuery?) throws -> [ContactDetail] {
        let request = CNContactFetchRequest(keysToFetch: Self.detailKeys)
        var contacts: [ContactDetail] = []
        try store.enumerateContacts(with: request) { contact, _ in
            contacts.append(Self.makeDetail(from: contact))
        }

        if let query {
            return ContactSearch.filter(contacts, matching: query)
        }
        return ContactSearch.sort(contacts)
    }

    private static var detailKeys: [CNKeyDescriptor] {
        let formatterKeys: [CNKeyDescriptor] = [
            CNContactFormatter.descriptorForRequiredKeys(for: .fullName)
        ]

        return formatterKeys + [
            CNContactIdentifierKey as CNKeyDescriptor,
            CNContactGivenNameKey as CNKeyDescriptor,
            CNContactFamilyNameKey as CNKeyDescriptor,
            CNContactMiddleNameKey as CNKeyDescriptor,
            CNContactNamePrefixKey as CNKeyDescriptor,
            CNContactNameSuffixKey as CNKeyDescriptor,
            CNContactPreviousFamilyNameKey as CNKeyDescriptor,
            CNContactPhoneticGivenNameKey as CNKeyDescriptor,
            CNContactPhoneticMiddleNameKey as CNKeyDescriptor,
            CNContactPhoneticFamilyNameKey as CNKeyDescriptor,
            CNContactNicknameKey as CNKeyDescriptor,
            CNContactOrganizationNameKey as CNKeyDescriptor,
            CNContactJobTitleKey as CNKeyDescriptor,
            CNContactDepartmentNameKey as CNKeyDescriptor,
            CNContactNoteKey as CNKeyDescriptor,
            CNContactPhoneNumbersKey as CNKeyDescriptor,
            CNContactEmailAddressesKey as CNKeyDescriptor,
            CNContactPostalAddressesKey as CNKeyDescriptor,
            CNContactUrlAddressesKey as CNKeyDescriptor,
            CNContactSocialProfilesKey as CNKeyDescriptor,
            CNContactInstantMessageAddressesKey as CNKeyDescriptor,
            CNContactBirthdayKey as CNKeyDescriptor
        ]
    }

    private static func makeDetail(from contact: CNContact) -> ContactDetail {
        let givenName = stringValue(for: CNContactGivenNameKey, on: contact) { $0.givenName }
        let middleName = stringValue(for: CNContactMiddleNameKey, on: contact) { $0.middleName }
        let familyName = stringValue(for: CNContactFamilyNameKey, on: contact) { $0.familyName }
        let nickname = stringValue(for: CNContactNicknameKey, on: contact) { $0.nickname }
        let organizationName = stringValue(for: CNContactOrganizationNameKey, on: contact) { $0.organizationName }
        let jobTitle = stringValue(for: CNContactJobTitleKey, on: contact) { $0.jobTitle }
        let departmentName = stringValue(for: CNContactDepartmentNameKey, on: contact) { $0.departmentName }
        let note = stringValue(for: CNContactNoteKey, on: contact) { $0.note }
        let emailAddresses: [CNLabeledValue<NSString>] = values(for: CNContactEmailAddressesKey, on: contact) { $0.emailAddresses }
        let phoneNumbers: [CNLabeledValue<CNPhoneNumber>] = values(for: CNContactPhoneNumbersKey, on: contact) { $0.phoneNumbers }
        let urlAddresses: [CNLabeledValue<NSString>] = values(for: CNContactUrlAddressesKey, on: contact) { $0.urlAddresses }
        let postalAddresses: [CNLabeledValue<CNPostalAddress>] = values(for: CNContactPostalAddressesKey, on: contact) { $0.postalAddresses }
        let socialProfiles: [CNLabeledValue<CNSocialProfile>] = values(for: CNContactSocialProfilesKey, on: contact) { $0.socialProfiles }
        let instantMessageAddresses: [CNLabeledValue<CNInstantMessageAddress>] = values(for: CNContactInstantMessageAddressesKey, on: contact) { $0.instantMessageAddresses }
        let birthday: DateComponents? = value(for: CNContactBirthdayKey, on: contact) { $0.birthday }

        let resolvedName = resolvedDisplayName(
            givenName: givenName ?? "",
            middleName: middleName ?? "",
            familyName: familyName ?? "",
            nickname: nickname ?? "",
            organizationName: organizationName ?? "",
            identifier: contact.identifier
        )
        let summary = ContactSummary(
            id: ContactID(contact.identifier),
            displayName: resolvedName,
            givenName: givenName,
            familyName: familyName,
            primaryEmail: emailAddresses.first.map { String($0.value) },
            primaryPhone: phoneNumbers.first?.value.stringValue,
            organization: organizationName,
            groupNames: []
        )

        var fields: [ContactField] = []
        if let organizationName {
            fields.append(.organization(organizationName))
        }
        if let jobTitle {
            fields.append(.jobTitle(jobTitle))
        }
        if let departmentName {
            fields.append(.department(departmentName))
        }
        if let nickname {
            fields.append(.nickname(nickname))
        }
        if let note {
            fields.append(.note(note))
        }

        fields.append(contentsOf: emailAddresses.map {
            .email(ContactLabeledValue(label: $0.label, value: $0.value as String))
        })
        fields.append(contentsOf: phoneNumbers.map {
            .phone(ContactLabeledValue(label: $0.label, value: $0.value.stringValue))
        })
        fields.append(contentsOf: urlAddresses.map {
            .url(ContactLabeledValue(label: $0.label, value: String($0.value)))
        })
        fields.append(contentsOf: postalAddresses.map {
            .address(ContactLabeledValue(label: $0.label, value: CNPostalAddressFormatter().string(from: $0.value)))
        })
        fields.append(contentsOf: socialProfiles.map {
            let value = $0.value.username.isEmpty ? $0.value.urlString : $0.value.username
            return .socialProfile(ContactLabeledValue(label: $0.label, value: value))
        })
        fields.append(contentsOf: instantMessageAddresses.map {
            .instantMessage(ContactLabeledValue(label: $0.label, value: $0.value.username))
        })

        if let birthday {
            fields.append(.birthday(format(dateComponents: birthday)))
        }

        return ContactDetail(summary: summary, fields: fields)
    }

    static func resolvedDisplayName(
        givenName: String,
        middleName: String,
        familyName: String,
        nickname: String,
        organizationName: String,
        identifier: String
    ) -> String {
        let personalName = [givenName, middleName, familyName]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        if !personalName.isEmpty {
            return personalName
        }
        if !nickname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if !organizationName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return organizationName.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return identifier
    }

    private static func stringValue(for key: String, on contact: CNContact, getter: (CNContact) -> String) -> String? {
        guard contact.isKeyAvailable(key) else {
            return nil
        }
        let value = getter(contact).trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    private static func value<T>(for key: String, on contact: CNContact, getter: (CNContact) -> T?) -> T? {
        guard contact.isKeyAvailable(key) else {
            return nil
        }
        return getter(contact)
    }

    private static func values<T>(for key: String, on contact: CNContact, getter: (CNContact) -> [T]) -> [T] {
        guard contact.isKeyAvailable(key) else {
            return []
        }
        return getter(contact)
    }

    private static func format(dateComponents: DateComponents) -> String {
        let calendar = Calendar(identifier: .gregorian)
        if let date = calendar.date(from: dateComponents) {
            let iso = ISO8601DateFormatter()
            return iso.string(from: date)
        }
        return [
            dateComponents.year.map(String.init) ?? "",
            dateComponents.month.map { String(format: "%02d", $0) } ?? "",
            dateComponents.day.map { String(format: "%02d", $0) } ?? ""
        ].joined(separator: "-")
    }
}
