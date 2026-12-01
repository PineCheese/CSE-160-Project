

interface Socket {
    command uint8_t socket();
    command void bind(uint8_t index, uint8_t addressReceived, uint8_t portID);
    command void listen(uint8_t index, uint8_t backlog);
    command uint8_t accept(uint8_t acceptIndex);
    command error_t connect(uint8_t index, uint8_t remoteAddress, uint8_t portID);
    command uint8_t write(uint8_t index, uint8_t *buffer, uint8_t length);
    command void read(uint8_t index, uint8_t *buffer, uint8_t capacity);
    command void close(uint8_t index);


}