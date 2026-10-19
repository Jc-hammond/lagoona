/// Solves like a person: always applies the easiest technique that makes progress,
/// and reports the hardest one it ever needed.
struct LogicalSolver {
    private(set) var cells: [Int]
    private var candidates: [UInt16]
    private(set) var contradiction = false

    init(_ board: Board) {
        cells = board.cells
        candidates = Array(repeating: Mask.all, count: 81)
        for i in 0..<81 {
            if cells[i] != 0 {
                candidates[i] = 0
                eliminate(cells[i], fromPeersOf: i)
            }
        }
    }

    static let order: [Technique] = [
        .nakedSingle, .hiddenSingle,
        .pointing, .claiming, .nakedPair, .hiddenPair, .nakedTriple, .hiddenTriple,
        .xWing, .xyWing, .swordfish,
    ]

    /// Returns nil when the board contradicts itself.
    mutating func grade() -> Grade? {
        var hardest = Technique.nakedSingle
        while cells.contains(0) {
            guard !contradiction, checkConsistent() else { return nil }
            var progressed = false
            for technique in Self.order where apply(technique) {
                hardest = max(hardest, technique)
                progressed = true
                break
            }
            if !progressed { return Grade(hardestTechnique: .beyond) }
        }
        return contradiction ? nil : Grade(hardestTechnique: hardest)
    }

    // MARK: - Bookkeeping

    private mutating func place(_ i: Int, _ digit: Int) {
        cells[i] = digit
        candidates[i] = 0
        eliminate(digit, fromPeersOf: i)
    }

    private mutating func eliminate(_ digit: Int, fromPeersOf i: Int) {
        let keep = ~Mask.bit(digit)
        for p in Geometry.peers[i] { candidates[p] &= keep }
    }

    private func checkConsistent() -> Bool {
        for i in 0..<81 where cells[i] == 0 && candidates[i] == 0 { return false }
        return true
    }

    /// Removes `mask` from `cell`'s candidates; true if anything changed.
    private mutating func remove(_ mask: UInt16, from cell: Int) -> Bool {
        guard cells[cell] == 0, candidates[cell] & mask != 0 else { return false }
        candidates[cell] &= ~mask
        return true
    }

    private func cells(in unit: [Int], with digit: Int) -> [Int] {
        let bit = Mask.bit(digit)
        return unit.filter { cells[$0] == 0 && candidates[$0] & bit != 0 }
    }

    private func isPlaced(_ digit: Int, in unit: [Int]) -> Bool {
        unit.contains { cells[$0] == digit }
    }

    // MARK: - Techniques

    private mutating func apply(_ technique: Technique) -> Bool {
        switch technique {
        case .nakedSingle: nakedSingle()
        case .hiddenSingle: hiddenSingle()
        case .pointing: pointing()
        case .claiming: claiming()
        case .nakedPair: nakedSubset(size: 2)
        case .hiddenPair: hiddenSubset(size: 2)
        case .nakedTriple: nakedSubset(size: 3)
        case .hiddenTriple: hiddenSubset(size: 3)
        case .xWing: fish(size: 2)
        case .swordfish: fish(size: 3)
        case .xyWing: xyWing()
        case .beyond: false
        }
    }

    private mutating func nakedSingle() -> Bool {
        var progressed = false
        for i in 0..<81 where cells[i] == 0 && Mask.count(candidates[i]) == 1 {
            place(i, Mask.digits(candidates[i])[0])
            progressed = true
        }
        return progressed
    }

    private mutating func hiddenSingle() -> Bool {
        for unit in Geometry.units {
            for d in 1...9 where !isPlaced(d, in: unit) {
                let spots = cells(in: unit, with: d)
                if spots.count == 1 { place(spots[0], d); return true }
                if spots.isEmpty { contradiction = true; return true }
            }
        }
        return false
    }

    /// A digit confined to one row or column inside a box is removed from the rest of that line.
    private mutating func pointing() -> Bool {
        var progressed = false
        for box in Geometry.boxes {
            for d in 1...9 {
                let spots = cells(in: box, with: d)
                guard spots.count >= 2 else { continue }
                for line in [Geometry.rows, Geometry.columns] {
                    if let unit = line.first(where: { l in spots.allSatisfy(l.contains) }) {
                        for c in unit where !box.contains(c) {
                            progressed = remove(Mask.bit(d), from: c) || progressed
                        }
                    }
                }
                if progressed { return true }
            }
        }
        return false
    }

