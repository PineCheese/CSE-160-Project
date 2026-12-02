

interface Socket {
    command uint8_t socket();
    command int8_t bind(uint8_t index, uint8_t addressReceived, uint8_t portID);
    command int8_t listen(uint8_t index, uint8_t backlog);
    command uint8_t accept(uint8_t acceptIndex);        // new index, 0 = nothing ready (would block)
    command error_t connect(uint8_t index, uint8_t remoteAddress, uint8_t portID);
    command int16_t write(uint8_t index, uint8_t *buffer, uint8_t length);    
    command int16_t read(uint8_t index, uint8_t *buffer, uint8_t capacity);   
    command int8_t close(uint8_t index);
    command int8_t peer(uint8_t index, uint8_t *remoteAddress, uint8_t *remotePort);
}
