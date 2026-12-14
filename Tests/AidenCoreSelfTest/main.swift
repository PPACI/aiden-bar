import AidenCore
import Foundation

func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

// 1. Decode live v2 device payload + mL->L conversion + live state overrides
let deviceJSON = """
{
  "id": "dev-1",
  "displayName": "Aiden",
  "firmwareVersion": "1.5.16",
  "isConnected": true,
  "brewing": true,
  "heaterOn": true,
  "pumpOn": true,
  "lidClosed": true,
  "carafePresent": false,
  "singleBrewBasketPresent": true,
  "batchBrewBasketPresent": false,
  "showerHeadPresent": false,
  "missingWater": false,
  "ibSelectedProfileId": "p0",
  "ibWaterQuantity": 150,
  "totalBrewingCycles": 15,
  "totalWaterVolumeL": 8511,
  "version": 380,
  "state": {
    "value": "p1",
    "error": null,
    "lid_closed": true,
    "missing_water": false,
    "carafe_present": false,
    "shower_head_present": true,
    "single_brew_basket_present": true,
    "batch_brew_basket_present": false
  }
}
"""
let dev = try JSONDecoder().decode(DeviceState.self, from: Data(deviceJSON.utf8))
expect(dev.brewPhase == .pulse1, "expected pulse1")
expect(dev.isActivelyBrewing, "expected actively brewing")
expect(dev.basketKind == .singleServe, "expected singleServe basket")
expect(dev.authoritativeShowerHeadPresent, "expected live shower_head_present=true")
expect(abs((dev.totalWaterLiters ?? 0) - 8.511) < 1e-6, "expected 8.511 L")

// 2. Profile validation
let validProfile = CoffeeProfile(title: "V60", ratio: 18.0)
try ProfileValidator.validate(validProfile)

do {
    try ProfileValidator.validate(CoffeeProfile(title: "Café V60", ratio: 18.0))
    expect(false, "accented title must fail")
} catch ValidationError.invalidTitle {
    // expected
}

do {
    try ProfileValidator.validate(CoffeeProfile(title: "Bad", ratio: 18.0, ssPulsesNumber: 3, ssPulseTemperatures: [93.0, 91.0]))
    expect(false, "mismatched pulse count must fail")
} catch ValidationError.pulseCountMismatch {
    // expected
}

// 3. Safety checks
let readyJSON = """
{
  "id": "dev-1",
  "firmwareVersion": "1.5.16",
  "isConnected": true,
  "brewing": false,
  "lidClosed": true,
  "singleBrewBasketPresent": true,
  "missingWater": false,
  "cleaning": false,
  "rinsing": false,
  "state": null
}
"""
let readyDev = try JSONDecoder().decode(DeviceState.self, from: Data(readyJSON.utf8))
expect(StartSafetyChecker.blockingReasons(for: readyDev).isEmpty, "ready device should have 0 blocking reasons")

let unsafeJSON = """
{
  "id": "dev-1",
  "firmwareVersion": "1.4.0",
  "isConnected": true,
  "brewing": false,
  "lidClosed": false,
  "batchBrewBasketPresent": true,
  "carafePresent": false,
  "missingWater": true,
  "state": null
}
"""
let unsafeDev = try JSONDecoder().decode(DeviceState.self, from: Data(unsafeJSON.utf8))
expect(StartSafetyChecker.blockingReasons(for: unsafeDev).count == 4, "unsafe device should report 4 blocking reasons")

// 4. Target temperature mapping for live monitor samples
let sample = TelemetrySample(device: dev, activeProfile: validProfile)
expect(sample.targetTemperatureC == 93.0, "pulse_1 target temp should be 93.0")

print("ALL 4 AIDENCORE SELF-TESTS PASSED!")