    /// A digit confined to one box inside a row or column is removed from the rest of that box.
    private mutating func claiming() -> Bool {
        var progressed = false
        for line in Geometry.rows + Geometry.columns {
            for d in 1...9 {
                let spots = cells(in: line, with: d)
                guard spots.count >= 2 else { continue }
                if let box = Geometry.boxes.first(where: { b in spots.allSatisfy(b.contains) }) {
                    for c in box where !line.contains(c) {
                        progressed = remove(Mask.bit(d), from: c) || progressed
                    }
                }
                if progressed { return true }
            }
        }
        return false
    }

    private mutating func nakedSubset(size: Int) -> Bool {
        for unit in Geometry.units {
            let open = unit.filter { cells[$0] == 0 && (2...size).contains(Mask.count(candidates[$0])) }
            guard open.count >= size else { continue }
            for combo in combinations(open, size) {
                let union = combo.reduce(UInt16(0)) { $0 | candidates[$1] }
                guard Mask.count(union) == size else { continue }
                var progressed = false
                for c in unit where !combo.contains(c) {
                    progressed = remove(union, from: c) || progressed
                }
                if progressed { return true }
            }
        }
        return false
    }

    private mutating func hiddenSubset(size: Int) -> Bool {
        for unit in Geometry.units {
            let digits = (1...9).filter { !isPlaced($0, in: unit) }
            guard digits.count > size else { continue }
            for combo in combinations(digits, size) {
                let mask = combo.reduce(UInt16(0)) { $0 | Mask.bit($1) }
                let spots = unit.filter { cells[$0] == 0 && candidates[$0] & mask != 0 }
                guard spots.count == size,
                      combo.allSatisfy({ d in spots.contains { candidates[$0] & Mask.bit(d) != 0 } })
                else { continue }
                var progressed = false
                for c in spots { progressed = remove(~mask & Mask.all, from: c) || progressed }
                if progressed { return true }
            }
        }
        return false
    }

    /// X-Wing (size 2) and Swordfish (size 3), in both orientations.
    private mutating func fish(size: Int) -> Bool {
        for (bases, covers) in [(Geometry.rows, Geometry.columns), (Geometry.columns, Geometry.rows)] {
            for d in 1...9 {
                let bit = Mask.bit(d)
                // For each base line: the indexes of cover lines where d can go.
                let candidatesLines: [(base: Int, covers: Set<Int>)] = bases.indices.compactMap { b in
                    let spots = cells(in: bases[b], with: d)
                    guard (2...size).contains(spots.count) else { return nil }
                    let coverIdx = Set(spots.map { s in covers.firstIndex { $0.contains(s) }! })
                    return (b, coverIdx)
                }
                guard candidatesLines.count >= size else { continue }
                for combo in combinations(Array(candidatesLines.indices), size) {
                    let union = combo.reduce(into: Set<Int>()) { $0.formUnion(candidatesLines[$1].covers) }
                    guard union.count == size else { continue }
                    let baseSet = Set(combo.map { candidatesLines[$0].base })
                    var progressed = false
                    for coverIndex in union {
                        for c in covers[coverIndex] {
                            let baseOfC = bases.firstIndex { $0.contains(c) }!
                            if !baseSet.contains(baseOfC) { progressed = remove(bit, from: c) || progressed }
                        }
                    }
                    if progressed { return true }
                }
            }
        }
        return false
    }

    private mutating func xyWing() -> Bool {
        let pairs = (0..<81).filter { cells[$0] == 0 && Mask.count(candidates[$0]) == 2 }
        for pivot in pairs {
            let pivotMask = candidates[pivot]
            let wings = Geometry.peers[pivot].filter { p in
                cells[p] == 0 && Mask.count(candidates[p]) == 2
                    && Mask.count(candidates[p] & pivotMask) == 1
            }
            for a in wings {
                let z = candidates[a] & ~pivotMask
                let needed = (pivotMask & ~candidates[a]) | z
                for b in wings where b != a && candidates[b] == needed {
                    var progressed = false
                    for c in 0..<81 where c != a && c != b && c != pivot
                        && Geometry.sees[c * 81 + a] && Geometry.sees[c * 81 + b] {
                        progressed = remove(z, from: c) || progressed
                    }
                    if progressed { return true }
                }
            }
        }
        return false
    }
}

/// All `size`-element combinations of `items`, in order.
func combinations<T>(_ items: [T], _ size: Int) -> [[T]] {
    guard size > 0 else { return [[]] }
    guard items.count >= size else { return [] }
    var result: [[T]] = []
    var stack: [Int] = []
    func walk(_ start: Int) {
        if stack.count == size { result.append(stack.map { items[$0] }); return }
        guard start < items.count else { return }
        for i in start..<items.count where items.count - i >= size - stack.count {
            stack.append(i); walk(i + 1); stack.removeLast()
        }
    }
    walk(0)
    return result
}
