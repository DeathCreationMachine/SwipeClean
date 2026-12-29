import Foundation

enum ByteFormat {
    /// Human-readable size using 1024-based units. Always uses a period decimal so tests stay stable.
    static func string(from bytes: Int64) -> String {
        let value = max(0, bytes)
        if value < 1024 {
            return "\(value) B"
        }
        let units = ["KB", "MB", "GB", "TB"]
        var size = Double(value) / 1024.0
        var unitIndex = 0
        while size >= 1024.0 && unitIndex < units.count - 1 {
            size /= 1024.0
            unitIndex += 1
        }
        let formatted: String
        if size >= 100 {
            formatted = String(format: "%.0f", size)
        } else if size >= 10 {
            formatted = String(format: "%.1f", size)
        } else {
            formatted = String(format: "%.2f", size)
        }
        return "\(trimTrailingZeros(formatted)) \(units[unitIndex])"
    }

    static func gigabytes(from bytes: Int64) -> Double {
        Double(max(0, bytes)) / 1_073_741_824.0
    }

    private static func trimTrailingZeros(_ text: String) -> String {
        guard text.contains(".") else { return text }
        var result = text
        while result.last == "0" { result.removeLast() }
        if result.last == "." { result.removeLast() }
        return result
    }
}
