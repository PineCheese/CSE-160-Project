

module ApplicationP {
    provides interface Application;

    uses interface Socket;

}

implementation {
    #define LENGTHTEXT 256
    #define MAXCONNECTIONS 2
    uint8_t used = 0;
    char text[LENGTHTEXT];
    uint8_t textGenerated = 1;
    typedef struct {
        uint16_t dest;
        uint8_t srcPort;
        uint8_t destPort;
        uint16_t bytesToSend;
        uint16_t sentBytes;

        uint8_t indexLocally; // This is the value obtained from the socket module

    } applicationData;

    // typedef struct {
    //     uint8_t packetData;
    // } packet;
    // packet packet[20];
    applicationData data[MAXCONNECTIONS];
    //Generate text we will send
    //Is using prior knowledge that the packet size is 11 bytes per
    //Call this function to generate a new set of text to send
    void generateText(){

        uint8_t packets = 0;
        uint16_t length = LENGTHTEXT;
        uint16_t i = 0;
        for(i = 0; i < ((length - 1) * textGenerated); i = i + textGenerated){
            if((i/textGenerated) % 11 == 0){
                text[i/textGenerated] = '(';
            } else if((i/textGenerated) % 11 == 1){
                test[i/textGenerated] = packets;
                packets++;
            } else if((i/textGenerated) % 11 == 2){
                test[i/textGenerated] = ')';
            } else {
                text[i/textGenerated] = 'A' + (i % 26);
            }
        }
        text[LENGTHTEXT - 1] = 0x0A; // Value 10 which is newline according to the doc
        textGenerated = textGenerated + 2; // +2 instead of +1 so that all alphabet is included, not just even half the time
    }


    command void Application.startingSend(uint16_t dest, uint8_t srcPort, uint8_t destPort, uint16_t bytes){
        data[used].dest = dest;
        data[used].srcPort = srcPort;
        data[used].destPort = destPort;
        data[used].bytesToSend = bytes;

        //Need to call socket in here then update index
    }

    //On receiving data
    command void Application.readData(message_t* msg, void* payload, uint8_t len){
        uint8_t i = 0;

        //Need a proper memcpy for the data
        // memcpy(received, myMsg->payload, sizeof(received));
        dbg(SOCKET_CHANNEL, "Printing:");
        for(i = 0; i < len; i++){
            dbg_clear(SOCKET_CHANNEL, "%hu", payload[i]);
        }
        dbg(SOCKET_CHANNEL, "\n");
    }

    
    


}