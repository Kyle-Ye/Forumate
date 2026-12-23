//
//  OSAppStorageAndStore.swift
//  Forumate
//
//  OpenSwiftUI 0.27.0 iOS compatibility: @AppStorage & OpenObservation CommunityStore
//

import Combine
import Foundation
import OpenObservation
import OpenSwiftUI
import SwiftData

// MARK: - AppStorage

private final class AppStorageObserver: ObservableObject {
    private let key: String
    private let store: UserDefaults
    private var cancellable: AnyCancellable?

    init(key: String, store: UserDefaults) {
        self.key = key
        self.store = store
        cancellable = NotificationCenter.default
            .publisher(for: UserDefaults.didChangeNotification, object: store)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
    }

    func notifyChange() {
        objectWillChange.send()
    }
}

@propertyWrapper
struct AppStorage<Value>: DynamicProperty {
    private let getValue: () -> Value
    private let setValue: (Value) -> Void
    @StateObject private var observer: AppStorageObserver

    private init(key: String, store: UserDefaults, get: @escaping () -> Value, set: @escaping (Value) -> Void) {
        self.getValue = get
        self.setValue = set
        self._observer = StateObject(wrappedValue: AppStorageObserver(key: key, store: store))
    }

    var wrappedValue: Value {
        get { getValue() }
        nonmutating set {
            setValue(newValue)
            observer.notifyChange()
        }
    }

    var projectedValue: Binding<Value> {
        Binding(
            get: { wrappedValue },
            set: { wrappedValue = $0 }
        )
    }
}

extension AppStorage where Value == Bool {
    init(wrappedValue: Bool, _ key: String, store: UserDefaults? = nil) {
        let defaults = store ?? .standard
        self.init(
            key: key,
            store: defaults,
            get: {
                if defaults.object(forKey: key) == nil {
                    return wrappedValue
                }
                return defaults.bool(forKey: key)
            },
            set: { defaults.set($0, forKey: key) }
        )
    }
}

extension AppStorage where Value == Int {
    init(wrappedValue: Int, _ key: String, store: UserDefaults? = nil) {
        let defaults = store ?? .standard
        self.init(
            key: key,
            store: defaults,
            get: {
                if defaults.object(forKey: key) == nil {
                    return wrappedValue
                }
                return defaults.integer(forKey: key)
            },
            set: { defaults.set($0, forKey: key) }
        )
    }
}

extension AppStorage where Value == Double {
    init(wrappedValue: Double, _ key: String, store: UserDefaults? = nil) {
        let defaults = store ?? .standard
        self.init(
            key: key,
            store: defaults,
            get: {
                if defaults.object(forKey: key) == nil {
                    return wrappedValue
                }
                return defaults.double(forKey: key)
            },
            set: { defaults.set($0, forKey: key) }
        )
    }
}

extension AppStorage where Value == String {
    init(wrappedValue: String, _ key: String, store: UserDefaults? = nil) {
        let defaults = store ?? .standard
        self.init(
            key: key,
            store: defaults,
            get: { defaults.string(forKey: key) ?? wrappedValue },
            set: { defaults.set($0, forKey: key) }
        )
    }
}

extension AppStorage where Value: RawRepresentable, Value.RawValue == String {
    init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) {
        let defaults = store ?? .standard
        self.init(
            key: key,
            store: defaults,
            get: {
                defaults.string(forKey: key).flatMap(Value.init(rawValue:)) ?? wrappedValue
            },
            set: { defaults.set($0.rawValue, forKey: key) }
        )
    }
}

extension AppStorage where Value: RawRepresentable, Value.RawValue == Int {
    init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) {
        let defaults = store ?? .standard
        self.init(
            key: key,
            store: defaults,
            get: {
                if defaults.object(forKey: key) == nil {
                    return wrappedValue
                }
                return Value(rawValue: defaults.integer(forKey: key)) ?? wrappedValue
            },
            set: { defaults.set($0.rawValue, forKey: key) }
        )
    }
}

// MARK: - CommunityStore (OpenObservation + SwiftData)

@MainActor
@OpenObservation.Observable
final class CommunityStore {
    @OpenObservation.ObservationIgnored
    let container: ModelContainer

    @OpenObservation.ObservationIgnored
    var modelContext: ModelContext {
        container.mainContext
    }

    private(set) var communities: [Community] = []

    init(inMemory: Bool = false) {
        do {
            if inMemory {
                container = try ModelContainer(
                    for: Community.self, Account.self,
                    configurations: ModelConfiguration(isStoredInMemoryOnly: true)
                )
            } else {
                container = try ModelContainer(for: Community.self, Account.self)
            }
        } catch {
            fatalError("Failed to create SwiftData ModelContainer: \(error)")
        }
        reload()
    }

    func reload() {
        let descriptor = FetchDescriptor<Community>(
            sortBy: [SortDescriptor(\.sortIndex)]
        )
        communities = (try? modelContext.fetch(descriptor)) ?? []
    }

    func add(_ community: Community) {
        community.sortIndex = (communities.map(\.sortIndex).max() ?? -1) + 1
        modelContext.insert(community)
        try? modelContext.save()
        reload()
    }

    func delete(_ community: Community) {
        modelContext.delete(community)
        try? modelContext.save()
        reload()
    }

    func togglePin(_ community: Community) {
        community.pin.toggle()
        try? modelContext.save()
        reload()
    }

    func movePinned(from indices: IndexSet, to newOffset: Int) {
        var pinned = communities.filter(\.pin)
        pinned.move(fromOffsets: indices, toOffset: newOffset)
        for (index, item) in pinned.enumerated() {
            item.sortIndex = index
        }
        try? modelContext.save()
        reload()
    }

    func moveUnpinned(from indices: IndexSet, to newOffset: Int) {
        var unpinned = communities.filter { !$0.pin }
        unpinned.move(fromOffsets: indices, toOffset: newOffset)
        for (index, item) in unpinned.enumerated() {
            item.sortIndex = index
        }
        try? modelContext.save()
        reload()
    }

    func community(id: UUID) -> Community? {
        communities.first { $0.id == id }
    }

    static var preview: CommunityStore {
        let store = CommunityStore(inMemory: true)
        store.add(Community.swift)
        return store
    }
}
