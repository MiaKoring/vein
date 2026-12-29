// ===----------------------------------------------------------------------===
//
// This source file is part of the Amethyst Vein open source project
//
// Copyright (c) 2026 Mia Koring.
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.
//
// ===----------------------------------------------------------------------===

import Foundation
import ULID

typealias ReplicaID = ULID
struct ORSWOT<T: Persistable & Hashable> {
    typealias Clock = [ReplicaID: UInt64]
    struct Dot {
        let replica: ReplicaID
        let counter: UInt64
    }

    /// All dots seen.
    /// Missing should default to 0.
    var clock = Clock()
    /// Only elements currently present
    var entries = [T: Set<Dot>]()

    func contains(_ entry: T) -> Bool {
        return entries[entry] != nil
    }

    var value: [T] {
        Array(entries.keys)
    }

    var replica: ReplicaID {
        ReplicaClock.shared.id
    }

    // -- Local changes --
    mutating func add(_ element: T) {
        let dot = ReplicaClock.shared.tick()
        clock[replica] = dot.counter
        entries[element] = [dot]
    }

    mutating func remove(_ element: T) {
        entries[element] = nil
    }

    // -- Replication --
    private func hasSeen(dot: Dot) -> Bool {
        dot.counter <= clock[dot.replica, default: 0]
    }

    func merge(with other: ORSWOT<T>) -> ORSWOT<T> {
        var result = ORSWOT(replica: self.replica)

        for element in Set(entries.keys).union(Set(other.entries.keys)) {
            let local = entries[element, default: []]
            let incoming = other.entries[element, default: []]

            let common = local.intersection(incoming)
            let onlyLocal = local.subtracting(incoming).filter { !other.hasSeen(dot: $0) }
            let onlyIncoming = incoming.subtracting(local).filter { !self.hasSeen(dot: $0) }

            let dots = common.union(onlyLocal).union(onlyIncoming)

            if !dots.isEmpty {
                result.entries[element] = dots
            }
        }

        for replica in Set(self.clock.keys).union(other.clock.keys) {
            result.clock[replica] = max(
                self.clock[replica, default: 0],
                other.clock[replica, default: 0]
            )
        }

        return result
    }
}

extension ORSWOT.Dot: Hashable {
    func hash(into hasher: inout Hasher) {
        hasher.combine(replica)
        hasher.combine(counter)
    }
}
