#include "../../includes/packet.h"

interface TCP {
   command error_t listen(uint8_t localPort);
   command error_t startingSend(uint16_t dest, uint8_t srcPort, uint8_t destPort, uint16_t bytes);
   command error_t receive(pack *package);
   command error_t closeConnection(uint16_t dest, uint8_t srcPort, uint8_t destPort);
   command error_t consumerControl(uint8_t localPort, uint16_t remote, uint8_t remotePort, uint8_t pause);
   command error_t listenStream(uint8_t localPort);
   command error_t stopListen(uint8_t localPort);
   command error_t acceptReady(uint8_t listenPort, uint16_t *remote, uint8_t *remotePort);
   command int16_t write(uint8_t localPort, uint16_t remote, uint8_t remotePort, uint8_t *buffer, uint8_t length);
   command int16_t read(uint8_t localPort, uint16_t remote, uint8_t remotePort, uint8_t *buffer, uint8_t capacity);
}