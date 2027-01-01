//
//  FlexErrors.swift
//  CommonCode
//
//  Created by Douglas Adams on 12/23/16.
//  Copyright © 2016 Douglas Adams. All rights reserved.
//

import Foundation

/// Given an errorcode return an errorlevel
///
///      Flex 6000 error codes
///      see http://wiki.flexradio.com/index.php?title=Known_API_Responses
///
/// - Parameter errorCode:      error code from reply
/// - Returns:                  error level
///
public func flexErrorLevel(errorCode: String) -> MessageLevel {
  var errorLevel = MessageLevel.info

  let number = UInt32(errorCode, radix: 16) ?? 0

  switch number {
  case 0x10000001...0x10000003: errorLevel = .info
  case 0x31000001...0x31000009: errorLevel = .warning
  case 0x50000001...0x500000A3: errorLevel = .error
  case 0x50001000...0x50001017: errorLevel = .error
  case 0xE2000000:              errorLevel = .error
  case 0xF3000001...0xF3000004: errorLevel = .error
  default:                      errorLevel = .info
  }
  return errorLevel
}

/// Given an errorcode return an explanation
///
/// - Parameter errorCode:      error code from reply
/// - Returns:                  error explanation
///
public func flexErrorString(errorCode: String) -> String {
    guard let number = UInt32(errorCode, radix: 16), number != 0 else { return "" }
    return radioErrorMessages[number] ?? "Unknown error"
}

