/*
* Copyright (C) 2026 UPPA, France
* 
* C. Pham, University of Pau and Pays de l'Adour
*
*/

#ifndef HYDRASCOUT_H
#define HYDRASCOUT_H

#include "Sensor.h"

// we use the SDI-12 library from https://github.com/envirodiy/arduino-sdi-12
// 
#include <SDI12.h>

#define SDI12_DATA_PIN 8
#define HYDRASCOUT_SENSOR_ADDRESS '0'
// only support HydraScout with 4 segments, if more segments are needed,
// it is necessary to reserve more LPP channels, update measure_and_send() and adapt
//    - Gateway/scripts/create_new_hydrascout.sh
//    - Gateway/scripts/create_full_hydrascout_device_with_dev_addr.sh
//    - Gateway/scripts/backup_everything.sh
//    - Gateway/scripts/restore_everything.sh
//    - Gateway/scripts/restore_device_sensor_values.sh
//    - Gateway/homeassistant/conf_block_*hydrascout.yaml
//    - Gateway/homeassistant/view_block_*hydrascout.yaml
//
#define HYDRASCOUT_MAX_SENSOR_SEGMENTS 4

class HYDRASCOUT : public Sensor 
{
  public:
    HYDRASCOUT(char* nomenclature, bool is_analog, bool is_connected, bool is_low_power, int pin_read, int pin_power);
    double get_value();
    void update_data();
    double get_soil_temperature(uint8_t i);
    double get_soil_humidity(uint8_t i);
    
  private:
    float HYDRASCOUT_soil_temperature[HYDRASCOUT_MAX_SENSOR_SEGMENTS];
    float HYDRASCOUT_soil_humidity[HYDRASCOUT_MAX_SENSOR_SEGMENTS];
    bool readSDI12Response(char *buffer, uint8_t size, uint16_t timeout_ms);
};

#endif
