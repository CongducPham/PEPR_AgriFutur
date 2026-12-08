# Introduction on LoRaCAM-AI prototyping and development process

In the PEPR AgriFutur project, in addition to more traditional sensors (soil humidity/temperature, air temperature/humidity, C02, ...) we will develop an ESP32S3-based advanced image sensor with LoRa transmission and embedded AI capabilities. We call it LoRaCAM-AI. The objective is to used such image device to capture more advanced environmental conditions in order to better qualify and quantify the impact of agroecological practices.

The work presented here is an update of our previous works on image transmission, first using IEEE 802.15.4 back in 2014, then LoRa in 2016:  [https://cpham.perso.univ-pau.fr/WSN-MODEL/tool-html/imagesensor.html](https://cpham.perso.univ-pau.fr/WSN-MODEL/tool-html/imagesensor.html) where a Teensy3.5 board was used with the uCamII from 4D System. Now, we will use state-of-the-art ESP32 microcontrollers to control the camera and run embedded AI processing. We also put a particular focus on easy deployment for the camera system and on power efficiency as we want to target several months of autonomy in battery-operated mode.

There have been several LoRa+camera projects in the last years. Many of them use the SSDV (Slow Scan Digital Video) image encoding format that was initially introduced in High Altitude Balloning applications. They were quite inspiring and provided many useful information. We can for instance mention the [LoRa_SSDV project](https://github.com/TomasTT7/LoRa_SSDV) where the very resource constrained Arduino Pro Mini was used. Based on ESP32 microcontrollers, the [ESPCAM project](https://github.com/mkshrps/espcam/tree/master) from Mike Sharps is also a seminal work that has been inspiring for many other similar projects. 

LoRaCAM-AI proposes 2 image encoding formats. The first one is the encoding format that was developed by V. Lecuire from CRAN laboratory and that was used in the [2014 project](https://cpham.perso.univ-pau.fr/WSN-MODEL/tool-html/tools.html). Note that CRAN_ENCODING provides even higher robustness to packet losses when compared to SSDV but is limited to greyscale images. It is explained in detail in this previous [tools page](https://cpham.perso.univ-pau.fr/WSN-MODEL/tool-html/tools.html) where you could see the impact of the quality factor on image size and quality, and the robustness of the proposed image format in case of packet losses. The second one is the SSDV format in order to better support color images. We provide in the next sections an updated and synthetic description of the various tools to use the 2 image encoding formats.

**Why grayscale?**: in the current setting, the color palette information is not sent in the encoded image because that would add 256*4=1024 bytes to send. Using gray scale has the advantage that it is possible to have a "standard" grayscale palette added when decoding the image at the receiver (e.g. the gateway for instance).

**What if you need colors?**: we are testing the following approach: (i) capture an 8-bit BMP image in 256 colors, (ii) quantize the image to 64 colors, (iii) encode the image pixels, (iv) after sending the encoded image packets send the 256-bytes color palette (actually we can go down to 192 bytes). For the moment, if colors are needed, you can use the 2nd image encoding format which is SSDV.

## Which ESP32 Cam board?

We tested several ESP32-based camera boards. The main criterion was to have enough pins left to easily connect an SPI LoRa radio module. 3 boards easily offer this capabilities: `Freenove ESP32-S3 WROOM`, `Freenove ESP32 WROVER v1.6` and `XIAO ESP32-S3 Sense`. Some project reported a successful wiring of a LoRa module with the ESP32-CAM also but we faced many difficulties.

<img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/ESP32-camera-board.png" width="600">

The choice was finally set to the `XIAO ESP32-S3 Sense` which has a huge developer community and enough resource to run some embedded AI processing that we want to add in the future, and all this in a quite compact format. The current PoC based on the XIAO ESP32S3 Sense board is shown below. It will be improved over the duration of the project. The source code is in the [Arduino_ESP32_LoRaCAM_AI_on_esp32v3 folder](https://github.com/CongducPham/PEPR_AgriFutur/tree/main/Arduino_ESP32/Arduino_ESP32_LoRaCAM_AI_on_esp32v3). 

<img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/ESP32S3-LoRaCam-PoC.jpg" width="400">

<img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/lora_cam_4.png" width="200"> <img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/lora_cam_1.jpg" width="200"> <img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/lora_cam_2.jpg" width="200"> <img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/lora_cam_3.jpg" width="200">

The LoRa radio module is a Modtronix inAir9 (868MHz band) based on Semtech SX1276 chip but you can use an RFM95W for instance with a breakout board. See for instance the PCBs developed in our seminal works on DIY LoRa, [https://github.com/CongducPham/LowCostLoRaGw](https://github.com/CongducPham/LowCostLoRaGw), but there are many other breakout boards for RFM9x from the maker communities. We actually bought many of those Modtronix inAir4/9/9B, back in 2015 when we started our activities on LoRa, and when these radio modules from the Australian company were one of the first LoRa modules available on the market. Then, for integration purposes, we moved to the RFM95 radio modules that can be soldered on custom PCBs. So it is good that we can give these inAir modules a second life as with the `XIAO ESP32-S3 Sense` there is little need to design a custom PCB for integration purpose.

As back-to-back transmission of image packets with LoRa may not be allowed by LoRaWAN radio module, we prefer to use a raw LoRa radio module (instead of a LoRaWAN RAK3172 radio module for instance) in order to be able to optimize the whole LoRa transmission process, including implementing innovative and efficient channel access control mechanisms to limit packet collisions between several LoRaCAM-AI devices.

## Low Power LoRaCAM-AI?

Using a camera, processing the image and eventually transmitting image packets definitely consume more than a simple sensor. It is important to have efficient low power solutions for running LoRaCAM-AI on batteries for several months. Unfortunately, we were not able simply put the `XIAO ESP32-S3 Sense` in an efficient low power mode. It seems that the hardware power down method is not possible on that platform because the power down wire line is actually not connected. See for instance this [discussion thread](https://forum.seeedstudio.com/t/xiao-esp32s3-sense-camera-sleep-current/271258/40) on Seeedstudio forum. Using software method (using `set_reg()` for instance) is not working neither, at least with the test we conducted. Maybe we missed something but it is not working. So the solution we are implementing at the moment is to use an Arduino Pro Mini to drive a MOSFET to power ON/OFF the LoRaCAM-AI. It means that LoRaCAM-AI will have a cold start each time it is waked up (actually power up) by the Arduino. It is however not that limiting as the deep sleep mode of ESP32S3 would have lead to the same behavior. The proposed wiring is illustrated below. 

<img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/XIAO-ESP32S3-Sense-wiring.png" width="800">

The MOSFET is the BS170 N-channel which can support up to 500mA. In all our tests, a maximum of 180mA was reached when transmitting the packets with LoRa radio so normally an 2N7000 MOSFET rated at 200mA would also do. We use a prototyping board to connect everything (maybe we will design a dedicated PCB but it is not sure as the wiring is very simple) as illustrated below.

<img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/XIAO-ESP32S3-Sense-wiring-breadboard.png" width="800">

In this wiring, you can see that D2 from the `XIAO ESP32-S3 Sense` is connected to A0 on the Arduino. When power up and active, LoRaCAM-AI will set D2 to HIGH until all tasks are finished, i.e. capture the image, process and analyse the image, eventually encode the image and transmit the image packets. Then, when D2 is set to LOW by LoRaCAM-AI, the Arduino will power down the entire system. The code for the Arduino would define the deep sleep period. With low power settings (power regulator and activity LED removed), the Arduino Pro Mini at 3.3V and 8MHz have a deep sleep current of about 5uA which is very low. The source code of the control part is in the [Arduino_CTRL_MOSFET folder](https://github.com/CongducPham/PEPR_AgriFutur/tree/main/Arduino_ESP32/Arduino_CTRL_MOSFET). **In the code, the deep sleep (`offPeriod`) has been set to 10mins for test**.

<img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/lora_cam_5.jpg" width="200"> <img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/lora_cam_6.jpg" width="200"> <img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/lora_cam_7.jpg" width="200">

<img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/lora_cam_8.jpg" width="300"> <img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/lora_cam_9.jpg" width="300">

# Flashing and testing LoRaCAM-AI

## Without power control by Arduino Pro Mini 

To flash and test the basic version you need at least the `XIAO ESP32-S3 Sense`. You can start by flashing with USB the LoRaCAM-AI code which is in the [Arduino_ESP32_LoRaCAM_AI_on_esp32v3 folder](https://github.com/CongducPham/PEPR_AgriFutur/tree/main/Arduino_ESP32/Arduino_ESP32_LoRaCAM_AI_on_esp32v3). We are using the Arduino IDE v2.3.4. First, install the `esp32 by Expressif System` Arduino core library with the board manager if you do not have this library. Install at least version v3.0.0, latest version if fine as we are not using the face recognition code. Then, select `XIAO_ESP32S3` as target board and do not forget to enable PSRAM. Flash the example as it is. In the default configuration, LoRaCAM-AI will take a picture, encode it using CRAN_ENCODING format with a Quality Factor of 20 and transmit the generated packets with LoRa (SF12BW125 868.1MHz) at the pace of 1 packet every 5s. You can see the encoding of the image and the transmission of packets in the Serial Monitor. The packet format with a small packet header is explained in `SendPacket()` function in `custom_cam.cpp` file.

After transmission, LoRaCAM-AI will put itself in deep sleep mode for an hour. However, as indicated in the previous section, to achieve a real low power mode, an external Arduino Pro Mini is needed, which will be discussed in the next section. Even without the Arduino Pro Mini, when the XIAO is powered on, it will indicate through its activity pin (set to HIGH) that it is active, then, at the end of the image transmission, it will indicate through its activity pin (set to LOW) that it is ready to be powered off. Of course, without the Arduino Pro Mini, it will not be powered off and will then try to go in deep sleep.

```
Run as slave, set activity pins to HIGH
ESP32 detected
XIAO-ESP32S3
XIAO-ESP32S3-Sense variant with camera board
Setting SPI pins for XIAO-ESP32S3-Sense
LoRa Device found
Normal I/Q

SX1276,868099968hz,SF12,BW125000,CR4:5,LDRO_On,SyncWord_0x34,IQNormal,Preamble_8
SX1276,SLEEP,Version_12,PacketMode_LoRa,Explicit,CRC_On,AGCauto_On,LNAgain_1,LNAboostHF_On,LNAboostLF_On

Reg    0  1  2  3  4  5  6  7  8  9  A  B  C  D  E  F
0x00  54 81 1A 0B 00 52 D9 06 66 4F 09 2B 3B 01 00 00 
0x10  00 00 00 00 00 00 00 00 10 00 00 00 00 72 C4 64 
0x20  00 08 FF FF 00 00 0C 00 00 00 00 00 00 50 14 40 
0x30  00 03 05 27 1C 0A 03 0A 42 34 49 1D 00 AF 00 00 
0x40  70 00 12 24 2D 00 03 00 04 23 00 09 05 84 32 2B 
SX127X successfully configured

NewGen LoRaCAM Sensor – Feb. 14th, 2025. C. Pham, UPPA, France

InImage memory allocation passed
Ready to encode picture data
Run as slave, re-set activity pins to HIGH
Encoding picture data, Quality Factor is : 20
MSS for packetization is : 40
Q: 0QT ok
...
0026 00 08 E2 BB 37 67 FE 39 29 4C E0 42 17 27 DE 32 06 68 31 8A 14 2C 23 DB C1 CA 8F A2 B3 25 B1 37 A4 06 16 07 BD 2F 
Building packet : 2
F70214260008E2BB3767FE39294CE0421727DE320668318A142C23DBC1CA8FA2B325B137A4061607BD2F
Sending packet : 2
payload size is 42
LoRaCAM-AI uses native LoRaWAN packet format
plain payload hex
F7 02 14 26 00 08 E2 BB 37 67 FE 39 29 4C E0 42 17 27 DE 32 06 68 31 8A 14 2C 23 DB C1 CA 8F A2 B3 25 B1 37 A4 06 16 07 BD 2F
Encrypting
encrypted payload
9D F3 7D 09 25 EC 73 25 54 F2 FD E0 FB 5D A2 BD F9 1E 8E 96 83 62 61 25 6F C7 FA 19 CD 21 5C BD E2 A1 5F 25 3F 7A 56 CB 2A 76
calculate MIC with NwkSKey
transmitted LoRaWAN-like packet:
MHDR[1] | DevAddr[4] | FCtrl[1] | FCnt[2] | FPort[1] | EncryptedPayload | MIC[4]
40 AA 2D 01 26 00 02 00 01 9D F3 7D 09 25 EC 73 25 54 F2 FD E0 FB 5D A2 BD F9 1E 8E 96 83 62 61 25 6F C7 FA 19 CD 21 5C BD E2 A1 5F 25 3F 7A 56 CB 2A 76 CB B2 78 67
CRC 7D74
Packet Sent in 2466
...

```

If you do not have a LoRa module and just want to test the LoRaCAM-AI without transmission, then in `ConfigSettings.h` comment `#define WITH_LORA_MODULE`. If you have a LoRa module but still do no want to transmit packet, then leave `#define WITH_LORA_MODULE` uncommented (default configuration) but indicate `bool with_transmission = false;` just before the call to `custom_encode_image(buf, with_transmission);` in the `loop()` function. In both cases, you will see all steps, except that the transmission will not happen.

```
NewGen LoRaCAM Sensor – Feb. 14th, 2025. C. Pham, UPPA, France

InImage memory allocation passed
Ready to encode picture data
Run as slave, re-set activity pins to HIGH
Encoding picture data, Quality Factor is : 20
MSS for packetization is : 40
Q: 0QT ok
...
0026 00 08 E2 BB 37 67 FE 39 29 4C E0 42 17 27 DE 32 06 68 31 8A 14 2C 23 DB C1 CA 8F A2 B3 25 B1 37 A4 06 16 07 BD 2F 
Building packet : 2
F70214260008E2BB3767FE39294CE0421727DE320668318A142C23DBC1CA8FA2B325B137A4061607BD2F
Sending packet : 2
Packet Sent in 0
0022 00 0D EB 3D 4E 89 D1 C3 08 58 BF E5 26 B4 3F 31 9A 0E 0A 90 31 DD 5B 53 3B 28 BF 3F DC E6 66 B7 11 BF 
Building packet : 3
F7031422000DEB3D4E89D1C30858BFE526B43F319A0E0A9031DD5B533B28BF3FDCE666B711BF
Sending packet : 3
Packet Sent in 0
0024 00 10 EF E1 39 D5 19 FA 35 64 93 AC 68 9B 93 E6 63 5F 15 50 A2 8E 05 FA 56 9B 05 9C 24 FB 6A FE B0 A2 2D 76 
...
```

The LED on the `XIAO ESP32-S3 Sense` will blink as follows: (1) after power up and an image is ready for encoding and transmission, the LED will slowly blink twice; (2) each time a packet has been successfully transmitted (real transmission) the LED will blink once. If a transmission error has been reported by the sending side radio module, the LED will blink 4 times fast (the packet can however not be received at the gateway for various reasons); (3) when all packets have been transmitted, the LED will again slowly blink twice. This is when LoRaCAM-AI will try to put itself in deep sleep.

## Adding the power control by Arduino Pro Mini

To achieve a real low power mode, an external Arduino Pro Mini is needed as well as a MOSFET, as described previously. Take the 3.3V and 8MHz version of the Arduino Pro Mini for the lowest energy consumption. Then, remove the power regulator and the activity LED as described in this [INTEL-IRRIS project tutorial, slide 54](https://docs.google.com/viewer?url=https://github.com/CongducPham/PRIMA-Intel-IrriS/raw/main/Tutorials/Intel-Irris-IOT-platform-PCBv4-PCBA.pdf). Finally, flash the Arduino Pro Mini with the [Arduino_CTRL_MOSFET code](https://github.com/CongducPham/PEPR_AgriFutur/tree/main/Arduino_ESP32/Arduino_CTRL_MOSFET). You can use the default configuration if you wired the components as described previously. If everything is flashed and wired correctly, switching ON will first power the Arduino Pro Mini which will then power the `XIAO ESP32-S3 Sense`.

In addition to the LED on the `XIAO ESP32-S3 Sense`, the Arduino Pro Mini will use its LED as follows: (1) after power on, and after each wake up, the LED will blink 5 times fast; (2) each time that the activity pin from the ESP32 goes below the defined activity threshold, the LED will blink once; (3) when the activity pin has been below the activity threshold for at least 2s, the LED will slowly blink 4 times, indicating that the power to the ESP32 is going to be cut. This is when the Arduino Pro Mini will go in deep sleep. In the default configuration, the deep sleep period is set to 10mins but it can typically be 1 hour for instance.

## First integration attempt

<img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/lora_cam_10.jpg" width="200"> <img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/lora_cam_11.jpg" width="200"> <img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/lora_cam_12.jpg" width="200"> <img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/lora_cam_13.jpg" width="200">

You can also watch this [video](https://iotsensingsystem.live-website.com/loracam-ai-first-poc-is-promising) showing the operation of the LoRaCAM-AI with the LEDs indicating the various activity steps.
 
## Fine tuning camera parameters

It may be necessary to fine tune the parameters for the camera (OV2640/OV3660/OV5640). In the [Arduino_ESP32_LoRaCAM_AI_on_esp32v3 code](https://github.com/CongducPham/PEPR_AgriFutur/tree/main/Arduino_ESP32/Arduino_ESP32_LoRaCAM_AI_on_esp32v3/) the code uses the default camera setting as defined by the `CameraWebServer` application but it is possible to define and use a custom setting. 

As we kept the [`CameraWebServer`](https://github.com/limengdu/SeeedStudio-XIAO-ESP32S3-Sense-camera) example developed by Espressif, you can configure the code to run the web server in order to set the camera parameters and capture BMP images with a web browser to determine which settings are suitable for your application.

First, open the LoRaCAM-AI code which is in the [Arduino_ESP32_LoRaCAM_AI_on_esp32v3 folder](https://github.com/CongducPham/PEPR_AgriFutur/tree/main/Arduino_ESP32/Arduino_ESP32_LoRaCAM_AI_on_esp32v3) with the Arduino IDE. Change in the `Arduino_ESP32_LoRaCAM_AI_on_esp32v3.ino` code the WiFi SSID and password. Then edit `ConfigSettings.h` to uncomment `#define WITH_WEB_SERVER`. Flash the LoRaCAM-AI and you should see a message indicating the IP address on which the web server can be accessed once the device has connected to the indicated WiFi. Open the web server with a web browser and you should see the well-known `CameraWebServer` [example welcome page](https://wiki.seeedstudio.com/xiao_esp32s3_camera_usage/).

<img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/camerawebserver.png" width="600">

From here it differs a little bit from the original `CameraWebServer` example because JPG capture (the `Get Still` button) and video streaming (the `Start Stream` button) are not available as the camera is configured for none JPG and grayscale images. So the only functionalities are to change the camera parameters and to use the BMP capture function which can be activated by entering in the URL bar of your web browser something like `http://192.168.0.31/bmp` (replace with the IP address of the LoRaCAM-AI). Hit the `ENTER` key on your host computer and the `capture.bmp` file should be downloaded into your download folder. Display the .bmp image and see whether the camera settings are good or not and repeat the operation until you are satisfied. Then, set in the `Arduino_ESP32_LoRaCAM_AI_on_esp32v3.ino` program the camera parameters you are happy with in the code section surrounded by `#ifdef CUSTOMIZED_CAM_CONFIG`. There are 2 codes, one for OV2640 and one for OV3660/OV5640. Finally, do not forget to comment back in `ConfigSettings.h` the `#define WITH_WEB_SERVER` statement as well as uncommenting the `#define CUSTOMIZED_CAM_CONFIG` statement for your custom settings to be applied. Then flash the LoRaCAM-AI to have the normal mode of periodic image capture and transmission.

## Receiving image data on WaziGate LoRa gateway

This is discussed and presented in the this [README](https://github.com/CongducPham/PEPR_AgriFutur/blob/main/Gateway/scripts/loracam-ai/README.md) in the `Gateway` part.
 
# Tools for CRAN_ENCODING image encoding format

In the following section, we are presenting the main tools associated with the CRAN_ENCODING image encoding format that are intended to be used on a computer to test the image encoding/decoding tool chain:

- `JPEGencoding`: encodes an 8bpp grayscale BMP image into the proposed image format
- `decode_to_bmp`: decodes from the proposed image format back to BMP
- `drop_img_pkt`: simple version of the previously called `XBeeSendCRANImage` to only introduce packet losses for test purposes

**IMPORTANT NOTE**: to be encoded, the image must be in BMP format, in 8 bits per pixel, gray scale (256 colors), 256 colors palette, and must have the same horizontal and vertical dimension, e.g. 128x128, 240x240, ... If you create test images using various image software, but sure that the DIB header size is 40 bytes (image offset is 1078 bytes) which correspond to the common Windows format known as BITMAPINFOHEADER header (see [https://en.wikipedia.org/wiki/BMP_file_format](https://en.wikipedia.org/wiki/BMP_file_format)). With GIMP for instance, be sure to NOT include color space information (check "Do not write colour space information" option). When adding the BMP header of 14 bytes to the DIB header, the palette information starts after 54 bytes.

**Converting to BMP with ESP32S3**: Most of OVXXXX cameras that will be connected to the ESP32S3 (such as the OV2640) have built-in JPEG encoding capabilities and therefore will easily provide the capture image in JPEG format. With small image size and grayscale, the camera can also directly provide a frame buffer with raw image data. Anyway, the ESP32 camera lib provides conversion functions to easily convert from JPEG to BMP if needed (see usage of `fmt2bmp` in [https://github.com/espressif/esp32-camera/blob/master/conversions/to_bmp.c](https://github.com/espressif/esp32-camera/blob/master/conversions/to_bmp.c) for instance). Once the image is in BMP, it is easy to apply the proposed image encoding format, transmit each generated packet with LoRa and decode back to BMP at the receiver (e.g. the gateway for instance).

## Encoding a BMP image

The `JPEGencoding` program is used to create a `.dat` file that will contain in text format the encoded image packets using an optimized JPEG-like encoding technique. The author of the core components of the program is Vincent Lecuire, CRAN UMR 7039, Nancy-Université, CNRS. It has been slightly modified by C. Pham to add some useful features to automatize a number of steps. The LoRaCAM-AI device uses approximately the same code to encode the bitmap image taken by the camera (see [custom_cam.cpp](https://github.com/CongducPham/PEPR_AgriFutur/blob/main/Arduino_ESP32/Arduino_ESP32_LoRaCAM_AI_on_esp32v3/custom_cam.cpp)). A reference to the article on the encoding technique is:

	Fast zonal DCT for energy conservation in wireless image sensor networks
	Lecuire V., Makkaoui L., Moureaux J.-M.
	Electronics Letters 48, 2 (2012), pp125-127

Here are the steps for using this program on a computer:

	> g++ -o JPEGencoding JPEGencoding.c
	> ./JPEGencoding original_image_file.bmp

Here is a typical output for the following example:

	> ./JPEGencoding desert-128x128-gray.bmp

```
...
002C (44)00 FA F3AA586BB335A82D3F990E1A0DCE8CF4BDCCBE3F11BCCC911699A3129CE7BE6C559EE23C898D36788ECF
0034 (52)00 FC F4F33E440C42FC73FEAB63B2159F94412831A74DA32A00D917263F1BBADAF766FC4EA62F47AD43299B0882A02B27D8D8C91F
0028 (40)00 FE F3C0713502D7D625C4E9498A2BF259B999DD7CB4313A72EE15487363386B355EF4823A8B9D7F
Compression rate : 2.32 bpp
Packets : 94, Packets: 005E 
Q : 50, Q: 0032 
H : 128, H: 0080, V : 128, V: 0080 
Real encoded image file size : 4757 
Renaming in desert-128x128-gray.bmp.M64-Q50-P94-S4757.dat
```

`Packets` indicates in decimal and hexadecimal the number of packets that have been generated. The other parameters are Q, the quality factor, and H and V that are respectively the horizontal and vertical size of the image. The real encoded image file size (in bytes) is also indicated. The example above used the default setting so the maximum packet size is MSS=64 and Q=50. You can optionally indicate a different MSS and a quality factor between 5 and 100. For instance:

	> ./JPEGencoding -MSS 240 -Q 10 desert-128x128-gray.bmp

```
...
Compression rate : 0.86 bpp
Packets : 8, Packets: 0008 
Q : 10, Q: 000A 
H : 128, H: 0080, V : 128, V: 0080 
Real encoded image file size : 1759 
Renaming in desert-128x128-gray.bmp.M240-Q10-P8-S1759.dat
```

In this example you can see that the image size was reduced from 16384 bytes to 1759 bytes. The encoding format allows for decoding regardless of the number of packet losses. The structure of the `.dat` file generated by the program is:

```
XXXX: number of packets
XXXX: horizontal image size
XXXX: vertical image size
XXXX: quality factor

then XXXX XX XX .. .. XXXX XX XX ... 
```

where the XXXX indicates the number of samples (XX) that are in the packet. The size of the packet is therefore XXXX. Note that CRAN_ENCODING generates variable-size packets. This pattern is repeated until the end of the file. The generated `.dat` file is in clear text format.

The program produce a `.dat` file which name is composed of the MSS, the quality factor, the number packets and the real size in bytes, e.g.: `desert-128x128-gray.bmp.M240-Q10-P8-S1759.dat`.

It is possible to produce the list of packets that would have been sent by a real LoRaCAM-AI device which adds a 4-byte header to each packet as explaine in this[README](https://github.com/CongducPham/PEPR_AgriFutur/blob/main/Gateway/scripts/loracam-ai/README.md) in the `Gateway` part.

	> ./JPEGencoding -M 80 -Q 20 -P F8 desert-128x128-gray.bmp  2> `date +"%Y-%m-%d-%H-%M-%S"`-desert-128x128-gray-pkt.txt
	
In addition to the `.dat` file, the above command with `-P` option, that specifies a packet prefix, asks `JPEGencoding` to add the 4-byte header and to print to `stderr` all generated packets in hexstring text format, where each line is the content of encoded image packet as sent by a LoRaCAM-AI device. The produced `.dat` file would be `desert-128x128-gray.bmp.M80-Q20-P39-S2771.dat` and the additional `2026-12-07-13-53-48-desert-128x128-gray-pkt.txt` has the following content:

```
F80014490000F025EED79200694766B8965129019AC94C38EDBC0B114F3E123B90523F30DBE3115245CAD8BC00F1A3C1093799D98916114F9F3C35ACBEE2DC3588A88A80A75ABD7EBC9038B6BF
F8011448000AF02071874A86DF9128978E1E90866807F27C8C9CC993516F15A86AA3617CF7CC4C6C09FCA29E5B70E3C38BA1FA25521D88306FA3069E2542E43E3B19280BFF5640A80B6FC5BF
F80214420012F1BCAB8ED9B7F19F735A316608DF54012DF5462615FF33EE2F47D3F7478E2A0BEE020D3F7E91063CA3061EBF9004436ECB3E05893BDEC8602BE6A637E7C6377F
F80314450018F3A4F317716F65A08F702C61324D0FD590BE1880CB5148B9352099F54DF3DC0EBA6A3282933F113C6FB5DFFAE2600BBB3267CB2C8433BE7E3E9BEDE478FF0F0F7A2C7F
...
```

where `F8` is the prefix used for all packets of the encoded image, followed by the packet sequence number (from 0x00 to 0x26), the Quality Factor 20 (0x14) and the packet size. With the hexstring content, it is then possible to push each packet data to a LoRaCAM-AI device created on the WaziGate gateway for test purposes.

## Decoding into BMP

`decode_to_bmp` is a standalone image decoding command line tool that decodes in BMP format an image that has been compressed by our image sensor platform (see previous documentation as well: [http://cpham.perso.univ-pau.fr/WSN-MODEL/tool-html/imagesensor.html](http://cpham.perso.univ-pau.fr/WSN-MODEL/tool-html/imagesensor.html). 

Here are the steps for using this program:

	> g++ -o decode_to_bmp decode_to_bmp.c
	> decode_to_bmp desert-128x128-gray.bmp.M240-Q10-P8-S1759.dat 128x128-ESP32S3-test.bmp

The first parameter is the name of the `.dat` file. Typically produced by the previous `JPEGencoding`, or in a real scenario, sent by a LoRaCAM-AI node. The second parameter is a `.bmp` file containing the gray scale color palette. The program will produce:

	decode-desert-128x128-gray.bmp.M240-Q10-P8-S1759.dat-P8-S1759.bmp

The number of packets and byte samples processed is indicated at the end of the file name so that you can compared with the initial encoded image. 

You can call `decode_to_bmp` with some parameters that allows it to name the decoded image accordingly. See below for the parameter list. For instance, if you receive image 1 from sensor 3 taken by camera 1:

	> ./decode_to_bmp -SN 1 -src 3 -camid 1 desert-128x128-gray.bmp.M240-Q10-P8-S1759.dat 128x128-ESP32S3-test.bmp	

Then the BMP image will be named:

	decode-desert-128x128-gray.bmp.M240-Q10-P8-S1759.dat-1-0003-1-P8-S1759.bmp
	
**Parameters:**

	-SN n: indicate an image sequence number n
	-src a: indicates a source image sensor address
	-camid c: indicates the source camid (in case of multiple camera sensor)
	file_to_decode: this the .dat file from encoder
	palette_image_file: can be the original BMP file or a palette BMP file to get palette color info 	
	
### Decoding a real image capture from XIAO ESP32S3 Sense	

You can very quickly test the `Arduino_ESP32_LoRaCAM_AI_on_esp32v3.ino` code. The LoRaCAM-AI can output the following encoded data in the Serial Monitor of the Arduino IDE for an 128x128 grayscale BMP image:

<img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/Screenshot-ESP32S3-realcapture.bmp.M235-Q20-P5-S1113.png" width="700">

These data have then been manually copied into the `ESP32S3-realcapture.bmp.M235-Q20-P5-S1113.dat` file. With real LoRa transmission of the packets, the image `.dat` file will be created automatically by the gateway (see this [README](https://github.com/CongducPham/PEPR_AgriFutur/blob/main/Gateway/scripts/loracam-ai/README.md) in the `Gateway` part). After reception of the image file, it is decoded with `decode_to_bmp`:

	> ./decode_to_bmp ESP32S3-realcapture.bmp.M235-Q20-P5-S1113.dat 128x128-ESP32S3-test.bmp 
	
The produced BMP file is then:

	decode-ESP32S3-realcapture.bmp.M235-Q20-P5-S1113.dat-P5-S1113.bmp

It is displayed below as PNG file for GitHub with the original size of 128x128 and scaled to 400x400 for better visualization.

<img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/decode-ESP32S3-realcapture.bmp.M235-Q20-P5-S1113.dat-P5-S1113.png" width="128">

<img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/decode-ESP32S3-realcapture.bmp.M235-Q20-P5-S1113.dat-P5-S1113.png" width="400">

**There are tools at the gateway side to be able to receive, reconstruct the encoded image, decode the image and display the image in the gateway Home Assistant dashboard. This is discussed and presented in the this [README](https://github.com/CongducPham/PEPR_AgriFutur/blob/main/Gateway/scripts/loracam-ai/README.md) in the `Gateway` part.**
	
## Emulate sending and add packet drop

`drop_img_pkt` can emulate the packet transmission by writing in a file the packets that would have been successfully received. Here are the steps for using this program:

	> g++ -o drop_img_pkt drop_img_pkt.c
	> ./drop_img_pkt desert-128x128-gray.bmp.M240-Q10-P8-S1759.dat

It will produce an output file that is normally exactely the original `.dat` file. The interesting feature is when combined with the `-drop` parameter that specifies a target packet drop percentage:

	> ./drop_img_pkt -drop 35 desert-128x128-gray.bmp.M240-Q10-P8-S1759.dat
 
```
Preparing to send file desert-128x128-gray.bmp.M240-Q10-P8-S1759.dat
Writing to desert-128x128-gray.bmp.M240-Q10-P8-S1759.dat-DP35
...
sent pkt: 8 | dropped: 2 | dropped/sent ratio: 0.25
```

Here, the final packet drop percentage has been 25%. The final output file is therefore `desert-128x128-gray.bmp.M240-Q10-P8-S1759.dat-DP35-25-P6.dat` and can then be decoded to BMP using `decode_to_bmp`:

	> ./decode_to_bmp desert-128x128-gray.bmp.M240-Q10-P8-S1759.dat-DP35-25-P6.dat 128x128-test-neg.bmp

Here, since there have been some packet dropped, running `decode_to_bmp` may indicate a smaller number of generated image samples. In this particular case, the program will produce:

	decode-desert-128x128-gray.bmp.M240-Q10-P8-S1759.dat-DP35-25-P6.dat-P6-S1286.bmp
	
You can then display the image and see what is the impact of packet losses on the quality, the advantage is that you can better control the packet loss rate.

Note that you can also edit the initially encoded `.dat` and manually delete some packets.

As previously mentioned, the proposed image encoding format is adapted to low bandwidth and lossy networks. It is explained in detail in this (a bit old though) [tools page](https://cpham.perso.univ-pau.fr/WSN-MODEL/tool-html/tools.html) where you could see the impact of the quality factor on image size and quality, and the robustness of the proposed image format in case of packet losses.

Here, we provide an updated example. `ESP32S3-realcapture.bmp.M95-Q20-P13-S1077.dat` is the encoded image file with MSS set to 95 to reduce the impact of losing a packet. `ESP32S3-realcapture.bmp.M95-Q20-P13-S1077.dat-DP10-15-P11.dat` is the file that has been obtained with:

	> ./drop_img_pkt -drop 10 ESP32S3-realcapture.bmp.M95-Q20-P13-S1077.dat
	
where 2 packets have been dropped, resulting to a final drop percentage of 15%. The pictures below show the original BMP image and the one where 2 packets have been dropped.	

<img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/decode-ESP32S3-realcapture.bmp.M95-Q20-P13-S1077.dat-P13-S1077.png" width="128"> <img src="https://github.com/CongducPham/PEPR_AgriFutur/blob/main/images/decode-ESP32S3-realcapture.bmp.M95-Q20-P13-S1077.dat-DP10-15-P11.dat-P11-S973.png" width="128">


# Tools for SSDV image encoding format

SSDV (Slow Scan Digital Video) is a packet-based image transmission format designed to send digital images over unreliable or bandwidth-constrained communication links, such as amateur radio and satellite links. It is based on JPEG compression and divides the image data into small, independently identifiable packets, allowing the receiver to reconstruct the image even when some packets are lost or corrupted. Each packet contains image identification and sequencing information, a fragment of JPEG scan data, and a CRC for error detection. In its standard format, an SSDV packet is 256 bytes long and can optionally include 32 bytes of Reed–Solomon forward error correction (FEC) to correct transmission errors. The image data uses a specific JPEG profile: baseline DCT, grayscale or YCbCr colour, and image dimensions that are multiples of 16 pixels. Unlike a conventional JPEG file, SSDV packets carry abbreviated JPEG scan data rather than a complete JPEG file with all its headers and tables; these are reconstructed by the decoder. More information about SSDV:

- https://ssdv.habhub.org/about.php
- https://sstv.org.uk/docs/ssdv/algorithm/
- the SSDV library from Philip Heron (https://codeberg.org/fsphil/ssdv)

Follow instructions on Philip Heron's repository to compile and get the `ssdv` executable. However, we slightly modified original `main.c` to add generated packet display. You can find our modified ssdv code in the `scripts/loracam-ai/tools/ssdv-tools` folder in the `Gateway` part.

## Encoding a JPG image

The main advantage of SSDV is to support color images. To encode a JPEG image (remember the image data must have the following properties: baseline DCT, grayscale or YCbCr colour, and image dimensions that are multiples of 16 pixels) the command is `ssdv -e`. Fortunately, the JPEG image produced by the OV2640/OV3660/OV5640 (`PIXFORMAT_JPEG`) is compatible with SSDV provided that the image dimensions are multiples of 16 pixels. Here it is the case as we will mainly use 128x128 images to have small size image for transmission over LoRa. In the example below, we encode without FEC, with an SSDV quality of 4 (maximum is 7) and a packet size of 100 bytes. Note that the SSDV encoder will then create SSDV packets of exactly 100 bytes as SSDV generates fixed-size packets.

	> ./ssdv -e -n -c LORACM -i 0 -q 4 -l 100 esp32s3sense128x128.jpg esp32s3sense128x128.ssdv
	
As we kept the [`CameraWebServer`](https://github.com/limengdu/SeeedStudio-XIAO-ESP32S3-Sense-camera) example developed by Espressif, you can configure the code to run the web server in order to capture JPEG images with a web browser (see `Fine tuning camera parameters` section above). As the picture format is `PIXFORMAT_JPEG`, the JPG capture (the `Get Still` button then `Save` button) functionality works and you can easily get a JPEG image from the LoRaCAM-AI to feed into the SSDV encoder. 	

Since we are using no FEC, the SSDV packets all start with `0x550x67`. Here is the output of `ssdv -e` with our modified code that print the content of the generated SSDV packets in addition to produce the `esp32s3sense128x128.ssdv` file:

```
Precision: 8
Resolution: 128x128
Components: 3
DQT table for component 1: 00, Sampling factor: 2x2
DQT table for component 2: 01, Sampling factor: 1x1
DQT table for component 3: 01, Sampling factor: 1x1
MCU blocks: 64
Components: 3
Component 1 DHT: 00
Component 2 DHT: 11
Component 3 DHT: 11
5567A1307239000000080800000000D5B8D1E589378C329E98ACF689D0E18115A11DFCE20119625474AAF2DCB37502958572B98CE3350B9295B7A6CD6ACAD15C28E7A1ACDBC823791955B8CF18A928A6B38CF353290455292D6488E54E455AB3964166B7
0x55, 0x67, 0xA1, 0x30, 0x72, 0x39, 0x00, 0x00, 0x00, 0x08, 0x08, 0x00, 0x00, 0x00, 0x00, 0xD5, 0xB8, 0xD1, 0xE5, 0x89, 
0x37, 0x8C, 0x32, 0x9E, 0x98, 0xAC, 0xF6, 0x89, 0xD0, 0xE1, 0x81, 0x15, 0xA1, 0x1D, 0xFC, 0xE2, 0x01, 0x19, 0x62, 0x54, 
0x74, 0xAA, 0xF2, 0xDC, 0xB3, 0x75, 0x02, 0x95, 0x85, 0x72, 0xB9, 0x8C, 0xE3, 0x35, 0x0B, 0x92, 0x95, 0xB7, 0xA6, 0xCD, 
0x6A, 0xCA, 0xD1, 0x5C, 0x28, 0xE7, 0xA1, 0xAC, 0xDB, 0xC8, 0x23, 0x79, 0x19, 0x55, 0xB8, 0xCF, 0x18, 0xA9, 0x28, 0xA6, 
0xB3, 0x8C, 0xF3, 0x53, 0x29, 0x04, 0x55, 0x29, 0x2D, 0x64, 0x88, 0xE5, 0x4E, 0x45, 0x5A, 0xB3, 0x96, 0x41, 0x66, 0xB7
5567A1307239000001080800040003F9BAD3119714A0549B2940A42B916DA36D4BB6976530B95CA6462AB32329C115A3B28F2F8A02E67ECE3EFD3046C4F1D3D6B48C5ED4D2940AE5511ED148455864A8CAD02B973CF831DEAB4B347DB35A3A764028C881
0x55, 0x67, 0xA1, 0x30, 0x72, 0x39, 0x00, 0x00, 0x01, 0x08, 0x08, 0x00, 0x04, 0x00, 0x03, 0xF9, 0xBA, 0xD3, 0x11, 0x97, 
0x14, 0xA0, 0x54, 0x9B, 0x29, 0x40, 0xA4, 0x2B, 0x91, 0x6D, 0xA3, 0x6D, 0x4B, 0xB6, 0x97, 0x65, 0x30, 0xB9, 0x5C, 0xA6, 
0x46, 0x2A, 0xB3, 0x23, 0x29, 0xC1, 0x15, 0xA3, 0xB2, 0x8F, 0x2F, 0x8A, 0x02, 0xE6, 0x7E, 0xCE, 0x3E, 0xFD, 0x30, 0x46, 
0xC4, 0xF1, 0xD3, 0xD6, 0xB4, 0x8C, 0x5E, 0xD4, 0xD2, 0x94, 0x0A, 0xE5, 0x51, 0x1E, 0xD1, 0x48, 0x45, 0x58, 0x64, 0xA8, 
0xCA, 0xD0, 0x2B, 0x97, 0x3C, 0xF8, 0x31, 0xDE, 0xAB, 0x4B, 0x34, 0x7D, 0xB3, 0x5A, 0x3A, 0x76, 0x40, 0x28, 0xC8, 0x81
5567A13072390000020808001300099CB79BB2D8DB52EA1A1C705B3CAAFD3B62A86868B801B8A589CCAC6A068C86E055AD3222D3B023B54B1A449E59A7C709439C706AE623F514D75C018E95298DA18052118A41200C41A74982BC5686634114A09D1707
...
...
...
5567A1307239000013080804FFFFFF71DC557072290D4D90EECF2D3E838C296A9F5865D6FB64E18297B09D6E733C999A8F08D506EB1451B287600D9E63EC09CA7FB84536DBC4C1E277107DCE539C79FA6F68B566CB74311267C0EDFE434CE92A3FF7DDF2
0x55, 0x67, 0xA1, 0x30, 0x72, 0x39, 0x00, 0x00, 0x13, 0x08, 0x08, 0x04, 0xFF, 0xFF, 0xFF, 0x71, 0xDC, 0x55, 0x70, 0x72, 
0x29, 0x0D, 0x4D, 0x90, 0xEE, 0xCF, 0x2D, 0x3E, 0x83, 0x8C, 0x29, 0x6A, 0x9F, 0x58, 0x65, 0xD6, 0xFB, 0x64, 0xE1, 0x82, 
0x97, 0xB0, 0x9D, 0x6E, 0x73, 0x3C, 0x99, 0x9A, 0x8F, 0x08, 0xD5, 0x06, 0xEB, 0x14, 0x51, 0xB2, 0x87, 0x60, 0x0D, 0x9E, 
0x63, 0xEC, 0x09, 0xCA, 0x7F, 0xB8, 0x45, 0x36, 0xDB, 0xC4, 0xC1, 0xE2, 0x77, 0x10, 0x7D, 0xCE, 0x53, 0x9C, 0x79, 0xFA, 
0x6F, 0x68, 0xB5, 0x66, 0xCB, 0x74, 0x31, 0x12, 0x67, 0xC0, 0xED, 0xFE, 0x43, 0x4C, 0xE9, 0x2A, 0x3F, 0xF7, 0xDD, 0xF2
ssdv_enc_get_packet said EOI
Wrote 20 packets
```

With our modified ssdv code, we add the `-p` option to specify a packet prefix and asks `ssdv -e` to add the 4-byte header and to print to `stderr` all generated packets in hexstring text format, where each line is the content of encoded image packet as sent by a LoRaCAM-AI device. 

	> ./ssdv -e -n -c LORACM -i 0 -q 4 -l 100 -p FC esp32s3sense128x128.jpg esp32s3sense128x128.ssdv 2> >(grep "5567" > `date +"%Y-%m-%d-%H-%M-%S"`-esp32s3sense128x128-pkt.txt)

The produced `.ssdv` file would be still be `esp32s3sense128x128.ssdv` and the additional `2026-12-07-14-48-55-esp32s3sense128x128-pkt.txt` has the following content:

```
FC0004645567A1307239000000080800000000D5B8D1E589378C329E98ACF689D0E18115A11DFCE20119625474AAF2DCB37502958572B98CE3350B9295B7A6CD6ACAD15C28E7A1ACDBC823791955B8CF18A928A6B38CF353290455292D6488E54E455AB3964166B7
FC0104645567A1307239000001080800040003F9BAD3119714A0549B2940A42B916DA36D4BB6976530B95CA6462AB32329C115A3B28F2F8A02E67ECE3EFD3046C4F1D3D6B48C5ED4D2940AE5511ED148455864A8CAD02B973CF831DEAB4B347DB35A3A764028C881
FC0204645567A13072390000020808001300099CB79BB2D8DB52EA1A1C705B3CAAFD3B62A86868B801B8A589CCAC6A068C86E055AD3222D3B023B54B1A449E59A7C709439C706AE623F514D75C018E95298DA18052118A41200C41A74982BC5686634114A09D1707
...
```

where `FC` is the prefix used for all packets of the encoded image, followed by the packet sequence number (from 0x00 to 0x13), the quality 4 (0x04) and the packet size (0x64). With the hexstring content, it is then possible to push each packet data to a LoRaCAM-AI device created on the WaziGate gateway for test purposes.

## Decoding back to a JPG image

Decoding an SSDV encoded image is realized with `ssdv -d` as follows:

	> ./ssdv -d -l 100 esp32s3sense128x128.ssdv output_esp32s3sense128x128.jpg 

Note that it is mandatory to indicate the packet size used at encoding stage.

To easily get an SSDV encoded image from the LoRaCAM-AI without a real LoRa radio module, the web server code on the LoRaCAM-AI has been modified to also encode the JPEG image with SSDV into a separate buffer when you click on the `Get Still` button. Then, in your browser URL bar, type `http://192.168.0.31/ssdv` (replace with the IP address of the LoRaCAM-AI). Hit the `ENTER` key on your host computer and a `capture.ssdv` file should be downloaded into your download folder. You can then perform:

	> ./ssdv -d -l 100 capture.ssdv output_capture.jpg
	
By default, the SSDV quality is set to 4 and the SSDV packet size is set to 100 bytes when there is no LoRa transmission. 	

## SSDV encoding on the LoRaCAM-AI for LoRa transmission

To compile the `Arduino_ESP32_LoRaCAM_AI_on_esp32v3.ino` program with SSDV image encoding format, edit `ConfigSettings.h` to comment both `#define WITH_WEB_SERVER` and `#define WITH_CUSTOM_CAM` (for the CRAN_ENCODING format). Then, uncomment `#define WITH_SSDV_CAM`.

In the default configuration for SSDV, once flashed, the LoRaCAM-AI will take a JPEG buffer, encode it using SSDV format with a quality of 3 and a packet size of 80 bytes and transmit the generated packets with LoRa (SF12BW125 868.1MHz) at the pace of 1 packet every 5s. You can see the encoding of the image and the transmission of packets in the Serial Monitor.

If you do not have a LoRa module and just want to test the LoRaCAM-AI without transmission, in `ConfigSettings.h` comment `#define WITH_LORA_MODULE`. If you have a LoRa module but still do no want to transmit packet, then leave `#define WITH_LORA_MODULE` uncommented (default configuration) but indicate `bool with_transmission = false;` just before the call to `ssdv_encode_image(buf, len, with_transmission);` in the `loop()` function. In both cases, you will see all steps, except that the transmission will not happen. In this case, the default quality is 4 and a packet size is 100 bytes.

Here is the output from Serial Monitor when there is no real transmission.

```
20:39:07.222 -> Run as slave, set activity pins to HIGH
20:39:07.222 -> ESP32 detected
20:39:07.222 -> XIAO-ESP32S3
20:39:07.222 -> XIAO-ESP32S3-Sense variant with camera board
20:39:07.222 -> **Compiled without LoRa module support**
20:39:07.618 -> OV3660 detected
20:39:07.651 -> 
20:39:07.651 -> NewGen LoRaCAM-AI Sensor – Dec. 1st, 2026. C. Pham, UPPA, France
20:39:07.651 -> 
20:39:07.651 -> init_ssdv_cam()
20:39:07.651 -> Run as slave, re-set activity pins to HIGH
20:39:07.651 -> **Applying mitigation for AWB/AEC convergence**
20:39:08.013 -> **Applying mitigation for AWB/AEC convergence**
20:39:08.113 -> **Applying mitigation for AWB/AEC convergence**
20:39:08.212 -> **Applying mitigation for AWB/AEC convergence**
20:39:08.311 -> **Applying mitigation for AWB/AEC convergence**
20:39:08.410 -> **Applying mitigation for AWB/AEC convergence**
20:39:08.509 -> **Applying mitigation for AWB/AEC convergence**
20:39:08.608 -> **Applying mitigation for AWB/AEC convergence**
20:39:08.706 -> **Applying mitigation for AWB/AEC convergence**
20:39:08.806 -> **Applying mitigation for AWB/AEC convergence**
20:39:10.487 -> Packet image prefix will be FC
20:39:10.487 -> encode_cam_data() SSDV. Quality Factor is 4. MSS for packetization is 100
20:39:10.487 -> BEGIN-SSDV-i0-q4-l100
20:39:10.487 -> Packet image prefix will be FC
20:39:10.487 -> encode_cam_data() SSDV. Quality Factor is 4. MSS for packetization is 100
20:39:10.487 -> BEGIN-SSDV-i0-q4-l100
20:39:10.487 -> Feeding SSDV Encoder, i_index = 128 | 0
20:39:10.487 -> Feeding SSDV Encoder, i_index = 256 | 0
20:39:10.487 -> Feeding SSDV Encoder, i_index = 384 | 0
20:39:10.487 -> Feeding SSDV Encoder, i_index = 512 | 0
20:39:10.487 -> Feeding SSDV Encoder, i_index = 640 | 0
20:39:10.487 -> Precision: 8
20:39:10.487 -> Resolution: 128x128
20:39:10.521 -> Components: 3
20:39:10.521 -> DQT table for component 1: 00, Sampling factor: 1x2
20:39:10.521 -> DQT table for component 2: 01, Sampling factor: 1x1
20:39:10.521 -> DQT table for component 3: 01, Sampling factor: 1x1
20:39:10.521 -> MCU blocks: 128
20:39:10.521 -> Components: 3
20:39:10.521 -> Component 1 DHT: 00
20:39:10.521 -> Component 2 DHT: 11
20:39:10.521 -> Component 3 DHT: 11
20:39:10.521 -> Feeding SSDV Encoder, i_index = 768 | 0
20:39:10.521 -> --> Sending SSDV packet #0
20:39:10.521 ->  55 67 A1 30 72 39 00 00 00 08 08 02 00 00 00 A3 51 C8 30 A7 14 84 31 07 35 24 72 73 83 40 16 54 E6 A4 14 80 78 A7 D0 02 83 53 44 7A FD 28 02 12 69 84 D3 01 D1 1C 12 7D AA 06 3C D0 22 22 69 84 D0 31 71 4B B7 23 06 90 11 84 D9 BA A3 8C 65 A9 80 F8 D8 83 ED 56 94 E6 80 1E 2A 4A 43 0A 9A 3E EF 26 CD 91 
20:39:10.521 -> Building packet: 0
20:39:10.521 -> FC0004645567A1307239000000080802000000A351C830A7148431073524727383401654E6A4148078A7D0028353447AFD2802126984D301D11C127DAA063CD022226984D031714BB72306901184D9BAA38C65A980F8D883ED5694E6801E2A4A430A9A3EEF26CD91
20:39:10.521 -> Sending packet: 0
20:39:10.521 -> Packet Sent in 0
20:39:10.521 -> Total encode+packetization+transmission (ms): 21
20:39:10.521 -> Encode (ms): 0
20:39:10.521 -> Transmission (ms): 0
20:39:10.521 -> Encoded SSDV image file size : 100
20:39:10.521 -> Feeding SSDV Encoder, i_index = 896 | 0
20:39:10.521 -> --> Sending SSDV packet #1
20:39:10.521 ->  55 67 A1 30 72 39 00 00 01 08 08 02 04 00 0D 8D F4 A0 47 52 69 84 D2 10 E4 FB 8E 6A BB 1A 00 8C D3 4D 00 48 9C D3 F1 48 62 32 65 48 1D 6A 18 87 26 80 08 C7 27 E9 52 47 92 3E 94 C0 91 5F 9C 1E B5 2E 69 00 A0 D4 D1 1E 1F E9 40 10 13 4C 26 80 1E 0E 20 7F AD 56 26 98 86 13 4C 34 01 22 F1 56 8C 66 18 FA 
20:39:10.521 -> Wait for 2747
20:39:13.291 -> Building packet: 1
20:39:13.291 -> FC0104645567A130723900000108080204000D8DF4A047526984D210E4FB8E6ABB1A008CD34D00489CD3F148623265481D6A1887268008C727E95247923E94C0915F9C1EB52E6900A0D4D11E1FE94010134C26801E0E207FAD56269886134C340122F1568C6618FA
20:39:13.291 -> Sending packet: 1
20:39:13.291 -> Packet Sent in 0
20:39:13.291 -> Total encode+packetization+transmission (ms): 2773
20:39:13.291 -> Encode (ms): 0
20:39:13.291 -> Transmission (ms): 0
20:39:13.291 -> Encoded SSDV image file size : 200
...
...
...
20:39:38.030 -> --> Sending SSDV packet #11
20:39:38.030 ->  55 67 A1 30 72 39 00 00 0B 08 08 06 04 00 7D 6A 50 D4 01 CD 56 F7 A9 A3 80 C8 09 CE 28 62 42 34 0E 3B 66 98 61 62 BD 29 0E C3 3C 87 F4 A9 23 B3 2C 7E 7E 00 A2 E2 B1 2D 3E 83 8C 29 6A 9F 58 65 D6 FB 64 E1 82 97 B0 9D 6E 73 3C 99 9A 8F 08 D5 06 EB 14 51 B2 87 60 0D 9E 63 EC 09 CA 7F B8 45 64 4C 71 91 
20:39:38.030 -> Wait for 2747
20:39:40.803 -> Building packet: 11
20:39:40.803 -> FC0B04645567A130723900000B08080604007D6A50D401CD56F7A9A380C809CE286242340E3B66986162BD290EC33C87F4A923B32C7E7E00A2E2B12D3E838C296A9F5865D6FB64E18297B09D6E733C999A8F08D506EB1451B287600D9E63EC09CA7FB845644C7191
20:39:40.803 -> Sending packet: 11
20:39:40.803 -> Packet Sent in 0
20:39:40.803 -> Total encode+packetization+transmission (ms): 30288
20:39:40.803 -> Encode (ms): 0
20:39:40.803 -> Transmission (ms): 0
20:39:40.803 -> Encoded SSDV image file size : 1200
20:39:40.803 -> ssdv_enc_get_packet said EOI
20:39:40.803 -> Sent 12 SSDV packets
20:39:40.803 -> END-SSDV-i0-q4-l100-p12
...
...
```

## The packet format for SSDV image transmission to the gateway

This is discussed and presented in the this [README](https://github.com/CongducPham/PEPR_AgriFutur/blob/main/Gateway/scripts/loracam-ai/README.md) in the `Gateway` part.

That's all
Enjoy – C. Pham


