public import Foundation
import SwiftScanner

/// Decodes an `.ace` file into a ``ChecklistFile`` instance.
public class ACEFileDecoder {

  /// Creates a new decoder.
  public init() {}

  /**
   Decodes a `Data` instance into a ``ChecklistFile``.

   - Parameter data: The data of the `.ace` file.
   - Returns: The parsed checklists.
   - Throws: If a parse error occurs.
   */
  public func decode(data: Data) throws -> ChecklistFile {
    let (defaultGroupIndex, defaultChecklistIndex) = try decodeHeader(data)
    let contents = try verifiedContents(of: data)
    guard
      let bodyString = String(
        data: contents.dropFirst(Constants.headerLength),
        encoding: .windowsCP1252
      )
    else {
      throw DecoderError.invalidEncoding
    }

    let checklistFile = try decodeBody(bodyString)
    checklistFile.defaultGroupIndex = defaultGroupIndex
    checklistFile.defaultChecklistIndex = defaultChecklistIndex
    return checklistFile
  }

  private func decodeHeader(_ data: Data) throws -> (group: UInt8, checklist: UInt8) {
    let header = Array(data.prefix(Constants.headerLength))
    guard header.count == Constants.headerLength,
      header.starts(with: Constants.signature),
      header.suffix(Constants.headerTerminator.count).elementsEqual(Constants.headerTerminator)
    else {
      throw DecoderError.invalidMagicNumberOrRevision
    }
    return (header[Constants.defaultIndexesOffset], header[Constants.defaultIndexesOffset + 1])
  }

  /// Returns the file without its checksum trailer, after checking the trailer against it.
  private func verifiedContents(of data: Data) throws -> Data {
    guard data.count >= Constants.headerLength + Constants.checksumLength else {
      throw DecoderError.missingEnd
    }
    let contents = data.dropLast(Constants.checksumLength)
    guard data.suffix(Constants.checksumLength) == CRC32.trailer(for: contents) else {
      throw DecoderError.checksumMismatch
    }
    return contents
  }

  private func decodeBody(_ body: String) throws -> ChecklistFile {
    let scanner = StringScanner(body)

    let checklistSet = try scanHeader(scanner)
    while !scanner.match(Constants.setEnd) {
      guard let checklistGroup = try scanGroup(scanner) else {
        throw DecoderError.expectedChecklistGroup
      }
      checklistSet.groups.append(checklistGroup)
    }
    guard scanner.match(Constants.CRLF) else { throw DecoderError.expectedNewline }

    return checklistSet
  }

  private func scanHeader(_ scanner: StringScanner) throws -> ChecklistFile {
    let name = try scanLine(scanner, orThrow: .invalidHeader),
      makeAndModel = try scanLine(scanner, orThrow: .invalidHeader),
      aircraftInfo = try scanLine(scanner, orThrow: .invalidHeader),
      manufacturerID = try scanLine(scanner, orThrow: .invalidHeader),
      copyright = try scanLine(scanner, orThrow: .invalidHeader)

    return ChecklistFile(
      name: name,
      makeAndModel: makeAndModel,
      aircraftInfo: aircraftInfo,
      manufacturerID: manufacturerID,
      copyright: copyright
    )
  }

  /// Scans the rest of the line, which may be empty, and consumes its CRLF.
  private func scanLine(_ scanner: StringScanner, orThrow error: DecoderError) throws -> String {
    if scanner.match(Constants.CRLF) { return "" }
    guard let line = try? scanner.scan(upTo: Constants.CRLF) else { throw error }
    try scanner.skip(length: Constants.CRLF.unicodeScalars.count)
    return line
  }

  private func scanGroup(_ scanner: StringScanner) throws -> ChecklistGroup? {
    guard try scanner.scan(length: 1) == Constants.groupStart else { return nil }

    guard let indent = try? scanner.scan(length: 1).first else { throw DecoderError.invalidGroup }

    let name = try scanLine(scanner, orThrow: .invalidGroup)
    let group = ChecklistGroup(name: name, indent: try parseIndent(indent))

    while !scanner.match(Constants.groupEnd) {
      guard let checklist = try scanChecklist(scanner) else {
        throw DecoderError.expectedChecklist
      }
      group.checklists.append(checklist)
    }
    guard scanner.match(Constants.CRLF) else { throw DecoderError.expectedNewline }

    return group
  }

  private func scanChecklist(_ scanner: StringScanner) throws -> Checklist? {
    guard try scanner.scan(length: 1) == Constants.checklistStart else { return nil }

    guard let indent = try? scanner.scan(length: 1).first else {
      throw DecoderError.invalidChecklist
    }

    let name = try scanLine(scanner, orThrow: .invalidChecklist)
    let checklist = Checklist(name: name, indent: try parseIndent(indent))

    while !scanner.match(Constants.checklistEnd) {
      let item = try scanItem(scanner)
      checklist.items.append(item)
    }
    guard scanner.match(Constants.CRLF) else { throw DecoderError.expectedNewline }

    return checklist
  }

  private func scanItem(_ scanner: StringScanner) throws -> Checklist.Item {
    if scanner.match(Constants.CRLF) {
      return .blank
    }

    guard let typeChar = try? scanner.scan(length: 1).first else { throw DecoderError.invalidItem }
    guard let indentChar = try? scanner.scan(length: 1).first else {
      throw DecoderError.invalidItem
    }

    guard let type = ItemType(rawValue: typeChar) else { throw DecoderError.invalidItem }
    let indent = try parseIndent(indentChar)

    let content = try scanLine(scanner, orThrow: .invalidItem)

    switch type {
      case .title: return .title(text: content, indent: indent)
      case .warning: return .warning(text: content, indent: indent)
      case .caution: return .caution(text: content, indent: indent)
      case .note: return .note(text: content, indent: indent)
      case .plaintext: return .plaintext(text: content, indent: indent)
      case .challenge: return .challenge(text: content, indent: indent)
      case .challengeResponse:
        guard let separator = content.firstIndex(of: Constants.challengeResponseSeparator) else {
          throw DecoderError.invalidItem
        }
        return .challengeResponse(
          challenge: String(content[..<separator]),
          response: String(content[content.index(after: separator)...]),
          indent: indent
        )
    }
  }

  private func parseIndent(_ indent: Character) throws -> Indent {
    if indent == Constants.centeredIndent { return .centered }
    if let level = UInt(String(indent)) { return .level(level) }
    throw DecoderError.invalidIndentLevel(indent)
  }

  private enum ItemType: Character {
    case title = "t"
    case warning = "w"
    case caution = "a"
    case note = "n"
    case plaintext = "p"
    case challenge = "c"
    case challengeResponse = "r"
  }
}
