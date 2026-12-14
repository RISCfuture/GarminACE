import Foundation

enum Constants {
  static let groupStart = "<"
  static let groupEnd = ">"
  static let checklistStart = "("
  static let checklistEnd = ")"
  static let challengeResponseSeparator = Character("~")
  static let centeredIndent = Character("c")
  static let setEnd = "END"
  static let CRLF = "\r\n"

  static let magicNumber = Data([0xF0, 0xF0, 0xF0, 0xF0])

  /// The `.ace` format revision, which follows the magic number.
  static let formatRevision = Data([0, 1])

  /// The magic number and format revision that begin every `.ace` file.
  static let signature = magicNumber + formatRevision

  /// The offset of the default group index, which the default checklist index follows.
  static let defaultIndexesOffset = signature.count
  static let defaultIndexesLength = 2

  static let headerTerminator = Data([13, 10])

  static let headerLength = signature.count + defaultIndexesLength + headerTerminator.count

  static let checksumLength = 4
}