// Keep the firmware identifiers beside their codes for comparison with the radio documentation.
private let radioErrorMessages: [UInt32: String] = [
    0xF3000001: "Maximum number of clients exceeded", // SLM_F_MAX_CLIENTS
    0xF3000002: "FPGA temperature", // SLM_F_FPGA_TEMP_ERR
    0xF3000003: "Reverse power", // SLM_F_REV_POWER_ERR
    0xF3000004: "Over temperature", // SLM_F_OVERTEMP
    0xE2000000: "Undefined Error", // SL_ERROR
    0x50000001: "No foundation receiver", // SL_NO_FOUNDATION_RCVR
    0x50000002: "License, no slice available", // SL_LICENSE_NO_SLICE_AVAIL
    0x50000003: "All slices in use", // SL_ERROR_ALL_SLICES_IN_USE
    0x50000004: "SLice param invalid", // SL_ERROR_SLICE_PARAM
    0x50000005: "Malloc fail signal chain", // SL_MALLOC_FAIL_SIGNAL_CHAIN
    0x50000006: "Malloc fail DSP process", // SL_MALLOC_FAIL_DSP_PROCESS
    0x50000007: "No SCU available", // SL_NO_SCU_AVAILABLE
    0x50000008: "SCU not in use", // SL_SCU_NOT_IN_USE
    0x50000009: "No foundation receiver available", // SL_NO_FOUNDATION_RX_AVAILABLE
    0x5000000a: "Foundation receiver not in use", // SL_FOUNDATION_RX_NOT_IN_USE
    0x5000000b: "Out of memory", // SL_OUT_OF_MEMORY
    0x5000000c: "Frequence out of range", // SL_FREQUENCY_OUT_OF_RANGE
    0x5000000d: "Invalid slice receiver", // SL_INVALID_SLICE_RECEIVER
    0x5000000e: "Invalid foundation receiver", // SL_INVALID_FOUNDATION_RX
    0x5000000f: "Invalid DSP process", // SL_INVALID_DSP_PROCESS
    0x50000010: "Invalid signal chain", // SL_INVALID_SIGNAL_CHAIN
    0x50000011: "Frequency too high", // SL_FREQUENCY_TOO_HIGH
    0x50000012: "Nyquist mismatch", // SL_NYQUIST_MISMATCH
    0x50000013: "Bad command", // SL_BAD_COMMAND
    0x50000015: "Unknown command", // SL_UNKNOWN_COMMAND
    0x50000016: "Malformed command", // SL_MALFORMED_COMMAND
    0x50000017: "No sub", // SL_NO_SUB
    0x50000018: "Bad SCU number", // SL_BAD_SCU_NUMBER
    0x50000019: "Unknown preamp", // SL_UNKNOWN_PREAMP
    0x5000001A: "Null pointer in signal chain", // SL_NULL_POINTER_IN_SIG_CHAIN
    0x5000001B: "Ref counter underflow", // SL_REF_COUNT_UNDERFLOW
    0x5000001C: "Invalid minimixer Rx", // SL_INVALID_MINIMIXER_RX
    0x5000001D: "No minimixer", // SL_NO_MINIMIXER
    0x5000001E: "Shared minimixer", // SL_SHARED_MINIMIXER
    0x5000001F: "No minimixer in range", // SL_NO_MINIMIXER_IN_RANGE
    0x50000020: "MMX limit reached", // SL_MMX_LIMIT_REACHED
    0x50000021: "Security fault", // SL_SECURITY_FAULT
    0x50000022: "Recahed MMX limit", // SL_RECAHED_MMX_LIMIT
    0x50000023: "Foundation MMX limit", // SL_FOUNDATION_MMX_LIMIT
    0x50000024: "Audio client not found", // SL_AUDIO_CLIENT_NOT_FOUND
    0x50000025: "Audio client stream id not found", // SL_AUDIO_CLIENT_STREAM_ID_NOT_FOUND
    0x50000026: "Audio client gain invalid", // SL_AUDIO_CLIENT_GAIN_INVALID
    0x50000027: "Audio client pan invalid", // SL_AUDIO_CLIENT_PAN_INVALID
    0x50000028: "Slice receiver not in use", // SL_SLICE_RECEIVER_NOT_IN_USE
    0x50000029: "Client stream id not found", // SL_CLIENT_STREAM_ID_NOT_FOUND
    0x5000002A: "Unknown ant port", // SL_UNKNOWN_ANT_PORT
    0x5000002B: "Invalid numeric value", // SL_INVALID_NUMERIC_VALUE
    0x5000002C: "Incorrect number of params", // SL_INCORRECT_NUM_PARAMS
    0x5000002D: "Bad field", // SL_BAD_FIELD
    0x5000002E: "No sunscription", // SL_NO_SUBSCRIPTION
    0x5000002F: "Unimplemented mode", // SL_UNIMPLEMENTED_MODE
    0x50000030: "Signal chain error", // SL_SIGNAL_CHAIN_ERROR
    0x50000031: "RF gain out of range", // SL_RFGAIN_OUT_OF_RANGE
    0x50000032: "Bad mode", // SL_BAD_MODE
    0x50000033: "Param out of range", // SL_PARAM_OUT_OF_RANGE
    0x50000034: "Bad meter", // SL_BAD_METER
    0x50000035: "Low level", // SL_LOW_LEVEL
    0x50000036: "Invalid meter", // SL_INVALID_METER
    0x50000037: "Terminate", // SL_TERMINATE
    0x50000038: "No command", // SL_NO_COMMAND
    0x50000039: "FFT FPS out of range", // SL_FFT_FPS_OUT_OF_RANGE
    0x5000003A: "Close client", // SL_CLOSE_CLIENT
    0x5000003B: "TXSC invalid tone index", // SL_TXSC_INVALID_TONE_INDEX
    0x5000003C: "Invalid TX antenna", // SL_INVALID_TX_ANTENNA
    0x5000003D: "TX not supported", // SL_TX_NOT_SUPPORTED
    0x5000003E: "Bad ADC source", // SL_BAD_ADC_SOURCE
    0x5000003F: "Bad cal table type", // SL_BAD_CAL_TABLE_TYPE
    0x50000040: "Bad cal table points", // SL_BAD_CAL_TABLE_POINTS
    0x50000041: "Cal table read fail", // SL_CAL_TABLE_READ_FAIL
    0x50000042: "Not ready to transmit", // SL_NOT_READY_TO_TRANSMIT
    0x50000043: "No transmitter", // SL_NO_TRANSMITTER
    0x50000044: "Invalid tune power", // SL_INVALID_TUNE_POWER
    0x50000045: "Uncalibrated power", // SL_UNCALIBRATED_POWER
    0x50000046: "Bite2 fault", // SL_BITE2_FAULT
    0x50000047: "Calibration write fail", // SL_CALIBRATION_WRITE_FAIL
    0x50000048: "Invalid RF power", // SL_INVALID_RF_POWER
    0x50000049: "Read empty cal table", // SL_READ_EMPTY_CAL_TABLE
    0x5000004A: "Invalid ADL5201 device", // SL_INVALID_ADL5201_DEVICE
    0x5000004B: "Invalid mic level", // SL_INVALID_MIC_LEVEL
    0x5000004C: "Invalid ALSA control name", // SL_INVALID_ALSA_CONTROL_NAME
    0x5000004D: "Invalid OSC index", // SL_INVALID_OSC_INDEX
    0x5000004E: "Invalid boolean", // SL_INVALID_BOOLEAN
    0x5000004F: "Invalid bias cal target", // SL_INVALID_BIAS_CAL_TARGET
    0x50000050: "Invalid PA class", // SL_INVALID_PA_CLASS
    0x50000051: "MLC init failure", // SL_MCL_INIT_FAILURE
    0x50000052: "Unexpected file size", // SL_UNEXPECTED_FILE_SIZE
    0x50000053: "File server busy", // SL_FILE_SERVER_BUSY
    0x50000054: "Invalid TX EQ stage", // SL_INVALID_TX_EQ_STAGE
    0x50000055: "Invalid RX EQ stage", // SL_INVALID_RX_EQ_STAGE
    0x50000056: "Invalid filter", // SL_INVALID_FILTER
    0x50000057: "Storage not initialized", // SL_STORAGE_NOT_INITIALIZED
    0x50000058: "PTT timeout", // SL_PTT_TIMEOUT
    0x50000059: "Invalid stream id", // SL_INVALID_STREAM_ID
    0x50000060: "No change ant in TX", // SL_NO_CHANGE_ANT_IN_TX
    0x50000061: "Invalid DSP alg for mode", // SL_INVALID_DSP_ALG_FOR_MODE
    0x50000062: "Invalid client", // SL_INVALID_CLIENT
    0x50000063: "Invalid frrequency", // SL_INVALID_FREQUENCY
    0x50000064: "No Ip adddress or Port number", // SL_NO_IP_OR_PORT
    0x50000065: "Invalid DAX channel", // SL_INVALID_DAX_CHANNEL
    0x50000066: "Invalid DAX IQ channel", // SL_INVALID_DAX_IQ_CHANNEL
    0x50000067: "Invalid DAX IQ rate", // SL_INVALID_DAX_IQ_RATE
    0x50000068: "Slice is locked", // SL_SLICE_IS_LOCKED
    0x50000069: "Frequency too low", // SL_FREQUENCY_TOO_LOW
    0x5000006A: "Full duplex not available", // SL_FULL_DUPLEX_NOT_AVAILABLE
    0x5000006B: "", // SL_DAXIQ_DUPLEX_NOT_AVAILABLE
    0x5000006C: "Invalid band for persistence", // SL_INVALID_BAND_FOR_PERSISTENCE
    0x5000006D: "Loop not valid for model", // SL_LOOP_NOT_VALID_FOR_MODEL
    0x5000006E: "Invalid client not pan", // SLM_INVALID_CLIENT_NOT_PAN
    0x5000006F: "No valid client", // SL_NO_VALID_CLIENT
    0x50000070: "Excess TX compression fail", // SL_EXCESS_TX_COMPRESSION_FAIL
    0x50000071: "No recorder data", // SL_NO_RECORDED_DATA
    0x50000072: "Bad ECO table type", // SL_BAD_ECO_TABLE_TYPE
    0x50000073: "Empty ECO table", // SL_EMPTY_ECO_TABLE
    0x50000074: "Full ECO table", // SL_FULL_ECO_TABLE
    0x50000075: "Bad ECO number", // SL_BAD_ECO_NUMBER
    0x50000076: "ECO not found", // SL_ECO_NOT_FOUND
    0x50000077: "No headless SLCS", // SL_NO_HEADLESS_SLCS
    0x50000078: "Invalid profile", // SL_INVALID_PROFILE
    0x50000079: "Invalid cmd while TX", // SL_INVALID_CMD_WHILE_XMIT
    0x5000007A: "CWX bad macro", // SL_CWX_BAD_MACRO
    0x5000007B: "CWX buffer overflow", // SL_CWX_BUFFER_OVERFLOW
    0x5000007C: "XVTR not found", // SL_XVTR_NOT_FOUND
    0x5000007D: "XVTR create fail", // SL_XVTR_CREATE_FAIL
    0x5000007E: "XVTR deleted", // SL_XVTR_DELETED
    0x5000007F: "Diversity ant mismatch", // SL_DIVERSITY_ANT_MISMATCH
    0x50000080: "Invalid database schema version", // SL_INVALID_DATABASE_SCHEMA_VERSION
    0x50000081: "Invalid waveform", // SL_INVALID_WAVEFORM
    0x50000082: "Response without command", // SL_RESPONSE_WITHOUT_COMMAND
    0x50000083: "Unable to send response", // SL_UNABLE_TO_SEND_RESPONSE
    0x50000084: "Invalid memory index", // SL_INVALID_MEMORY_INDEX
    0x50000085: "Invalid cmd for mode", // SL_INVALID_CMD_FOR_MODE
    0x50000086: "Lock not found", // SL_LOCK_NOT_FOUND
    0x50000087: "Keepalive fail", // SL_KEEPALIVE_FAIL
    0x50000088: "Remove client", // SL_REMOVE_CLIENT
    0x50000089: "Client closed socket", // SL_CLIENT_CLOSED_SOCKET
    0x5000008A: "Invalid ATU profile id", // SL_INVALID_ATU_PROFILE_ID
    0x5000008B: "Invalid ATU profile name", // SL_INVALID_ATU_PROFILE_NAME
    0x5000008C: "ATU profile name already exists", // SL_ATU_PROFILE_NAME_ALREADY_EXISTS
    0x5000008D: "Invalid einterlock", // SL_INVALID_EINTERLOCK
    0x5000008E: "Could not create audio client", // SL_COULD_NOT_CREATE_AUDIO_CLIENT
    0x5000008F: "Null pointer", // SL_NULL_POINTER
    0x50000090: "CWX invalid endex", // SL_CWX_INVALID_INDEX
    0x50000091: "CWX insert failed", // SL_CWX_INSERT_FAILED
    0x50000092: "Client disconnected by another client", // SL_CLIENT_DISCONNECTED_BY_ANOTHER_CLIENT
    0x50000093: "Bad NTP rate", // SL_BAD_NTP_RATE
    0x50000094: "Invalid IPV4 ip address", // SL_INVALID_IPV4_IP
    0x50000095: "Client disconnected by abort", // SL_CLIENT_DISCONNECTED_BY_ABORT
    0x50000096: "Invalid PTT cmd in CW message", // SL_INVALID_PTT_CMD_IN_CW_MESSAGE
    0x50000097: "USB serial number not found", // SL_USB_SERIAL_NUMBER_NOT_FOUND
    0x50000098: "Invalid cable type", // SL_INVALID_CABLE_TYPE
    0x50000099: "Invalid frequency range", // SL_INVALID_FREQUENCY_RANGE
    0x5000009A: "Exceeds max char limit", // SL_EXCEEDS_MAX_CHAR_LIMIT
    0x5000009B: "Invalid source type", // SL_INVALID_SOURCE_TYPE
    0x5000009C: "Invalid output type", // SL_INVALID_OUTPUT_TYPE
    0x5000009D: "Invalid BCD bit value", // SL_INVALID_BCD_BIT_VALUE
    0x5000009E: "Invalid BIT cable", // SL_INVALID_BIT_CABLE
    0x5000009F: "USB cable delete failed", // SL_USB_CABLE_DELETE_FAILED
    0x500000A0: "", // SL_USB_CABLE_CANT_CHANGE_INVALID_TYPE
    0x500000A1: "", // SL_CWX_UNTERMINATED_INLINE_CMD
    0x500000A2: "", // SL_CWX_INVALID_INLINE_CMD
    0x500000A3: "", // SL_INVALID_SUBSCRIPTION
    0x50001000: "Response unknown", // SL_RESP_UNKNOWN
    0x50001001: "SQL connection fail", // SL_MYSQL_CONNECTION_FAIL
    0x50001002: "SQL login fail", // SL_MYSQL_LOGIN_FAIL
    0x50001003: "SQL not connected", // SL_MYSQL_NOT_CONNECTED
    0x50001004: "SQL pcb already registered", // SL_MYSQL_PCB_ALREADY_REG
    0x50001005: "SQL pcb not registered", // SL_MYSQL_PCB_NOT_REGISTERED
    0x50001006: "SQL pcb serail number blank", // SL_MYSQL_PCB_SN_BLANK
    0x50001007: "SQL pcb serial number too long", // SL_MYSQL_PCB_SN_TOO_LONG
    0x50001008: "SQL mnemonic blank", // SL_MYSQL_MNEMONIC_BLANK
    0x50001009: "SQL mnemonic too long", // SL_MYSQL_MNEMONIC_TOO_LONG
    0x5000100A: "SQL pcb rev blank", // SL_MYSQL_PCB_REV_BLANK
    0x5000100B: "SQL pcb rev too long", // SL_MYSQL_PCB_REV_TOO_LONG
    0x5000100C: "SQL pcb model blank", // SL_MYSQL_PCB_MODEL_BLANK
    0x5000100D: "SQL pcb model too long", // SL_MYSQL_PCB_MODEL_TOO_LONG
    0x5000100E: "SQL bad test id", // SL_MYSQL_BAD_TESTID
    0x5000100F: "SQL part desig blank", // SL_MYSQL_PART_DESIG_BLANK
    0x50001010: "SQL sw name blank", // SL_MYSQL_SW_NAME_BLANK
    0x50001011: "SQL sw version blank", // SL_MYSQL_SW_VERSION_BLANK
    0x50001012: "SQL bom rev blank", // SL_MYSQL_BOM_REV_BLANK
    0x50001013: "SQL bom rev too long", // SL_MYSQL_BOM_REV_TOO_LONG
    0x50001014: "SQL bom blank", // SL_MYSQL_BOM_BLANK
    0x50001015: "SQL bom too long", // SL_MYSQL_BOM_TOO_LONG
    0x50001016: "SQL model blank", // SL_MYSQL_MODEL_BLANK
    0x50001017: "SQL model too long", // SL_MYSQL_MODEL_TOO_LONG
    0x31000001: "Service", // SLM_W_SERVICE
    0x31000002: "No transmitter", // SLM_W_NO_TRANSMITTER
    0x31000003: "Interlock", // SLM_W_INTERLOCK
    0x31000004: "Nothing to send", // SL_W_NOTHING_TO_SEND
    0x31000005: "FPGA temperature", // SLM_W_FPGA_TEMP_WARN
    0x31000007: "CWX no more", // SL_W_CWX_NO_MORE
    0x31000008: "Default profile", // SLM_W_DEFAULT_PROFILE
    0x31000009: "ATU max power interference", // SL_W_ATU_MAX_POWER_INTERFERENCE
    0x10000001: "Client connected", // SLM_I_CLIENT_CONNECTED
    0x10000002: "Unknown client", // SLM_I_UNKNOWN_CLIENT
    0x10000003: "CWX Nothing to erase" // SL_I_CWX_NOTHING_TO_ERASE
]
