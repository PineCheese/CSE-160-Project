
interface Application {
    command void startingSend(uint16_t dest, uint8_t srcPort, uint8_t destPort, uint16_t bytes);
    command void readData(message_t* msg, void* payload, uint8_t len);
    command void socketSend(uint8_t indexLocal);
}