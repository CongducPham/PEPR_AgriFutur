#ifndef BOARDSETTINGS_H
#define BOARDSETTINGS_H

#if ARDUINO >= 100
  #include "Arduino.h"
#else
  #include "WProgram.h"
#endif

////////////////////////////////////////////////////////////////////
// SENSOR CONFIGURATION PART                                      //
////////////////////////////////////////////////////////////////////

////////////////////////////////////////////////////////////////////
// UNCOMMENT to have a soil humidity capacitive sensor (SEN0308 or other type of capacitive)
// MUST BE COMMENTED for other types of sensor
#define WITH_CAPACITIVE
// UNCOMMENT to use SEN0308 capacitive calibration for low voltage
#define SEN0308_CALIBRATION_LOW_VOLTAGE
// uncomment to send millivolt with SEN0308 capacitive
//#define SEN0308_TRANSMIT_MILLIVOLT
////////////////////////////////////////////////////////////////////
// UNCOMMENT to have a soil tensiometer watermark sensor
//#define WITH_WATERMARK
// only for watermark sensors, not relevant for capacitive sensors
// if a soil temperature sensor is wired, the real soil temperature can be used
#define WM_REF_TEMPERATURE 28.0
// uncomment to force the watermark to have default device address for WaziGate
//#define WM_AS_PRIMARY_SENSOR
// UNCOMMENT to have 2 tensiometer watermark sensor on the same device
//#define TWO_WATERMARK
////////////////////////////////////////////////////////////////////
// UNCOMMENT to have 1 soil temperature sensor ST using a one-wire DS18B20 sensor
// also needed for TWO_SOIL_TEMP_SENSOR and THREE_SOIL_TEMP_SENSOR
//#define SOIL_TEMP_SENSOR
// only for watermark sensors, not relevant for capacitive sensors
#define LINK_SOIL_TEMP_TO_CENTIBAR
////////////////////////////////////////////////////////////////////
// UNCOMMENT to have an additional decagon EC-5 sensor, ONLY ON IRD_PCB
//#define SOIL_EC5_SENSOR
////////////////////////////////////////////////////////////////////
// UNCOMMENT to have an SCD30 CO2 sensor, ONLY ON IRD_PCB
//#define CO2_SCD30_SENSOR
// UNCOMMENT to have an SCD40 CO2 sensor, ONLY ON IRD_PCB
// SCD40 is more compact and has lower cost but is a little bit less accurate than SCD30
//#define CO2_SCD40_SENSOR
////////////////////////////////////////////////////////////////////
// UNCOMMENT to have an ambiant air temp/hum sensor, then select which sensor model below
//#define AIR_TEMP_HUM_SENSOR
////////////////////////////////////////////////////////////////////
// UNCOMMENT to have an ambiant air temperature DHT22/AM2305 sensor, ONLY ON IRD_PCB
// DHT22 has lower cost but is less reliable than SHT30
//#define DHT22_AM2305_TEMP_SENSOR
// UNCOMMENT to have an ambiant air humidity DHT22/AM2305 sensor, ONLY ON IRD_PCB
//#define DHT22_AM2305_HUM_SENSOR
////////////////////////////////////////////////////////////////////
// UNCOMMENT to have an ambiant air temperature SHT sensor, ONLY ON IRD_PCB
//#define SHT_TEMP_SENSOR
// UNCOMMENT to have an ambiant air humidity SHT sensor, ONLY ON IRD_PCB
//#define SHT_HUM_SENSOR
////////////////////////////////////////////////////////////////////
// UNCOMMENT to have a customized 2 soil temperature device, ONLY ON IRD_PCB
//#define TWO_SOIL_TEMP_SENSOR
// UNCOMMENT to have a customized 3 soil temperature device, ONLY ON IRD_PCB
//#define THREE_SOIL_TEMP_SENSOR
////////////////////////////////////////////////////////////////////
// UNCOMMENT to have a HydraScout soil sensor from HSTI
//#define HYDRASCOUT_SENSOR
////////////////////////////////////////////////////////////////////

////////////////////////////////////////////////////////////////////
// uncomment for IRD PCB RAK version where the serial monitor is using software serial with pin 2 for TX
// this is the case for the IRD PCBv5
//#define SOFT_SERIAL_DEBUG

////////////////////////////////////////////////////////////////////
// uncomment for WAZISENSE v2 board
// #define WAZISENSE

////////////////////////////////////////////////////////////////////
// uncomment for IRD PCB board (both v4.1 and v5)
#define IRD_PCB
// also uncomment for IRD PCB board fully assembled by manufacturer
// with all components, including solar circuit (both v4.1 and v5)
#define IRD_PCBA

////////////////////////////////////////////////////////////////////
// uncomment only if the IRD PCB or PCBA is running on solar panel
// MUST be commented if running on alkaline battery
// code for SOLAR_BAT has been written by Jean-François Printanier from IRD
//#define SOLAR_BAT
// do not change if you are not knowing what you are doing
#define NIMH

// For powering humdity sensor and DS18B20
#if (defined IRD_PCB && defined SOLAR_BAT) || defined IRD_PCBA

#define PWR_SOFT_START_LOW   20
#define PWR_SOFT_START_HIGH  20

#define PWR_LOW     HIGH  // mosfet P
#define PWR_HIGH    LOW   // mosfet P

void power_soft_start( uint8_t pin);

#else

#define PWR_LOW     LOW   // gpio
#define PWR_HIGH    HIGH  // gpio

#endif

#ifdef IRD_PCBA
#ifndef IRD_PCB
#define IRD_PCB
#endif
#endif

#endif // BOARDSETTINGS_H
