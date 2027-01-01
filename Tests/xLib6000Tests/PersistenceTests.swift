import Foundation
import Testing
@testable import xLib6000

struct PersistenceTests {
    private let fixture = RadioCommandFixture()

    // Independent snapshot to catch renamed keys and swapped delay fields.
    private let snapshot = """
    {
        "_accTxEnabled": true, "_accTxDelay": 11,
        "_accTxReqEnabled": false, "_accTxReqPolarity": true,
        "_rcaTxReqEnabled": true, "_rcaTxReqPolarity": false,
        "_timeout": 90, "_txAllowed": true, "_txDelay": 12,
        "_tx1Delay": 13, "_tx1Enabled": true,
        "_tx2Delay": 14, "_tx2Enabled": false,
        "_tx3Delay": 15, "_tx3Enabled": true
    }
    """

    private func fields(_ json: String) throws -> [String: Any] {
        let object = try JSONSerialization.jsonObject(with: Data(json.utf8))
        return try #require(object as? [String: Any])
    }

    @Test func snapshotRoundTrip() throws {
        let model = Interlock(radio: fixture.radio)
        try model.restore(from: snapshot)
        let exported = try fields(model.export())
        let expected = try fields(snapshot)
        #expect(NSDictionary(dictionary: exported).isEqual(to: expected))
        #expect(model.tx1Delay == 13)
        #expect(model.tx2Delay == 14)
        #expect(model.tx3Delay == 15)
    }

    @Test func restoreDoesNotTransmitCommands() throws {
        let model = try #require(fixture.radio.interlock)
        try model.restore(from: snapshot)
        #expect(model.accTxEnabled)
        #expect(model.txDelay == 12)
        #expect(fixture.commands.isEmpty)
        #expect(fixture.radio.replyHandlers.isEmpty)
    }

    @Test func transientStateIsPreserved() throws {
        let model = Interlock(radio: fixture.radio)
        model._state = "RECEIVE"
        model._source = "PTT"
        model._txClientHandle = 0x1234
        try model.restore(from: snapshot)
        #expect(model.state == "RECEIVE")
        #expect(model._source == "PTT")
        #expect(model._txClientHandle == 0x1234)
        let saved = try fields(model.export())
        #expect(saved["_state"] == nil)
        #expect(saved["_source"] == nil)
        #expect(saved["_txClientHandle"] == nil)
    }

    @Test func unknownFieldsAreIgnored() throws {
        let model = Interlock(radio: fixture.radio)
        var values = try fields(snapshot)
        values["futureSetting"] = "new"
        let data = try JSONSerialization.data(withJSONObject: values)
        try model.restore(from: String(decoding: data, as: UTF8.self))
        #expect(model.timeout == 90)
        #expect(model.tx3Enabled)
    }

    @Test(arguments: ["", "{", "null", "[]", "{}"])
    func invalidJSONPreservesSettings(json: String) throws {
        let model = Interlock(radio: fixture.radio)
        try model.restore(from: snapshot)
        #expect(throws: DecodingError.self) { try model.restore(from: json) }
        #expect(model.accTxDelay == 11)
        #expect(model.tx3Enabled)
    }

    @Test func wrongTypeCannotPartiallyRestore() throws {
        let model = Interlock(radio: fixture.radio)
        model._txDelay = 73
        var values = try fields(snapshot)
        values["_tx3Enabled"] = "yes"
        let data = try JSONSerialization.data(withJSONObject: values)
        let json = String(decoding: data, as: UTF8.self)
        #expect(throws: DecodingError.self) { try model.restore(from: json) }
        #expect(model.txDelay == 73)
        #expect(!model.accTxEnabled)
    }
}
