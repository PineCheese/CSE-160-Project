#include "../../includes/packet.h"

interface TCP {
   command error_t listen(uint8_t localPort);
   command error_t startingSend(uint16_t dest, uint8_t srcPort, uint8_t destPort, uint16_t bytes);
   command error_t receive(pack *package);
}