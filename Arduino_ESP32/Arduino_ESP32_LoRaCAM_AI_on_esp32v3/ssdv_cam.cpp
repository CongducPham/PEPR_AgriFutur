#include "ssdv_cam.h"

#ifdef WITH_SSDV_CAM

///////////////////////////////////////////////////////////////////
// ENCRYPTION CONFIGURATION AND KEYS FOR LORAWAN
#if defined LORAWAN && defined CUSTOM_LORAWAN
  #ifndef WITH_AES
    #define WITH_AES
  #endif
#endif
#ifdef WITH_AES
  #include "local_lorawan.h"
#endif

// 0-7 corresponding to JPEG quality: 13, 18, 29, 43, 50, 71, 86 and 100
#ifdef WITH_LORA_MODULE
uint8_t MY_SSDV_quality = DEFAULT_LORA_QUALITY_FACTOR;
// the target size for generated SSDV packets
uint8_t MY_SSDV_packet_length = DEFAULT_LORA_MSS; 
#else
uint8_t MY_SSDV_quality = DEFAULT_QUALITY_FACTOR;
// the target size for generated SSDV packets
uint8_t MY_SSDV_packet_length = DEFAULT_MSS;
#endif

// will be increased at each image
uint8_t MY_SSDV_image_id = 0;
// we do not expect to send more than 200 pkts per SSDV image
uint8_t MY_SSDV_max_packet_num = 200;

char MY_SSDV_CALLSIGN[] = "LORACM";

ssdv_t ssdv;

// Note: we are slightly changing the packet format as previously defined in
// https://cpham.perso.univ-pau.fr/WSN-MODEL/tool-html/imagesensor.html
#ifdef WITH_SRC_ADDR
// 0xFE, node addr, sequence number, quality factor and packet size
uint8_t pktPreamble[PREAMBLE_SIZE] = {0xFE, UCAM_ADDR2, 0x00, 0x00, 0x00};
#else
// 0xF0..0xFF, sequence number, quality factor and packet size
uint8_t pktPreamble[PREAMBLE_SIZE] = {0xF0, 0x00, 0x00, 0x00};
#endif

#if defined TRANSMIT_IMAGE_INDICATION_WAZIGATE && defined USE_XLPP
XLPP lpp(120);
#endif

// default behavior is to use framing bytes
bool with_framing_bytes = true;

#ifdef USEREFIMAGE
// if true, try to allocate memory space to store the reference image, if not enough memory then
// stop
bool useRefImage = true;
#else
bool useRefImage = false;
#endif

bool send_image_on_intrusion = true;
bool transmitting_data = false;
bool new_ref_on_intrusion = true;

int nbIntrusion = 0;
bool detectedIntrusion = false;

#ifdef LUM_HISTO
// to store the image histogram
uint16_t histoRefImage[255];
uint16_t histoInImage[255];
long refImageLuminosity;
#endif

long inImageLuminosity;

unsigned int packetcount = 0;
long count = 0L;

// will wrap at 255
uint8_t nbSentPackets = 0;
unsigned long lastSentTime = 0;
unsigned long lastSendDuration = 0;
unsigned long totalSendDuration = 0;
unsigned long inter_binary_pkt=DEFAULT_INTER_PKT_TIME;

///////////////////////////////////////////////////////////////////////////////////////////////////////////
// SSDV IMAGE ENCODING
///////////////////////////////////////////////////////////////////////////////////////////////////////////

