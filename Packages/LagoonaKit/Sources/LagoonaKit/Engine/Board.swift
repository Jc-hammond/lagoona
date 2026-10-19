/// 81 cells in reading order; 0 means empty, 1–9 are digits.
public struct Board: Hashable, Codable, Sendable {
    public private(set) var cells: [Int]

    public init() {
        cells = Array(repeating: 0, count: 81)
    }

    public init(cells: [Int]) {
        precondition(cells.count == 81 && cells.allSatisfy { (0...9).contains($0) })
        self.cells = cells
    }

    /// Digits as characters, `0` or `.` for empty.
    public init(string: String) {
        self.init(cells: string.map { $0 == "." ? 0 : Int(String($0)) ?? 0 })
    }

    public subscript(index: Int) -> Int {
        get { cells[index] }
        set { cells[index] = newValue }
    }

    public var clueCount: Int { cells.reduce(0) { $0 + ($1 == 0 ? 0 : 1) } }

    public var isComplete: Bool { !cells.contains(0) }

    /// Every cell filled and every row, column and box holds 1–9 once.
    public var isCompleteAndValid: Bool {
        isComplete && Geometry.units.allSatisfy { unit in
            Set(unit.map { cells[$0] }).count == 9
        }
    }

    public var string: String { cells.map(String.init).joined() }
}

/// Fixed geometry of the 9×9 grid.
enum Geometry {
    static func row(_ i: Int) -> Int { i / 9 }
    static func column(_ i: Int) -> Int { i % 9 }
    static func box(_ i: Int) -> Int { (i / 27) * 3 + (i % 9) / 3 }

    /// 27 units: 9 rows, then 9 columns, then 9 boxes.
    static let units: [[Int]] = {
        let rows = (0..<9).map { r in (0..<9).map { r * 9 + $0 } }
        let columns = (0..<9).map { c in (0..<9).map { $0 * 9 + c } }
        let boxes = (0..<9).map { b in (0..<81).filter { box($0) == b } }
        return rows + columns + boxes
    }()

    static let rows = Array(units[0..<9])
    static let columns = Array(units[9..<18])
    static let boxes = Array(units[18..<27])

    /// The 20 cells sharing a row, column or box with each cell.
    static let peers: [[Int]] = (0..<81).map { i in
        (0..<81).filter { j in j != i && (row(j) == row(i) || column(j) == column(i) || box(j) == box(i)) }
    }

    /// `sees[i * 81 + j]` is true when cells i and j are peers.
    static let sees: [Bool] = {
        var table = Array(repeating: false, count: 81 * 81)
        for i in 0..<81 { for j in peers[i] { table[i * 81 + j] = true } }
        return table
    }()
}

/// Bit helpers for candidate masks (bit d set = digit d possible).
enum Mask {
    static let all: UInt16 = 0b11_1111_1110
    static func bit(_ digit: Int) -> UInt16 { 1 << UInt16(digit) }
    static func digits(_ mask: UInt16) -> [Int] { (1...9).filter { mask & bit($0) != 0 } }
    static func count(_ mask: UInt16) -> Int { mask.nonzeroBitCount }
}
