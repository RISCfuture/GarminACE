import Foundation
import Testing

@testable import GarminACE

@Suite
struct `ACE file encoder` {

  static func checklistSet() throws -> ChecklistFile {
    let url = try #require(Bundle.module.url(forResource: "g3x_cklst", withExtension: "json"))
    return try JSONDecoder().decode(ChecklistFile.self, from: Data(contentsOf: url))
  }

  static func fixtureData() throws -> Data {
    let url = try #require(Bundle.module.url(forResource: "g3x_cklst", withExtension: "ace"))
    return try Data(contentsOf: url)
  }

  @Test
  func `exports the example checklist`() throws {
    let data = try ACEFileEncoder(checklistSet: Self.checklistSet()).writeToData()
    let expected = try Self.fixtureData()
    #expect(data == expected)
  }

  @Test
  func `throws when the default checklist doesn’t exist`() throws {
    let set = try Self.checklistSet()
    set.defaultChecklistIndex = 200

    let error = #expect(throws: EncoderError.self) {
      try ACEFileEncoder(checklistSet: set).writeToData()
    }
    guard case let .invalidDefaultChecklist(groupIndex, checklistIndex) = error else {
      Issue.record("Expected .invalidDefaultChecklist, got \(String(describing: error))")
      return
    }
    #expect(groupIndex == 1)
    #expect(checklistIndex == 200)
  }
}
