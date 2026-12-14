import Foundation
import Testing

@testable import GarminACE

@Suite
struct `ACE file decoder` {

  static func fixtureData() throws -> Data {
    let url = try #require(Bundle.module.url(forResource: "g3x_cklst", withExtension: "ace"))
    return try Data(contentsOf: url)
  }

  static func fileWithEmptyFields() -> ChecklistFile {
    let file = ChecklistFile(
      name: "Name",
      makeAndModel: "",
      aircraftInfo: "",
      manufacturerID: "",
      copyright: ""
    )
    let group = ChecklistGroup(name: "", indent: .level(0))
    let checklist = Checklist(name: "", indent: .level(0))
    checklist.items = [
      .plaintext(text: "", indent: .level(0)),
      .challengeResponse(challenge: "Flaps", response: "", indent: .level(0)),
      .challengeResponse(challenge: "", response: "DOWN", indent: .level(0)),
      .challengeResponse(challenge: "Mode", response: "A~B", indent: .level(0))
    ]
    group.checklists = [checklist]
    file.groups = [group]
    return file
  }

  @Test
  func `imports the example checklist`() throws {
    let set = try ACEFileDecoder().decode(data: Self.fixtureData())

    #expect(set.name == "GARMIN CHECKLIST PN XXX-XXXXX-XX")
    #expect(set.groups.count == 9)
    #expect(set.groups[0].name == "CHECKLISTS - NORMAL")
    #expect(set.groups[0].checklists.count == 7)
    #expect(set.groups[0].checklists[0].name == "PRE-START")
    #expect(set.groups[0].checklists[0].items.count == 38)

    let firstItem = set.groups[0].checklists[0].items[0]
    guard case let .title(text, indent) = firstItem else {
      Issue.record("Expected .title, got \(firstItem)")
      return
    }
    #expect(text == "BEFORE START")
    #expect(indent == .level(0))

    #expect(set.defaultGroupIndex == 1)
    #expect(set.defaultChecklistIndex == 0)
    #expect(set.defaultChecklist === set.groups[1].checklists[0])
  }

  @Test
  func `imports empty fields`() throws {
    let original = Self.fileWithEmptyFields()
    let data = try ACEFileEncoder(checklistSet: original).writeToData()
    let set = try ACEFileDecoder().decode(data: data)

    #expect(set.copyright.isEmpty)
    #expect(set.groups[0].name.isEmpty)
    #expect(set.groups[0].checklists[0].name.isEmpty)
    #expect(set.groups[0].checklists[0].items == original.groups[0].checklists[0].items)
  }

  @Test
  func `rejects a file whose checksum doesn’t match its contents`() throws {
    var data = try Self.fixtureData()
    data[data.startIndex + 20] ^= 0xFF

    let error = #expect(throws: DecoderError.self) {
      try ACEFileDecoder().decode(data: data)
    }
    guard case .checksumMismatch = error else {
      Issue.record("Expected .checksumMismatch, got \(String(describing: error))")
      return
    }
  }
}
