interface Flood {
    //command void called();
    command error_t send(uint16_t dest, uint8_t protocol, uint8_t *payload);
    event void receive(pack *myMsg);
}