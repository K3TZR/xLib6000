import Testing
@testable import xLib6000

struct ExtensionTests {
    @Test(arguments: [0, 1, 7_050_001, 8_000_001, 14_074_123, 28_123_456, 144_390_000, 432_100_001])
    func frequencyRoundTrip(hz: Int) {
        #expect(hz.hzToMhz.mhzToHz == hz)
    }

    @Test func frequencyFormatting() {
        #expect(250.hzToMhz == "0.000250")
        #expect(UInt(14_070_000).hzToMhz == "14.070000")
        #expect("invalid".mhzToHz == 0)
        #expect("NaN".mhzToHz == 0)
        #expect("1e100".mhzToHz == 0)
    }

    @Test func hexadecimalHandles() {
        #expect("0xABCdef01".handle == 0xABCDEF01)
        #expect("10".handle == 16)
        #expect("0x".handle == nil)
        #expect("xyz".handle == nil)
    }

    @Test func streamIDBoundaries() {
        #expect("FFFFFFFF".streamId == UInt32.max)
        #expect("0x100000000".streamId == nil)
        #expect("-1".streamId == nil)
    }

    @Test func fixedWidthHexadecimal() {
        #expect(UInt16(10).hex == "0x000A")
        #expect(UInt32(10).hex == "0x0000000A")
        #expect(UInt32.max.hex.streamId == UInt32.max)
    }

    @Test func decimalObjectIDs() {
        #expect("10".objectId == 10)
        #expect("65535".objectId == UInt16.max)
        #expect("65536".objectId == nil)
        #expect("0x10".objectId == nil)
    }

    @Test func booleanRepresentations() {
        for flag in [true, false] {
            #expect(flag.as1or0.bValue == flag)
            #expect(flag.asTrueFalse.tValue == flag)
        }
        #expect(!"2".bValue)
        #expect("TRUE".tValue)
    }

    @Test func statusKeysAndEmptyValues() {
        let pairs = "7  MODE=USB name=  ".keyValuesArray()
        #expect(pairs.map(\.key) == ["7", "mode", "name"])
        #expect(pairs.map(\.value) == ["", "USB", ""])
    }

    @Test func customDelimiterAndCase() {
        let pairs = "Mode = USB, Ant = ANT1,".keyValuesArray(delimiter: ",", keysToLower: false, valuesToLower: true)
        #expect(pairs.map(\.key) == ["Mode", "Ant"])
        #expect(pairs.map(\.value) == ["usb", "ant1"])
    }

    @Test func quotedCWMacro() {
        let pairs = #"macro="CQ CQ = TEST" speed=25"#.fix().keyValuesArray()
        #expect(pairs.first?.value.unfix() == "CQ CQ = TEST")
        #expect(pairs.last?.value == "25")
    }

    @Test func delimitedValues() {
        #expect(" USB, CW ,AM ".valuesArray(delimiter: ",", valuesToLower: true) == ["usb", "cw", "am"])
        #expect("".valuesArray().isEmpty)
    }

    @Test func ipv4Boundaries() {
        #expect("0.0.0.0".isValidIP4())
        #expect("255.255.255.255".isValidIP4())
        for address in ["1.2.3", "1.2.3.256", "1..3.4", "-1.2.3.4", "localhost"] {
            #expect(!address.isValidIP4())
        }
    }

    @Test func rangeClamping() {
        #expect((-1).bound(0, 100) == 0)
        #expect(101.rangeCheck(0...100) == 100)
        #expect(50.rangeCheck(0...100) == 50)
        #expect(100.within(0, 100))
    }

    @Test func firmwareAPIBoundary() {
        #expect(Version("2.4.9").isOldApi)
        #expect(Version("2.5.0").isNewApi)
        #expect(Version("3.0.0").isGreaterThanV22)
        #expect(Version("2.2.0").isGreaterThanV22)
        #expect(!Version("2.1.9").isGreaterThanV22)
    }

    @Test func firmwareOrderingAndBuild() {
        #expect(Version("2.9.9") < Version("2.10.0"))
        #expect(Version("2.10.0") < Version("3.0.0"))
        #expect(Version("3.2.14.42").longString == "3.2.14 (42)")
    }
}
