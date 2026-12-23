Various utility shell scripts 
=============================

You will find in this `scripts` folder various utility shell scripts to:

- create logical devices on the gateway to be able to receive data from physical sensor devices
- delete logical devices
- configure the gateway frequency band and the LoRa Spreading Factor (for single-channel)
- configure the gateway to push data to TheThingNetwork (see this [README](https://github.com/CongducPham/PEPR_AgriFutur/blob/main/Gateway/scripts/single_chan_pkt_fwd/README-run-as-pkt-forwarder-to-TTN.md)), instead of storing locally the sensor data
- push fake data to device/sensor for testing purposes
- backup & restore sensor data
- etc.

Many of these scripts are called at boot to perform a number of pre-defined configurations at boot. You can read this [README](https://github.com/CongducPham/PEPR_AgriFutur/blob/main/Gateway/boot/README.md) that explains how a customized configuration of sensor devices can be setup at boot.  

Scripts to create logical devices
--------------

To create logical devices, `create_full_xxxxx_device_with_dev_addr.sh` scripts take care of creating the basic logical device structure on the gateway. You can look at these script to better understand the json structure to store device and sensor information, as well as associated meta data that are used to manage devices and sensors.

These scripts are usually called from higher level user scripts `create_new_xxxxx.sh`. For instance `create_full_capacitive_device_with_dev_addr.sh` creates a logical device to receive from a physical sensor device with a capacitive soil moisture sensor. It is called by `create_new_capacitive.sh` script which adds to the newly created logical device additional logical sensors (e.g. a sensor channel to receive from a soil temperature sensor, if any, and a logical channel to receive the battery voltage). The basic version of these scripts assign a default LoRaWAN device address according to the main device type, e.g. soil capacitive, soil tensiometer, CO2, etc, that matches the default assigned address used in the `Generic_Simple_Sensor_Node` Arduino code. The LoRaWAN NwkSKey and AppSKey are also set to their default values used in the Arduino code.

`common.sh` is used by these scripts and implements functions that are commonly used. Currently, there are the following logical device creation scripts:

#### `create_new_capacitive.sh`

	> ./create_new_capacitive.sh 1 AA

To create a device with a soil capacitive sensor named `CAPACITIVE_1` with address `0x26011DAA`. To work out-of-the-box with the `Generic_Simple_Sensor_Node` Arduino code, it is recommended to use AA, AB, AC, etc. for capacitive devices.

#### `create_new_tensiometer.sh`

	> ./create_new_tensiometer.sh 1 B1

to create a device with a soil tensiometer sensor named `TENSIOMETER_1` with address `0x26011DB1`. To work out-of-the-box with the `Generic_Simple_Sensor_Node` Arduino code, it is recommended to use B1, B2, B3, etc. for tensiometer devices. 

#### `create_new_2tensiometer.sh`

	> ./create_new_2tensiometer.sh 1 B1

to create a device with 2 soil tensiometer sensors named `2TENSIOMETER_1` with address `0x26011DB1`. It is also advised for devices with 2 tensiometer sensors to use B1, B2, B3, etc. However, you can decide whether indexes for `2TENSIOMETER` devices are following those of `TENSIOMETER` devices or not, i.e. `TENSIOMETER_1` then `2TENSIOMETER_2` or `TENSIOMETER_1` then `2TENSIOMETER_1`.

#### `create_new_air_temp_hum.sh`

	> ./create_new_air_temp_hum.sh 1 C1

to create a device with an ambient air temperature/humidity sensor named `AIR_TEMP_HUM_1` with address `0x26011DC1`. To work out-of-the-box with the `Generic_Simple_Sensor_Node` Arduino code, it is recommended to use C1, C2, C3, etc. for ambient air temperature/humidity devices. 

#### `create_new_soil_temp.sh`

	> ./create_new_soil_temp.sh --nb-temp 2 1 D1

to create a device with soil temperature sensors (DS18B20 probes). The `--nb-temp` option is mandatory and gives the number of soil temperature probes, which can be 2 or 3:

- `--nb-temp 2` creates a device named `2SOIL_TEMP_1`, of type `2soil_temp`, with address `0x26011DD1`
- `--nb-temp 3` creates a device named `3SOIL_TEMP_1`, of type `3soil_temp`, with address `0x26011DD1`

For instance:

	> ./create_new_soil_temp.sh --nb-temp 3 1 D1

The probes use the LPP channels 5, 10 and 11, in this order (the third channel is only created with `--nb-temp 3`). To work out-of-the-box with the `Generic_Simple_Sensor_Node` Arduino code, it is recommended to use D1, D2, D3, etc. for soil temperature devices. You can decide whether indexes for `3SOIL_TEMP` devices are following those of `2SOIL_TEMP` devices or not, i.e. `2SOIL_TEMP_1` then `3SOIL_TEMP_2` or `2SOIL_TEMP_1` then `3SOIL_TEMP_1`. The Home Assistant blocks that are used are `conf_block_2soil_temp.yaml`/`view_block_2soil_temp.yaml` or `conf_block_3soil_temp.yaml`/`view_block_3soil_temp.yaml`.

`--nb-temp` can be placed anywhere on the command line and can be combined with all the other options of the `create_new_xxxxx.sh` scripts (`--dev-id`, `--no-init`, `--no-delete`, `--dry-run`, `--dev-full-addr`/`--appskey`/`--nwkskey`, `--dev-eui`).

#### `create_new_2soil_temp.sh` and `create_new_3soil_temp.sh`

	> ./create_new_2soil_temp.sh 1 D1
	> ./create_new_3soil_temp.sh 1 D1

These 2 scripts are now one-line wrappers around `create_new_soil_temp.sh`: `create_new_2soil_temp.sh` simply runs `create_new_soil_temp.sh --nb-temp 2` and `create_new_3soil_temp.sh` simply runs `create_new_soil_temp.sh --nb-temp 3`, passing all the other parameters unchanged. They are kept for compatibility with existing scripts that call them (e.g. the `boot/*/gw-auto-config.sh` boot configurations or `restore_device_sensor_values.sh`), so these continue to work without any change. They create exactly the same devices as before (same name, same type, same LPP channels, same HA blocks). For new deployments, you can use either form, the following 2 commands being equivalent:

	> ./create_new_3soil_temp.sh 1 D1
	> ./create_new_soil_temp.sh --nb-temp 3 1 D1

#### `create_new_co2_temp_hum.sh`

	> ./create_new_co2_temp_hum.sh 1 E1

to create a device with a CO2 sensor (usually air temperature and humidity are also measured; this is the case for the Sensirion SCD30/40) named `CO2_1` with address `0x26011DE1`. To work out-of-the-box with the `Generic_Simple_Sensor_Node` Arduino code, it is recommended to use E1, E2, E3, etc. for devices with a CO2 sensor.

#### `create_new_hydrascout.sh`

	> ./create_new_hydrascout.sh --nb-segment 4 1 F1

to create a device with a HydraScout 4-segment soil probe named `4HYDRASCOUT_1`, of type `4hydrascout`, with address `0x26011DF1`. The `--nb-segment` option is mandatory and gives the number of segments of the HydraScout probe, from 1 to 4. The device name and type follow the number of segments: `1HYDRASCOUT_1`/`1hydrascout`, `2HYDRASCOUT_1`/`2hydrascout`, `3HYDRASCOUT_1`/`3hydrascout` or `4HYDRASCOUT_1`/`4hydrascout`.

	> ./create_new_hydrascout.sh --nb-segment 2 2 F2

creates a 2-segment HydraScout device named `2HYDRASCOUT_2` with address `0x26011DF2`.

Each segment provides one soil humidity and one soil temperature logical sensor. The LPP channels have been chosen to match those used by the other soil humidity and soil temperature sensors, segment 1 first:

| Segment | Soil humidity | Soil temperature |
|---------|---------------|------------------|
| 1       | channel 0     | channel 5        |
| 2       | channel 2     | channel 10       |
| 3       | channel 13    | channel 11       |
| 4       | channel 14    | channel 12       |

Only the channels of the requested segments are created. A logical sensor for the battery voltage (`analogInput_6`) is also added. To work out-of-the-box with the `Generic_Simple_Sensor_Node` Arduino code, it is recommended to use F1, F2, F3, etc. for HydraScout devices. The Home Assistant blocks that are used are `conf_block_Nhydrascout.yaml`/`view_block_Nhydrascout.yaml`, where N is the number of segments (e.g. `conf_block_4hydrascout.yaml`).

As for `create_new_soil_temp.sh`, `--nb-segment` can be placed anywhere on the command line and can be combined with all the other options of the `create_new_xxxxx.sh` scripts.

#### `create_new_loracam_.sh`

	> ./create_new_loracam.sh 2DAA 2EAA

to create a LoRaCAM-AI device named `LoRaCAM_AI_DEV_2DAA` with address `0x26012DAA` that will receive the image packets and a virtual device named `LoRaCAM_AI_STATS_2EAA` with address `0x26012EAA` that will receive the statistics about the last image transmission. See this [README](https://github.com/CongducPham/PEPR_AgriFutur/blob/main/Gateway/scripts/loracam-ai/README.md) for more information about this very specific device. To work out-of-the-box with the `LoRaCAM-AI` ESP32S3 Arduino code, it is recommended to use 2DAA, 2DAB, 2DAC, ... for the LoRaCAM-AI device itself and 2EAA, 2DAB, 2DAC, ... for the virtual statistic device.

**Note**: if you dynamically call these scripts from command line to create new devices, you should use the `sudo` command:

	> sudo ./create_new_capacitive.sh 1 AA

Fully customized device
------

There is the possibility to set the device LoRaWAN address, NwkSKey and AppSKey to arbitrary values. All the previously listed `create_new_xxxxx.sh` scripts (except for `create_new_loracam_.sh`) can take 3 additional parameters to indicate the full LoRaWAN device address, the NwkSKey and the AppSKey. 

	> sudo ./create_new_capacitive.sh 1 --dev-full-addr 260B4515 --appskey BEB72ECC54873DAB0AEE5478ADAB41B7 --nwkskey 262060AA21142DAF8D05902C54F34C58

For `create_new_soil_temp.sh` and `create_new_hydrascout.sh`, do not forget the mandatory `--nb-temp` or `--nb-segment` option:

	> sudo ./create_new_hydrascout.sh --nb-segment 4 1 --dev-full-addr 260B4515 --appskey BEB72ECC54873DAB0AEE5478ADAB41B7 --nwkskey 262060AA21142DAF8D05902C54F34C58

**OTAA device**: Devices built with the PCBv5 with a RAK3172 LoRaWAN radio module can use Over-The-Air-Activation (OTAA) method to get their device LoRaWAN address, NwkSKey and AppSKey from a Network Server (e.g. TTN or Chirpstack). To create device that are OTAA-enabled, refer to this specific [README_OTAA](https://github.com/CongducPham/PEPR_AgriFutur/blob/main/Gateway/scripts/README_OTAA.md).

Dry run
-------

All the `create_new_xxxxx.sh` scripts accept a `--dry-run` parameter that only prints what would be done, without creating any device:

	> ./create_new_soil_temp.sh --nb-temp 3 1 D1 --dry-run
	> ./create_new_hydrascout.sh --nb-segment 4 1 F1 --dry-run
	> ./create_new_tensiometer.sh 1 B1 --dry-run
	
```
--> DRY RUN mode for testing, nothing is created
Last byte of device address: B1 ok
--> calling create_full_tensiometer_device_with_dev_addr.sh TENSIOMETER_1 B1 --dry-run
--> DRY RUN mode for testing, nothing is created
Last byte of device address: B1 ok
--> DRY RUN: would create device TENSIOMETER_1 with
{
  "actuators":[],
  
  "name":"TENSIOMETER_1",
  "meta":
  {
    "model":"WM200",
    "type":"tensiometer"
  },
  "sensors":[{
    "id":"temperatureSensor_0",
    "kind":"",
    "meta":
    {
      "xlppChan":0,
      "createdBy":"wazigate-lora",
      "kind":"centibars from WM200",
      "model":"WM200",
      "type":"tensiometer","sensor_dry_max":124,"sensor_wet_max":0,"sensor_n_interval":6,"value_index":0
    },
    "name":"Soil Humidity Sensor",
    "quantity":"",
    "time":"2026-12-23T14:56:21.853+01:00",
    "unit":""
  },{
    "id":"temperatureSensor_1",
    "kind":"",
    "meta":
    {
      "xlppChan":1,
      "createdBy":"wazigate-lora",
      "kind":"scaled value from WM200 real=x10",
      "model":"WM200",
      "type":"tensiometer","sensor_dry_max":18000,"sensor_wet_max":0,"sensor_n_interval":6,"value_index":0
    },
    "name":"Soil Humidity Sensor",
    "quantity":"",
    "time":"2026-12-23T14:56:21.853+01:00",
    "unit":""
  }]}
device 64425c0068f31909357de7c8
		name: TENSIOMETER_1
--> Make it LoRaWAN
Configure for ABP, devAddr 26011DB1, devEUI AA555A0026011DB1, profile WaziDev
--> Add value 255 to temperatureSensor_0
--> Add value 3276 to temperatureSensor_1
--> Set {"value_index":5} for temperatureSensor_0
--> Set {"value_index":5} for temperatureSensor_1
--> created device is 64425c0068f31909357de7c8
--> calling create_only_temperature_sensor.sh 64425c0068f31909357de7c8
--> calling create_only_voltage_monitor_sensor.sh 64425c0068f31909357de7c8
--> Add value -99 to temperatureSensor_5
--> Add value -1 to analogInput_6
--> DRY RUN: skip HA configuration (would create packages/tensiometer_1_b1.yaml from conf_block_tensiometer.yaml)
```

Create you own device creation scripts
------

You can take example from all these scripts to create your own scripts, according to your needs. `common.sh` is used by these scripts and implements functions that are commonly used. You may have a look at `common.sh` code.

Integration into Home Assistant dashboard
--------------

First, read the [README](https://github.com/CongducPham/PEPR_AgriFutur/blob/main/Gateway/homeassistant/README.md) associated to Home Assistant.

Each time a new device is created on the gateway to match a physical deployed device, the device creation script also add the required configuration to integrate the newly created device to the HA configuration and dashboard, in an incremental manner.

We use the [`package` functionality](https://www.home-assistant.io/docs/configuration/packages/) of HA to dynamically and incrementally generate a new HA configuration. The HA `configuration.yaml` file is therefore never modified and its content is simply:

```
# Loads default set of integrations. Do not remove.
default_config:

# Load frontend themes from the themes folder
frontend:
  themes: !include_dir_merge_named themes

# Text to speech
tts:
  - platform: google_translate

homeassistant:
  packages: !include_dir_named packages
  
lovelace:
  mode: yaml
```

Each device will be integrated into HA by adding a YAML file for the device. With the package functionality, these YAML configuration files are placed in the `packages` folder of the HA installation tree. For instance, you can have in `/opt/homeassistant/config/packages` folder many devices as illustrated below (see [packages folder](https://github.com/CongducPham/PEPR_AgriFutur/tree/main/Gateway/homeassistant/packages)):

```
pi@wazigate:~/homeassistant/packages $ cd /opt/homeassistant/config/packages/
pi@wazigate:/opt/homeassistant/config/packages $ ls -l
total 84
-rw-r--r-- 1 pi   pi    637 Mar  6 19:03 2soil_temp_1_d1.yaml
-rw-r--r-- 1 pi   pi    682 Mar  6 19:03 2soil_temp_3_d3.yaml
-rw-r--r-- 1 pi   pi   3545 Mar  6 19:03 2tensiometer_2_b2.yaml
-rw-r--r-- 1 pi   pi   3560 Mar  6 19:03 2tensiometer_4_b4.yaml
-rw-r--r-- 1 pi   pi    816 Mar  6 19:03 3soil_temp_2_d2.yaml
-rw-r--r-- 1 pi   pi    882 Mar  6 19:03 3soil_temp_4_d4.yaml
-rw-r--r-- 1 pi   pi    859 Mar  6 19:03 air_temp_hum_1_c1.yaml
-rw-r--r-- 1 pi   pi    841 Mar  6 19:03 air_temp_hum_2_c2.yaml
-rw-r--r-- 1 pi   pi   1808 Mar  6 19:03 capacitive_1_aa.yaml
-rw-r--r-- 1 pi   pi   1808 Mar  6 19:03 capacitive_2_ab.yaml
-rw-r--r-- 1 pi   pi   1809 Mar  6 19:03 capacitive_3_ac.yaml
-rw-r--r-- 1 pi   pi   1809 Mar  6 19:03 capacitive_4_ad.yaml
-rw-r--r-- 1 pi   pi   1809 Mar  6 19:03 capacitive_5_ae.yaml
-rw-r--r-- 1 pi   pi    946 Mar  6 19:03 co2_1_e1.yaml
-rw-r--r-- 1 pi   pi    950 Mar  6 19:03 co2_2_e2.yaml
-rw-r--r-- 1 pi   pi   1191 Mar  6 19:03 loracam_ai_stats_2eaa.yaml
-rw-r--r-- 1 pi   pi   1168 Mar  6 19:03 loracam_ai_stats_2eab.yaml
-rw-r--r-- 1 pi   pi   1977 Mar  6 19:03 tensiometer_1_b1.yaml
-rw-r--r-- 1 pi   pi   1978 Mar  6 19:03 tensiometer_3_b3.yaml
-rw-r--r-- 1 pi   pi   1989 Mar  6 19:03 tensiometer_5_b5.yaml
```

The dynamic addition of new devices can be illustrated by taking the following example. Note that the `/home/pi/homeassistant/` folder is used to store generated configuration files that will later be copied into the HA system folder which is `/opt/homeassistant/config/`.

### Example: add a new capacitive soil moisture device

	> ./create_new_capacitive.sh 1 AA
  
This will create a device with a soil capacitive sensor named `CAPACITIVE_1` with address `0x26011DAA`. Assuming the newly created device id is `69a74e1468f3190aa42a11b7`, the script will then perform the following tasks:

- if `/home/pi/homeassistant/my_default_view.yaml` does not exist, it will start by copying `view_block_init.yaml` into `my_default_view.yaml`, otherwise, it will append to `my_default_view.yaml`.

- as it is a capacitive soil moisture device, it will copy `conf_block_capacitive.yaml` to the `/home/pi/homeassistant/packages` folder as `capacitive_1_aa.yaml` and will append `view_block_capacitive.yaml` to `my_default_view.yaml`.

- in the `/home/pi/homeassistant/packages` folder, it will replace in `capacitive_1_aa.yaml` all `XXDEV` fields by `69a74e1468f3190aa42a11b7`, all `XXNAME` fields by `CAPACITIVE_1` and all `xxname` by `capacitive_1`. 

- in `my_default_view.yaml`, it will replace all `xxname` fields by `capacitive_1`.

- finally, it will copy `/home/pi/homeassistant/packages/capacitive_1_aa.yaml` to the HA configuration `packages` folder, i.e. `/opt/homeassistant/config/`, and also copy `my_default_view.yaml` as `ui-lovelace.yaml` to `/opt/homeassistant/config/`.

The last step that cannot really be automatized is to connect to your HA web page, go to `Developper Tools` to restart Home Assistant and refresh the dashboard.

As we use Lovelace UI in YAML mode, you will not be able to edit the dashboard within the HA UI. If you want to do so, you can remove in `/opt/homeassistant/config/configuration.yaml` the following lines: 

```
lovelace:
  mode: yaml
```

Then, you can manually copy-paste the generated `my_default_view.yaml` using the HA dashboard editor. In this manual mode, you can still create all your needed devices in row and, at the end, reload YAML configuration in HA interface and copy-paste the whole generated `my_default_view.yaml`. If you need to create and add a new device, you can simply copy-paste the last generated section from `my_default_view.yaml`.

Scripts to push fake data to devices
--------------

#### `push_sensor_test_value.sh`

This script pushes a test data to a given device/sensor:

	> ./push_sensor_test_value.sh 62de65dd127dbd00013fd78b temperatureSensor_0 915
	
It is usually called by `push_device_test_values.sh`

### `push_device_test_values.sh`

This script pushes a number of sensor values to a device referred to by its name. The number of values must match the number of logical sensors of the device.

	> ./push_device_test_values.sh CAPACITIVE_1 215 -99 2.88
 
### `push_device_example_values.sh`

This scripts pushes pre-defined example sensor values to a list of devices referred to by their name. It will only push data for devices whose name are already pre-defined in the script. You can add new device types to create your own customized script. The current devices available are: `CAPACITIVE_1`, `TENSIOMETER_1`, `CO2_1`, `2HYDRASCOUT_1`, `4HYDRASCOUT_2`, `LoRaCAM_AI_DEV_2DAA`, `LoRaCAM_AI_STATS_2DAA`, `LoRaCAM_AI_DEV_2DAB` and `LoRaCAM_AI_STATS_2EAB`. For LoRaCAM-AI devices, there are 2 example images that are used for `LoRaCAM_AI_DEV_2DAA` (CRAN_ENCODING image) and `LoRaCAM_AI_DEV_2DAB` (SSDV image).

	> ./push_device_example_values.sh CAPACITIVE_1 TENSIOMETER_1
	
It is possible to use this script in background for periodic upload of new randomized data. With `--periodic`, values are pushed again and again until the script is stopped. They are randomized by 5% around the fixed values written in this script. The period is in seconds, 60 by default:

	> ./push_device_example_values.sh --periodic CAPACITIVE_1 TENSIOMETER_1
	> ./push_device_example_values.sh --periodic 300 CAPACITIVE_1 TENSIOMETER_1

To run it in background, even after closing the terminal:

	> nohup ./push_device_example_values.sh --periodic 60 CAPACITIVE_1 > /tmp/push_example.log 2>&1 &
	> tail -f /tmp/push_example.log

and to stop it:

	> pkill -f push_device_example_values.sh

Note that LoRaCAM-AI images can not be randomized, with `--periodic` they are only pushed the first time. The associated `stats` device however receive randomized values.

Also note that there is no consistency check of the randomized data. For instance, with the tensiometer device, the cbar value is computed from the raw resistance value and the soil temperature. `push_device_example_values.sh` does not make these computations and no consistency are guaranteed. It is only to populate the database for testing purposes.

Configure the gateway frequency band and Spreading Factor (for single-channel)
-------

`config_band.sh` set the frequency band for the gateway

	> ./config_band.sh EU868
	
Valid bands are:

- AS923    (AS923 without frequency offset) 923.2MHz for single-channel
- AS923-2  (AS923 with -1.80 MHz frequency offset) 921.4MHz for single-channel
- AS923-3  (AS923 with -6.60 MHz frequency offset) 916.6MHz for single-channel
- AS923-4  (AS923 with -5.90 MHz frequency offset) 917.3MHz for single-channel
- AU915 916.8MHz for single-channel (sub-band-2)
- CN470 
- CN779 
- EU433 433.175MHz for single-channel
- EU868 868.1MHz for single-channel
- IN865 865.0625MHz for single-channel
- KR920 922.1MHz for single-channel
- RU864 864.1MHz for single-channel
- US915 903.9MHz for single-channel
- ISM2400  (LoRaWAN 2.4GHz)	
	
You can add 2 additional parameters, the gateway ID and the The Thing Network (TTN) end-point, to configure the gateway to use TTN network server and application server instead of using the full edge mode of the gateway.

	> ./config_band.sh EU868 B827EBFFFEAAAAAA eu1.cloud.thethings.network
	
You can `get_gw_ttn_eui.sh` to build the default gateway ID for TTN:

	> ./get_gw_ttn_eui.sh
	B827EBFFFEAAAAAA

You can additional read this [README](https://github.com/CongducPham/PEPR_AgriFutur/blob/main/Gateway/scripts/single_chan_pkt_fwd/README-run-as-pkt-forwarder-to-TTN.md) for more information on how to use the customized gateway as a TTN gateway.

For single-channel gateway, you can also set the Spreading Factor (SF) with `config_sf.sh`:

	> ./config_sf.sh 10
	
If you simply want to know the current SF of a single-channel gateway:

	> cat /home/pi/scripts/single_chan_pkt_fwd/global_conf.json | jq '.SX127X_conf.spread_factor'

Backup & restore sensor data
--------

We added backup and restore functionalities to easily backup your data and also migrate all data to a new gateway. Refer to this [README](https://github.com/CongducPham/PEPR_AgriFutur/blob/main/Gateway/sensor-backup/README.md) for more information on the backup/restore functionalities.

**Note**: by default, if you are using the distribution from our SD card image, a periodic backup is already programmed with a crontab configured by `scripts/crontab.pi`:

```
#backup starter-kit default devices every 6 hours
0 3,9,15,21 * * * /home/pi/scripts/backup_everything.sh --to-usbdrive
```

You can show the current crontab for user `pi` as follows:

	> crontab -u pi -l

AI disclaimer
-------

The initial versions of device creation scripts were refined with the assistance of Claude in December 2026. This revision makes the scripts more compact and modular by consolidating shared functionalities into `common.sh`. This modular structure simplifies maintenance, facilitates the addition of new functionalities, and makes it easier to develop scripts for additional sensors.

All code, functionalities, and outputs have been reviewed, tested, and validated by the authors, who take full responsibility for the final content.

Enjoy!
C. Pham
Scientific Leader for the PEPR AgriFutur Sensing Platform

