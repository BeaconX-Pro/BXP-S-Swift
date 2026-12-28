# BXP-S iOS Software Development Kit Guide

* This SDK only support devices based on BXP-S series, include L03/M1P/M5/S05T/DL002/BXP-S-A/DL001.

## Design instructions

* We divide the communications between SDK and devices into two stages: Scanning stage, Connection stage.For ease of understanding, let’s take a look at the related classes and the relationships between them.

`MKBXSCentralManager`：global manager, check system’s bluetooth status, listen status changes, the most important is scan and connect to devices;

`MKBXSInterface`: When the device is successfully connected, the device data can be read through the interface in `MKBXSInterface `;

`MKBXSInterface+Config`: When the device is successfully connected, you can configure the device data through the interface in `MKBXSInterface+Config `;

`MKBXSBaseBeacon`: advertisement data model of the scanned BXP-S devices;


## Scanning Stage

in this stage, `MKBXSCentralManager` will scan and analyze the advertisement data of BXP-S devices.

```swift
MKBXSCentralManager.shared.delegate = self

func mk_bxs_receiveBeacon(_ beaconList: [MKBXSBaseBeacon]) {
    // beaconList contains the parsed advertisement data of the scanned devices.
}
```


## Connection Stage

The device broadcast information includes whether a password is required when connecting. Call `readNeedPassword` before connecting: the success callback returns a dictionary, `state == "00"` means the device does not need a password, otherwise a password is required.

1.Enter the password to connect, then call the following method to connect:
`connect(peripheral:password:sucBlock:failedBlock:)`
2.You do not need to enter a password to connect, call the following method to connect:
`connect(peripheral:sucBlock:failedBlock:)`


# Get Started

### Development environment:

* Xcode 16+, due to the DFU Framework based on Swift, so please use a high version of Xcode to develop;
* iOS18, we limit the minimum iOS system version to 18.0；

## Installation

This repository ships the SDK through Swift Package Manager. The package exposes
**only the SDK** (`MKBXPSSensorSDK`); the example App in this repository is for
demonstration only and is not part of the package.

The binary `MKBXPSSwiftProject/blelib.xcframework` is declared as a `.binaryTarget`
inside `Package.swift`, so it is delivered together with the package — an
integrator does **not** need to drag the framework into the project manually.

Add the package to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/BeaconX-Pro/BXP-S-Swift.git", branch: "main")
]
```

and add the product to your target:

```swift
.target(
    name: "YourApp",
    dependencies: [
        .product(name: "MKBXPSSensorSDK", package: "MKBXPSSensorSDK")
    ]
)
```

Or in Xcode: File → Add Packages... and enter
`https://github.com/BeaconX-Pro/BXP-S-Swift.git`, then select the
`MKBXPSSensorSDK` library.

The package pulls in its own dependencies (`MKSwiftBleModule`, `MKBaseSwiftModule`)
and links `CoreBluetooth` automatically. It is built with **Default Actor Isolation =
MainActor**, so a Swift 6.2 toolchain (Xcode 26.2+) is required on the integration side.
Then import the SDK:

```swift
import MKBXPSSensorSDK
```

## Start Developing

### Get sharedInstance of Manager

First of all, the developer should get the sharedInstance of Manager:

```swift
let manager = MKBXSCentralManager.shared
```

#### 1.Start scanning task to find devices around you,please follow the steps below:

* 1.Set the scan delegate and complete the related delegate methods.

```swift
manager.delegate = self
```

* 2.you can start the scanning task in this way:

```swift
manager.startScan()
```

* 3.at the sometime, you can stop the scanning task in this way:

```swift
manager.stopScan()
```

#### 2.Connect to device

The `MKBXSCentralManager ` contains the method of connecting the device.

```swift
/// Read whether the device needs a password before connecting.
/// The success callback returns a dictionary, "state" == "00" means no password is required.
manager.readNeedPassword(peripheral: peripheral) { result in
    let state = result["state"] as? String ?? ""
} failedBlock: { error in
}
```