void SendPacket(uint8_t* packet, uint8_t packetsize) {
    if (packetsize == 0) return;

#ifdef DISPLAY_PKT
    for (int x = 0; x < packetsize; x++) {
        Serial.print(F(" "));
        Serial.printf("%.2X", packet[x]);
    }
    Serial.println(F(" "));
#endif

    if (transmitting_data) {
        if (packetcount>0 && inter_binary_pkt != MIN_INTER_PKT_TIME) {
            unsigned long now_millis = millis();

            //Serial.println(now_millis);
            //Serial.println(lastSentTime);

            if ((now_millis - lastSentTime) < inter_binary_pkt) {
                unsigned long w = inter_binary_pkt - (now_millis - lastSentTime);
                Serial.printf("Wait for %ld\n", w);
#ifdef DELAY_WITH_LIGHT_SLEEP                
                Serial.flush();
                esp_sleep_enable_timer_wakeup(w*1000L);
                esp_light_sleep_start();
#else                
                delay(w);
#endif                
            }
        }

        // just the maximum pkt size plus some more bytes
        uint8_t myBuff[260];
        uint8_t dataSize = 0;
        unsigned long startSendTime, stopSendTime, previousLastSendTime;

/////////////////////////////////////////////////////////////////////////////////////////////////////////
// for instance for an image encoded with quality 4 and an SSDV packet size of 80 bytes, if the 2nd (seq number 1, 0x01) SSDV packet is: 
//    556635F8EDD20000010F0F00020003133F9A8A28...
// then the generated payload is (with framing bytes and without WITH_SRC_ADDR)
// the first byte (here F7) is actually random between F0 and FF for each new image, set in ssdv_encode_image()
//    F7 01 04 50 556635F8EDD20000010F0F00020003133F9A8A28...
// in LoRaWAN mode, the payload will be first encrypted (using AppSkey and NwkSkey in local_lorawan.cpp)
//    
// and put in a LoRaWAN packet with the LoRaWAN header
//    MHDR[1] | DevAddr[4] | FCtrl[1] | FCnt[2] | FPort[1] | EncryptedPayload | MIC[4]
//    40 AA2D0126 00 0800 01 EncryptedPayload MIC
/////////////////////////////////////////////////////////////////////////////////////////////////////////

        if (with_framing_bytes) {
            myBuff[0] = pktPreamble[0];

#ifdef WITH_SRC_ADDR
            myBuff[1] = pktPreamble[2];
            // set the sequence number
            myBuff[2] = (uint8_t)packetcount;
            // set the Quality Factor
            myBuff[3] = (uint8_t)MY_SSDV_quality;
            // set the packet size
            myBuff[4] = (uint8_t)packetsize;
#else
            // set the sequence number
            myBuff[1] = (uint8_t)packetcount;
            // set the Quality Factor
            myBuff[2] = (uint8_t)MY_SSDV_quality;
            // set the packet size
            myBuff[3] = (uint8_t)packetsize;
#endif
            dataSize += sizeof(pktPreamble);
        }
#ifdef DISPLAY_PKT
        Serial.print(F("Building packet #"));
        Serial.println(packetcount);
#endif

        for (int x = 0; x < packetsize; x++) {
            myBuff[dataSize + x] = (uint8_t)packet[x];
        }

#ifdef DISPLAY_PKT
        for (int x = 0; x < dataSize + packetsize; x++) {
            Serial.printf("%.2X", myBuff[x]);
        }
        Serial.println("");

        Serial.print(F("Sending packet #"));
        Serial.println(packetcount);
#endif

#ifdef WITH_LORA_MODULE        
        int pl;

        pl = dataSize + packetsize;
        Serial.print("payload size is ");
        Serial.println(pl);   

#ifdef RAW_LORA
        uint8_t p_type=PKT_TYPE_DATA;
#if defined WITH_AES
        // indicate that payload is encrypted
        p_type = p_type | PKT_FLAG_DATA_ENCRYPTED;
#endif
#if defined WITH_ACK
        p_type=PKT_TYPE_DATA | PKT_FLAG_ACK_REQ;
        Serial.println("Will request an ACK");      
#endif  
#endif

///////////////////////////////////
//use AES (LoRaWAN-like) encrypting
///////////////////////////////////
#ifdef WITH_AES
#ifdef LORAWAN
        Serial.print("LoRaCAM-AI uses native LoRaWAN packet format\n");
#else
        Serial.print("LoRaCAM-AI uses encapsulated LoRaWAN packet format only for encryption\n");
#endif
        pl=local_aes_lorawan_create_pkt(myBuff, pl);
#endif
        Serial.flush();
        
        previousLastSendTime = lastSentTime;

        startSendTime = millis();

        // we set lastSendTime before the call to the sending procedure in order to be able to send
        // packets back to back since the sending procedure can introduce a delay
        lastSentTime = startSendTime;

#ifdef CUSTOM_LORAWAN
        // will return sent packet length if OK, otherwise 0 if transmission error
        // we use raw format for LoRaWAN
        if (LT.transmit(myBuff, pl, 10000, MAX_DBM, WAIT_TX))
#else
        // will return packet length sent if OK, otherwise 0 if transmit error
        if (LT.transmitAddressed(myBuff, pl, p_type, DEFAULT_DEST_ADDR, node_addr, 10000, MAX_DBM, WAIT_TX))
#endif
        {
            stopSendTime = millis();
            nbSentPackets++;;
            blinkLed(1, 200);

#if defined RAW_LORA && defined WITH_SPI_COMMANDS
            uint16_t localCRC = LT.CRCCCITT(myBuff, pl, 0xFFFF);
            Serial.printf("CRC %.4X\n", localCRC);

            if (LT.readAckStatus()) {
                Serial.printf("Received ACK from %d\n", LT.readRXSource());
                Serial.printf("SNR of transmitted pkt is %d\n", LT.readPacketSNRinACK());
            }
#endif
        }
        else // transmission error
        {
            stopSendTime=millis();
            blinkLed(4, 80);

#if defined RAW_LORA && defined WITH_SPI_COMMANDS
            // if here there was an error transmitting packet
            uint16_t IRQStatus;
            IRQStatus = LT.readIrqStatus();
            Serial.printf("SendError,IRQreg,%.4X\n", IRQStatus);
            LT.printIrqStatus();
#endif
        }
/////////////////////////////////////////////////////////////////////////////////////////////////////////
#else // WITH_LORA_MODULE
        previousLastSendTime = lastSentTime;
        startSendTime = millis();
        stopSendTime = startSendTime;
        lastSentTime = startSendTime;
#endif // WITH_LORA_MODULE

        lastSendDuration = stopSendTime - startSendTime;

#ifdef DISPLAY_PACKETIZATION_SEND_STATS
        Serial.print(F("Packet Sent in "));
        Serial.println(lastSendDuration);
#endif
    }

    count += packetsize;
    packetcount++;
    
    // we adjust the waiting time to be twice the packet transmission time
    // will be reset to DEFAULT_INTER_PKT_TIME for next image
    // TODO: can certainly be improved
    if (lastSendDuration < 1000)
      inter_binary_pkt = DEFAULT_INTER_PKT_TIME / 2;
    else if (lastSendDuration < 2200)
      inter_binary_pkt = DEFAULT_INTER_PKT_TIME - 1000;
}

