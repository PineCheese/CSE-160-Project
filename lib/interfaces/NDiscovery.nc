interface NDiscovery {
    command void start();
    command void printNeighbors();
    command error_t send(uint16_t dest, uint8_t protocol, uint8_t *payload);
    event void receive(pack *myMsg);
    command void updateNeighbor(uint16_t neighbor, uint16_t sequenceNumber);
}