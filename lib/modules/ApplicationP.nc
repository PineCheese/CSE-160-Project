#include "../../includes/channels.h"

module ApplicationP {
    provides interface Application;

    uses interface Socket;
    uses interface Timer<TMilli> as appTimer;

}

implementation {
    #define LENGTHTEXT 256
    #define MAXCONNECTIONS 2
    #define MAX_SEND 32
    #define BYTES 256

    uint8_t used = 0;
    char text[LENGTHTEXT];
    char printText[MAXCONNECTIONS][LENGTHTEXT];
    uint8_t textGenerated = 1;
    typedef struct {
        uint16_t dest;
        uint8_t srcPort;
        uint8_t destPort;
        uint16_t bytesToSend;
        uint16_t sentBytes;
        uint8_t tag;

        uint8_t indexLocally; // This is the value obtained from the socket module

    } applicationData;

    // typedef struct {
    //     uint8_t packetData;
    // } packet;
    // packet packet[20];
    applicationData data[MAXCONNECTIONS];

    //Array for data to send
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
                text[i/textGenerated] = packets;
                packets++;
            } else if((i/textGenerated) % 11 == 2){
                text[i/textGenerated] = ')';
            } else {
                text[i/textGenerated] = 'A' + (i % 26);
            }
        }
        text[LENGTHTEXT - 1] = 0x0A; // Value 10 which is newline according to the doc
        textGenerated = textGenerated + 2; // +2 instead of +1 so that all alphabet is included, not just even half the time
    }

    command void Application.socketSend(uint8_t indexLocal){
        uint16_t remainingBytes = data[indexLocal].bytesToSend - data[indexLocal].sentBytes;
        uint8_t len = 0;

        if(remainingBytes == 0){
            return;
        }
        len = (remainingBytes > MAX_SEND) ? MAX_SEND : (uint8_t) remainingBytes;

        //Need to send bytes


    }

    event void appTimer.fired(){

    }

    command void Application.startingServer(uint8_t port){

    }                                                 

    command void Application.startSend(uint8_t srcPort){

    }                                                  
    command void Application.pauseRead(uint16_t remote, uint8_t remotePort, uint8_t pause){

    } 

    command void Application.startingSend(uint16_t dest, uint8_t srcPort, uint8_t destPort, uint8_t tag){
        uint8_t slot = 0;
        uint8_t i = 0;
        if(used >= MAXCONNECTIONS){
            return;
        }
        slot = call Socket.socket(); // Get the index number being used for this
        // 0 means no connection allocated due to space issues
        if(slot == 0){
            return;
        }
        
        call Socket.bind(slot, TOS_NODE_ID, srcPort);

        if(call Socket.connect(slot, dest, destPort) != SUCCESS){
            call Socket.close(slot);
            return;
        }

        generateText();
        for(i = 0; i < LENGTHTEXT; i++){
            printText[used][i] = text[i];
        }
        data[used].dest = dest;
        data[used].srcPort = srcPort;
        data[used].destPort = destPort;
        data[used].bytesToSend = BYTES;
        data[used].sentBytes = 0;
        data[used].indexLocally = slot;
        data[used].tag = tag;
        used++;


    }

    //On receiving data
    command void Application.readData(message_t* msg, void* payload, uint8_t len){
        uint8_t i = 0;
        uint8_t *bytes = (uint8_t *)payload;


        
        dbg(SOCKET_CHANNEL, "Printing:");
        for(i = 0; i < len; i++){
            dbg_clear(SOCKET_CHANNEL, "%c", bytes[i]);
        }
        dbg_clear(SOCKET_CHANNEL, "\n");
    }

    
    


}