```swift
/// Connect device function
/// - Parameters:
///   - peripheral: peripheral
///   - password: Device connection password, no more than 16 ASCII characters
///   - sucBlock: Success callback
///   - failedBlock: Failure callback
manager.connect(peripheral: peripheral,
                password: password) { peripheral in
} failedBlock: { error in
}
```

```swift
/// Connect device function without password.
/// - Parameters:
///   - peripheral: peripheral
///   - sucBlock: Success callback
///   - failedBlock: Failure callback
manager.connect(peripheral: peripheral) { peripheral in
} failedBlock: { error in
}
```

If you want to upgrade the device firmware, connect the device in DFU mode:

```swift
manager.dfuConnect(peripheral: peripheral) { peripheral in
} failedBlock: { error in
}
```

#### 3.Get State

Through the manager, you can get the current Bluetooth status of the mobile phone, and the connection status of the device. If you want to monitor the changes of these two states, you can register the following notifications to achieve:

* When the Bluetooth status of the mobile phone changes，<font color=#FF0000 face="黑体">`mk_bxs_centralManagerStateChangedNotification`</font> will be posted.You can get status in this way:

```swift
NotificationCenter.default.addObserver(self,
                                       selector: #selector(centralManagerStateChanged),
                                       name: .mk_bxs_centralManagerStateChanged,
                                       object: nil)

@objc private func centralManagerStateChanged() {
    let status = MKBXSCentralManager.shared.centralStatus()
    // MKBXSCentralManagerStatus.enable / .unable
}
```

* When the device connection status changes， <font color=#FF0000 face="黑体"> `mk_bxs_peripheralConnectStateChangedNotification` </font> will be posted.You can get the status in this way:

```swift
NotificationCenter.default.addObserver(self,
                                       selector: #selector(connectStateChanged),
                                       name: .mk_bxs_peripheralConnectStateChanged,
                                       object: nil)

@objc private func connectStateChanged() {
    let status = MKBXSCentralManager.shared.connectStatus
    // MKBXSCentralConnectStatus.unknown / .connecting / .connected / .connectedFailed / .disconnect
}
```

#### 4.Monitoring device disconnect reason.

Register for <font color=#FF0000 face="黑体"> `mk_bxs_deviceDisconnectTypeNotification` </font> notifications to monitor data.

```swift
NotificationCenter.default.addObserver(self,
                                       selector: #selector(disconnectTypeNotification(_:)),
                                       name: .mk_bxs_deviceDisconnectType,
                                       object: nil)

@objc private func disconnectTypeNotification(_ note: Notification) {
    let type = note.userInfo?["type"] as? String ?? ""
    /*
     02: Modify password success, the device disconnects.
     03: Factory reset success, the device disconnects.
     04: The device is powered off.
     */
}
```

#### 5.Monitor sensor data

When the device is connected, you can enable the sensor data monitoring through the following methods. All of them return whether the notification is enabled successfully.

```swift
manager.notifyThreeAxisData(true)
manager.notifyHallSensorData(true)
manager.notifyTHSensorData(true)
manager.notifyRecordTHData(true)
manager.notifyAbnormalPointInterval(true)
```

The data is posted through the following notifications:

| Notification | userInfo |
| --- | --- |
| `mk_bxs_receiveThreeAxisData` | `xData`, `yData`, `zData` |
| `mk_bxs_receiveHallSensorStatusChanged` | `content` |
| `mk_bxs_receiveHTData` | `temperature`, `humidity` |
| `mk_bxs_receiveRecordHTData` | `content` |
| `mk_bxs_receiveAbnormalCheckpointInterval` | `content` |

```swift
NotificationCenter.default.addObserver(self,
                                       selector: #selector(receiveThreeAxisData(_:)),
                                       name: .mk_bxs_receiveThreeAxisData,
                                       object: nil)

@objc private func receiveThreeAxisData(_ note: Notification) {
    let x = note.userInfo?["xData"] as? String ?? ""
    let y = note.userInfo?["yData"] as? String ?? ""
    let z = note.userInfo?["zData"] as? String ?? ""
}
```

#### 6.Disconnect device

```swift
manager.disconnect()
```

# Change log

* 20261210 first version;
