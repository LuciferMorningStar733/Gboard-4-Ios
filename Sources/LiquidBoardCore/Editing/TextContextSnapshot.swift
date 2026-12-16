import Foundation

public struct TextContextSnapshot: Equatable, Sendable {
    public let beforeCursor: String
    public let afterCursor: String
    public let currentToken: String
    public let previousWord: String?
    public let isAtWordBoundary: Bool

    public init(beforeCursor: String, afterCursor: String = "") {
        self.beforeCursor = beforeCursor
        self.afterCursor = afterCursor

        // Extract trailing word token before cursor
        let scalars = Array(beforeCursor.unicodeScalars)
        var end = scalars.count
        var start = end
        while start > 0 {
            let s = scalars[start - 1]
            if CharacterSet.whitespacesAndNewlines.contains(s) {
                break
            }
            start -= 1
        }
        let rawToken = String(String.UnicodeScalarView(scalars[start..<end]))
        self.currentToken = rawToken
        self.isAtWordBoundary = rawToken.isEmpty && !beforeCursor.isEmpty

        // Extract previous word
        var prevEnd = start
        while prevEnd > 0 && CharacterSet.whitespacesAndNewlines.contains(scalars[prevEnd - 1]) {
            prevEnd -= 1
        }
        var prevStart = prevEnd
        while prevStart > 0 && !CharacterSet.whitespacesAndNewlines.contains(scalars[prevStart - 1]) {
            prevStart -= 1
        }
        if prevStart < prevEnd {
            let prevRaw = String(String.UnicodeScalarView(scalars[prevStart..<prevEnd]))
            let trimmed = prevRaw.trimmingCharacters(in: .punctuationCharacters)
            self.previousWord = trimmed.isEmpty ? nil : trimmed.lowercased()
        } else {
            self.previousWord = nil
        }
    }
}

public struct UndoRecord: Equatable, Sendable {
    public let originalToken: String
    public let replacedToken: String
    public let boundaryString: String
    public let expectedSuffixBeforeCursor: String

    public init(originalToken: String, replacedToken: String, boundaryString: String) {
        self.originalToken = originalToken
        self.replacedToken = replacedToken
        self.boundaryString = boundaryString
        self.expectedSuffixBeforeCursor = replacedToken + boundaryString
    }

    /// Validates that the host document still ends with the exact replaced token + boundary
    /// before attempting a one-action undo. Prevents deleting wrong text if cursor moved.
    public func isValid(forBeforeCursor beforeCursor: String) -> Bool {
        beforeCursor.hasSuffix(expectedSuffixBeforeCursor)
    }
}

public struct PendingSuggestionRequest: Equatable, Sendable {
    public let token: String
    public let contextSnapshotBefore: String
    public let revision: UInt64

    public init(token: String, contextSnapshotBefore: String, revision: UInt64) {
        self.token = token
        self.contextSnapshotBefore = contextSnapshotBefore
        self.revision = revision
    }

    public func isStillValid(currentBeforeCursor: String, currentRevision: UInt64) -> Bool {
        revision == currentRevision && currentBeforeCursor == contextSnapshotBefore
    }
}
