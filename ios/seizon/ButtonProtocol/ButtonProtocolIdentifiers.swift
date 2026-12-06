//
//  ButtonProtocolIdentifiers.swift
//  seizon
//

import CoreBluetooth

enum ButtonProtocolIdentifiers {

    static let service = CBUUID(string: "5A1E0000-6B7C-4D2E-9F3A-1C2B3D4E5F60")
    static let deviceInformation = CBUUID(string: "5A1E0001-6B7C-4D2E-9F3A-1C2B3D4E5F60")
    static let callCommand = CBUUID(string: "5A1E0002-6B7C-4D2E-9F3A-1C2B3D4E5F60")
    static let callStatus = CBUUID(string: "5A1E0003-6B7C-4D2E-9F3A-1C2B3D4E5F60")
    static let buttonEvent = CBUUID(string: "5A1E0004-6B7C-4D2E-9F3A-1C2B3D4E5F60")

    static let characteristics = [deviceInformation, callCommand, callStatus, buttonEvent]
}
