#ifndef CONFIG_SETTINGS
#define CONFIG_SETTINGS

// WITH_WEB_SERVER enables the original CameraWebServer application by Expressif
// you can use WITH_WEB_SERVER and CUSTOMIZED_CAM_CONFIG to fine tune camera settings
// if you disable WITH_WEB_SERVER, you MUST also comment APP_HTTPD_WITH_SSDV_ENCODE in app_httpd.cpp
//#define WITH_WEB_SERVER
// with ORIGINAL_CAM_CONFIG, camera is set for JPEG so SSDV is possible
#define ORIGINAL_CAM_CONFIG
// with CUSTOMIZED_CAM_CONFIG, camera is set for GREYSCALE so only BMP download is possible with web server: http://esp32_ip_addr/bmp
//#define CUSTOMIZED_CAM_CONFIG

// apply specifc camera correction depending on the camera model, will be overwritten by CUSTOMIZED_CAM_CONFIG
#define DEFAULT_CAMERA_MODEL_CORRECTION
// display all camera parameters as shown by the CameraWebServer application web page
//#define DISPLAY_CAMERA_STATUS

// Configuration for the LoRaCAM-AI mode
#if not defined WITH_WEB_SERVER
    //#define TEST_IN_PROGRESS 10 // in minutes
    //#define TEST_ENERGY
    //#define WITH_CUSTOM_CAM
    #define WITH_SSDV_CAM
    // only 128x128 and 240x240 are supported
    #define CAM_RES128X128
    //#define CAM_RES240X240    
    #define WITH_LORA_MODULE
    //#define WAIT_FOR_SERIAL_INPUT
    // replace LOW_POWER functionality as an external microcontroller will control the power cycling
    #define RUN_AS_SLAVE
    // with RUN_AS_SAVE, will indicate activity with this pin set to HIGH
    //#define ACTIVITY_PIN1 41 // GPIO 41 = D12    
    //#define ACTIVITY_PIN2 42 // GPIO 42 = D11
    #define ACTIVITY_PIN3 3 // GPIO 3 = D2/A2    
    // incompatible with WITH_WEB_SERVER and WAIT_FOR_SERIAL_INPUT, but better to keep these #define even with RUN_AS_SLAVE
    //#define LOW_POWER 
    //#define LOW_POWER_DEEP_SLEEP       
#endif

// if the XIAO_ESP32S3_SENSE is not automatically detected
#define MY_XIAO_ESP32S3_SENSE
// if the FREENOVE_ESP32S3_CAM is not automatically detected
//#define MY_FREENOVE_ESP32S3_CAM
// if the FREENOVE_ESP32_CAM_DEV is not automatically detected, board v1.6
//#define MY_FREENOVE_ESP32_CAM_DEV
// if the NONAME_ESP32_CAM_DEV is not automatically detected, similar to FREENOVE_ESP32_CAM_DEV
//#define MY_NONAME_ESP32_CAM_DEV

#endif