#include "../../includes/packet.h"

interface TCP {
   command error_t listen(uint8_t localPort);
   command error_t connect(uint8_t localPort, uint16_t remoteAddr, uint8_t remotePort);
   command uint16_t write(uint8_t localPort, uint16_t remoteAddr, uint8_t remotePort, uint8_t *buff, uint16_t len);
   command uint16_t read(uint8_t localPort, uint16_t remoteAddr, uint8_t remotePort, uint8_t *buff, uint16_t len);
   command error_t close(uint8_t localPort, uint16_t remoteAddr, uint8_t remotePort);
   command error_t receive(pack *package);
}