#ifdef LUM_HISTO

void clearHistogram(uint16_t histo_data[]) {
    for (int i = 0; i < 255; i++) histo_data[i] = 0;
}

void computeHistogram(uint16_t histo_data[], InImageStruct InputImage) {
    clearHistogram(histo_data);

    for (int x = 0; x < CAMDATA_LINE_SIZE; x++)
        for (int y = 0; y < CAMDATA_LINE_SIZE; y++) histo_data[InputImage.data[x][y]]++;
}

long computeMeanLuminosity(uint16_t histo_data[]) {
    long luminosity = 0;

    for (int i = 0; i < 255; i++) luminosity += (long)histo_data[i] * i;

    luminosity = luminosity / (CAMDATA_LINE_SIZE * CAMDATA_LINE_SIZE);

    return luminosity;
}

#endif

// Read from camera buffer or image buffer
size_t fill_ssdv_buffer(uint8_t *buffer, size_t chunk_size, uint8_t *image_buffer, size_t image_buffer_len, size_t i_index) {
  size_t buf_size = 0;

  if ((i_index + chunk_size) < image_buffer_len) {
    buf_size = chunk_size;
  }  else  {
    buf_size = image_buffer_len - i_index;
  }
  // clear the dest buffer
  memset(buffer, 0, chunk_size);
  memcpy(buffer, image_buffer+i_index, buf_size);
  return buf_size;
}

