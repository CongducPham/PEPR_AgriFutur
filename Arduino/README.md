Generic Simple Sensor Node
==========================

This is the source code of the Generic Simple Sensor Node device. It can currently be configured for building various sensing device variants:

- 1 soil humidity capacitive sensor device (e.g. DFRobot SEN0308 or Pino-Tech SoilWatch10)
- 1 soil humidity/temperature advanced capacitive sensor based on a multi-segment HSTI Hydrascout sensor
- 1 Irrometer Watermark WM200 tensiometer sensor device
- 2 Irrometer Watermark WM200 tensiometer sensor device
- 1 Ambiant Air Temperature/Humididy (Sensirion SHT2x) sensor device
- 1 CO2 sensor (SCD30/SCD40) sensor device
- for all these variants above mentioned, an additional soil temperature sensor (Dallas DS18B20) can be added.
- a 2-soil-temperature sensor device
- a 3-soil-temperature sensor device
- more to come

The target PCBs are PCBA v4.1 (RFM95W LoRa) and PCBA v5 (RAK3172 LoRaWAN). It is **configured by default for PCBA v4.1**, as single-channel limited LoRaWAN 1.0 device for both uplink and downlink transmissions (only ABP, no OTAA). Comment `#define IRD_PCBA` in `BoardSettings.h` if you are using the raw IRD PCB v4.1 (just the raw PCB).  If you are using solar panel with the IRD PCBA v4.1/v5 then you also need to uncomment `#define SOLAR_BAT` in `BoardSettings.h`. For IRD PCBA v5 based on the RAK3172 LoRaWAN radio module, OTAA is the default mode. You need to also uncomment `SOFT_SERIAL_DEBUG` in `BoardSettings.h` and select `RAK3172` in `RadioSettings.h`. 

Related tutorial slides and videos will come soon!

Default configuration of the code
===

- Capacitive sensor connected to A0 (signal) and A1 (power)
- Single-channel LoRaWAN uplink transmission to gateway, SF12BW125
- Cayenne LPP data format
- EU868 band 868.1MHz (can be changed to 433MHz band)
- Device address is 26011DAA
- 1 measure and transmission every 1 hour
- Battery voltage is included in transmitted messages
- LPP channel 0 is used for soil humidity data, resulting in `temperatureSensor_0` as the internal default logical sensor on the WaziGate for soil humidity data
- LPP channel 5 is used for the soil temperature data if an DS18B20 is connected resulting in `temperatureSensor_5` as the internal default logical sensor on the WaziGate for the soil temperature data
- LPP channel 6 is used for battery voltage resulting in `analogInput_6` as the internal default logical sensor for battery voltage

LPP channels
===

Summary of LPP channels used by the device:

- ch0:  soil humidity for capacitive
- ch0:  for centibar from first watermark
- ch0:  HydraScout soil humidity, segment 0 (first)
- ch1:  for raw resistance value from first watermark
- ch2:  for centibar from second watermark
- ch2:  HydraScout soil humidity, segment 1 (second)
- ch3:  for raw resistance value from second watermark
- ch4:  RFU
- ch5:  first soil temperature (e.g. DS18B20)
- ch5:  HydraScout soil temperature, segment 0 (first)
- ch6:  battery voltage
- ch7:  ambiant air temperature (e.g. DHT/SHT or from SCD30)
- ch8:  ambiant air humidity (e.g. DHT/SHT or from SCD30)
- ch9:  CO2 (SCD30)
- ch10: soil temperature, 2nd DS18B20
- ch10: HydraScout soil temperature, segment 1 (second)
- ch11: soil temperature, 3rd DS18B20
- ch11: HydraScout soil temperature, segment 2 (third)
- ch12: HydraScout soil temperature, segment 3 (fourth)
- ch13: HydraScout soil humidity, segment 2 (third)
- ch14: HydraScout soil humidity, segment 3 (fourth)
- ch15-ch19: not used
- ch20: v_bat outside tx (only for TEST_LOW_BAT)
- ch21: current_vcc (only for TEST_LOW_BAT)
- ch22: low voltage indication (only for TEST_LOW_BAT)

Field Tester
============

A simple Field Tester tool that can be flashed on a dedicated device to perform field coverage tests is available on the [PRIMA INTEL-IRRIS GitHub repository](https://github.com/CongducPham/PRIMA-Intel-IrriS).

Enjoy!
C. Pham
Scientific Leader for the PEPR AgriFutur Sensing Platform