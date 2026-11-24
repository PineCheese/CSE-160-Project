#include "../../includes/packet.h"

interface TCP {
   command error_t listen(uint8_t localPort);
   command error_t startingSend(uint16_t dest, uint8_t srcPort, uint8_t destPort, uint16_t bytes);
   command error_t receive(pack *package);
   command error_t closeConnection(uint16_t dest, uint8_t srcPort, uint8_t destPort);
   command error_t consumerControl(uint8_t localPort, uint16_t remote, uint8_t remotePort, uint8_t pause);
}