int encode_cam_data(uint8_t* source_image_buf, size_t source_image_size) {

  uint32_t ssdv_last_sent=0;
  size_t i_index = 0;
  uint8_t MY_SSDV_packet_count = 0;
  uint8_t MY_SSDV_enc_buffer[ENC_BUF_SIZE];
  uint8_t MY_SSDV_img_chunk[IMG_CHUNK_SIZE_FOR_SSDV];
  int c;

  long startCamGlobalEncodeTime = 0;
  long startCamPktEncodeTime = 0;
  long stopCamPktEncodeTime = 0;
  long totalEncodeDuration = 0;

  // reset
  totalSendDuration = 0;
  packetcount = 0L;
  count = 0L;    
  // reset for a new image
  inter_binary_pkt = DEFAULT_INTER_PKT_TIME;    

  Serial.printf("encode_cam_data() SSDV. Quality Factor is %d. MSS for packetization is %d\n", MY_SSDV_quality, MY_SSDV_packet_length);

  startCamGlobalEncodeTime = millis();

  // initialise ssdv config structure
  // SSDV_TYPE_NORMAL or SSDV_TYPE_NOFEC, could turn off as LoRa includes some FEC 
  if (ssdv_enc_init(&ssdv, SSDV_TYPE_NOFEC, MY_SSDV_CALLSIGN, MY_SSDV_image_id, MY_SSDV_quality, MY_SSDV_packet_length) != SSDV_OK)
    return (0);
  ssdv_enc_set_buffer(&ssdv, MY_SSDV_enc_buffer);

  Serial.printf("BEGIN-SSDV-i%d-q%d-l%d\n", MY_SSDV_image_id, MY_SSDV_quality, MY_SSDV_packet_length);

  while (1) {
    while ((c = ssdv_enc_get_packet(&ssdv)) == SSDV_FEED_ME) {
      startCamPktEncodeTime = millis();
      // read packet worth of bytes from image buffer
      i_index += fill_ssdv_buffer(MY_SSDV_img_chunk, IMG_CHUNK_SIZE_FOR_SSDV, source_image_buf, source_image_size, i_index);
      
      // ssdv =  struct, imageBuffer = buffer containing image packet, r = size
      ssdv_enc_feed(&ssdv, MY_SSDV_img_chunk, IMG_CHUNK_SIZE_FOR_SSDV);

      stopCamPktEncodeTime = millis();
#ifdef DISPLAY_PACKETIZATION_STATS
      Serial.printf("Feeding SSDV Encoder, i_index = %d | %ld\n", i_index, stopCamPktEncodeTime - startCamPktEncodeTime);
#endif      
      totalEncodeDuration += stopCamPktEncodeTime - startCamPktEncodeTime;
    }
        
    if (c == SSDV_EOI) {
      Serial.print("ssdv_enc_get_packet said EOI\n");
      break;
    }
    else if (c != SSDV_OK) {
      Serial.printf("ssdv_enc_get_packet failed: %d\n", c);
      MY_SSDV_image_id++;
      return (0);
    } 

    Serial.printf("--> Sending SSDV packet #%d\n", MY_SSDV_packet_count);

#ifdef DISPLAY_SSDV_PACKETS
    for (uint8_t i=0; i< MY_SSDV_packet_length; i++) {
      //if (MY_SSDV_enc_buffer[i] < 0x10)
      //  Serial_print("0");
      Serial.printf("%.2X", MY_SSDV_enc_buffer[i]);
    }

    Serial.print("\n");
#endif

    SendPacket(MY_SSDV_enc_buffer, MY_SSDV_packet_length);
    totalSendDuration += lastSendDuration;

    Serial.printf("Total encode+packetization+transmission (ms): %ld\n", millis() - startCamGlobalEncodeTime);
    Serial.printf("Encode (ms): %ld\n", totalEncodeDuration);
    Serial.printf("Transmission (ms): %ld\n", totalSendDuration);
    Serial.printf("Encoded SSDV image file size : %d\n", count);

    MY_SSDV_packet_count++;
    ssdv_last_sent = millis();

    // in case we get stuck in this loop
    if (MY_SSDV_packet_count > MY_SSDV_max_packet_num) {
      Serial.printf("ERROR: MY_SSDV_packet_count > %d\n", MY_SSDV_max_packet_num);
      break; 
    } 
  }

  Serial.printf("Sent %d SSDV packets\n", MY_SSDV_packet_count);
  Serial.printf("END-SSDV-i%d-q%d-l%d-p%d\n", MY_SSDV_image_id, MY_SSDV_quality, MY_SSDV_packet_length, MY_SSDV_packet_count);
  MY_SSDV_image_id++;  
  return (1);
}

