
interface Application {
    command void startingServer(uint8_t port);                                                  // cmdStreamServer
    command void startingSend(uint16_t dest, uint8_t srcPort, uint8_t destPort, uint8_t tag);   // cmdStreamClient (4th parameter was bytes)
    command void startSend(uint8_t srcPort);                                                    // cmdStreamStart
    command void pauseRead(uint16_t remote, uint8_t remotePort, uint8_t pause);                 // pause/resume one accepted socket
    command void readData(message_t* msg, void* payload, uint8_t len);
    command void socketSend(uint8_t indexLocal);                                                // one service pass for client row indexLocal
}