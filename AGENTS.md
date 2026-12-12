# AGENTS.md - BoneIO Project Guide

## Project Overview
BoneIO is an IoT home automation system built on ESP32 microcontrollers running ESPHome firmware. It integrates with Shelly smart switches for centralized light control and implements complex multi-button logic for residential lighting scenarios.

## Architecture

### Core Components
- **ESP32 Devices**: Multiple ESP32 boards configured with ESPHome YAML
  - `boneIO_32_10.yaml`: Main light controller with packet transport for Shelly integration
  - `boneIO_dl_01.yaml` & `boneIO_dl_02.yaml`: Dimmer LED controllers
  - All devices use LAN8720 Ethernet with specific GPIO pin mappings (GPIO23/GPIO18 for MDC/MDIO)

- **Shelly Integration**: Remote smart switches controlled via HTTP RPC
  - IP addresses stored in global arrays (e.g., `shelly_ips` in `boneIO_32_10.yaml`)
  - Communication via HTTP GET requests: `/rpc/Switch.Set?id=0&on=true|false`
  - State tracking in parallel arrays (`shelly_state`)

- **Packet Transport Protocol**: Custom UDP-based communication layer
  - Encryption with shared secrets (e.g., `JAG_BONEIO1_KEY`)
  - Supports rolling code (currently disabled)
  - Used to sync binary sensor states between devices

### Key Data Flows
1. **Button Press → Action**: Button events trigger multi-click detection → script execution with switch name and press type
2. **Local Lighting**: Direct light control via scripts (LED brightness control in dimmer devices)
3. **Remote Control**: BoneIO sends HTTP RPC to Shelly switches, polls state with `shelly_check_state` scripts

## Critical Patterns

### Multi-Click Detection
Defined in `on-multi-click.yaml`, timing logic distinguishes:
- **SP** (Short Push): ≤1s
- **LP** (Long Push): ≥1s, <3s
- **VLP** (Very Long Push): ≥3s

Each timing triggers script execution with parameters `sn` (switch name) and `pt` (push type).

### Script Execution Model
Scripts use ESPHome's lambda-based parameter passing:
```yaml
script.execute:
  id: script_name
  sn: "switch_name"
  pt: "SP|LP|VLP|OP"  # OP = operational/default
```

### Lighting Control
- Local lights: `light::LightState` manipulation via lambda (brightness 0.0-1.0)
- Remote lights: HTTP RPC to Shelly endpoints
- State management: Published via `text_sensor.template` (IDs like `led_state_hall`)

## Device Configuration Details

### Common Settings
- **Board**: `esp32dev` or `nodemcu-32s`
- **Framework**: `esp-idf` (not Arduino)
- **Network**: Ethernet with NTP time sync to Polish servers
- **OTA**: Web server on port 80 with `local: true`
- **Timezone**: `Europe/Warsaw`

### Essential GPIO Mappings
```
Ethernet: MDC=GPIO23, MDIO=GPIO18, CLK=GPIO0 (external), Power=GPIO16
PCF8574 expander: I2C address 0x38 for input switching
```

### External Dependencies
- `boneIO-eu/esphome-LM75@main`: Temperature sensor component
- `boneIO-eu/esphome` v1.7.1: Device packages (serial_no, dimmer configs)

## File Organization

- **`jagodowa/`**: Instance-specific configurations for "Jagodowa" location
  - `*_32_10.yaml`, `*_dl_01.yaml`, `*_dl_02.yaml`: Device configurations
  - `shelly_common.yaml`: Shared Shelly control scripts
  - `shelly.yaml`: Global Shelly IP/state definitions
  - `scenariusz.txt`: Polish specification of lighting scenarios (ref for understanding button-to-light mappings)
  - `on-multi-click.yaml`: Reusable multi-click timing template
  - `note.txt`: MAC addresses, IP assignments, TODO tracking

- **`shelly_client.http`**: REST testing endpoint (HTTP RPC examples for Shelly API)

## Workflows

### Adding a New Lighting Scenario
1. Document requirements in `scenariusz.txt` (Polish convention)
2. Create script in target device YAML with switch name and push type parameters
3. Define button bindings to call script with appropriate push type
4. For Shelly control, add binary sensor to `packet_transport` and call `shelly_on_off` script

### Debugging Device Communication
- Check `shelly_client.http` for RPC endpoint patterns
- HTTP status codes: 200 = success, otherwise logged but state not updated
- JSON parsing happens in lambda callbacks on response
- Use `ESP_LOGI()` logging macro (visible in device logs)

### Encryption & Security
- Each device pair has unique encryption key (e.g., `JAG_BONEIO1_KEY` vs `JAG_BONEIO2_KEY`)
- Keys configured in `packet_transport` section
- Rolling code disabled by default (modify `rolling_code_enable` if needed)

## Conventions

- **Naming**: Device identifiers use serial prefixes (`esp`, `dim`) + MAC suffix
- **State Representation**: Text states like `"OFF"`, `"ON_15"`, `"ON_100"` for brightness levels
- **Parameters**: Scripts consistently use `sn` for switch name, `pt` for push type, language-neutral identifiers
- **Configuration Language**: YAML with ESPHome-specific features (lambdas, substitutions, packages)

## Common Tasks

| Task | Location | Notes |
|------|----------|-------|
| Configure new device | `jagodowa/new_device.yaml` | Mirror from existing device, update substitutions, board type |
| Add button logic | Device YAML `script:` section | Use `pt` parameter to distinguish push types |
| Control Shelly | `shelly_common.yaml` | Use `shelly_on_off(index, bool)` for control, `shelly_check_state(index)` for polling |
| Modify timing | `on-multi-click.yaml` | Change `ON for at least X` or `ON for at most X` durations |
| Update encryption keys | Device YAML `packet_transport:` section | Change `encryption:` values; update all communicating devices |