void init_ssdv_cam() {
    Serial.println(F("init_ssdv_cam()"));     
}

int ssdv_encode_image(uint8_t* buf, size_t len, bool transmit) {

    int imageStatus = 1;

    transmitting_data=transmit;

    if (transmitting_data == false)
        Serial.println("Transmission is disabled");

    inImageLuminosity = 0;

#ifdef LUM_HISTO
    // TODO
    Serial.printf("inImage luminosity is %ld\n", inImageLuminosity);

#ifdef DARK_THRESHOLD
    if (inImageLuminosity < DARK_THRESHOLD) {
        Serial.printf("inImage luminosity < %d, no transmission\n", DARK_THRESHOLD);
        imageStatus = 0;
        transmitting_data = false;    
    }
    else {
        Serial.printf("inImage luminosity > %d, passed\n", DARK_THRESHOLD);
        imageStatus = 1;
    } 
#endif

#ifdef TEST_LUMINOSITY    
    Serial.println("testing luminosity, disabling transmission");
    transmitting_data = false;
#endif
#endif

    // between 0 and 15
    long randNumber = random(0, 15);
    // change first byte of preambule each new image 0xF0 .. 0xFF
    pktPreamble[0] = 0xF0 + randNumber;
    Serial.printf("Packet image prefix will be %.2X\n", pktPreamble[0]);
    // actually r will always be 0
    int r = encode_cam_data(buf, len);

#if defined TRANSMIT_IMAGE_INDICATION_WAZIGATE && defined USE_XLPP
    if (transmit) {
        // Create lpp payload.
        lpp.reset();
        //we start at channel 10 for the image indication
        uint8_t ch=10;

        Serial.println("Transmit image indication (#pkt, #byte, #min:sec, luminosity) to WaziGate");
        if (imageStatus) {
          lpp.addAnalogOutput(ch, packetcount);
          lpp.addAnalogOutput(ch+1, (float)count/1000.0);

          uint8_t durationMinute = (uint8_t)((float)totalSendDuration/1000.0/60.0);
          float durationSecond = (((float)totalSendDuration/1000.0/60.0) - durationMinute) * 0.6;
          lpp.addAnalogOutput(ch+2, (float)durationMinute + durationSecond);
          lpp.addAnalogOutput(ch+3, (uint8_t)inImageLuminosity);
        }
        else {
          lpp.addAnalogOutput(ch, 0);
          lpp.addAnalogOutput(ch+1, 0.0);
          lpp.addAnalogOutput(ch+2, 0.0);
          lpp.addAnalogOutput(ch+3, (uint8_t)inImageLuminosity);
        }

        int pl;
        // the device address for statistiques on Wazigate would by default {0x26, 0x01, UCAM_ADDR1+1, UCAM_ADDR2};
        DevAddr[2] = (unsigned char)((uint8_t)DevAddr[2]+1);
        pl=local_aes_lorawan_create_pkt(lpp.buf, lpp.len, 0);
        // set back the correct device addr for image packets
        DevAddr[2] = (unsigned char)((uint8_t)DevAddr[2]-1);
#ifdef DELAY_WITH_LIGHT_SLEEP        
        Serial.println("Going light sleep 5s");
        Serial.flush();
        esp_sleep_enable_timer_wakeup(5000000);
        esp_light_sleep_start();
#else        
        delay(5000);
#endif
#ifdef WITH_LORA_MODULE      
        if (LT.transmit(lpp.buf, pl, 10000, MAX_DBM, WAIT_TX))
            return 0;
        else
            // the only case where the function can return 1
            return 1;
#endif            
    }
#endif 
    return r;   
}

#endif // WITH_SSDV_CAM
