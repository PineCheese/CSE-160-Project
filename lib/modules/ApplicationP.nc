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
    uint8_t serverSlot = 0;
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
        uint8_t released;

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
        uint32_t i = 0;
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
        uint32_t currentTime = call appTimer.getNow();
        uint16_t remainingBytes = data[indexLocal].bytesToSend - data[indexLocal].sentBytes;
        uint8_t len = 0;
        int16_t written = 0;

        if(remainingBytes == 0){
            return;
        }
        len = (remainingBytes > MAX_SEND) ? MAX_SEND : (uint8_t) remainingBytes;

        written = call Socket.write(data[indexLocal].indexLocally, (uint8_t *) &printText[indexLocal][data[indexLocal].sentBytes], len);

        if(written > 0){
            data[indexLocal].sentBytes += written;
            dbg(SOCKET_CHANNEL, "node %hu:%hu -> %hu:%hu sent %hu bytes, total bytes sent: %hu\n", TOS_NODE_ID, data[indexLocal].srcPort, data[indexLocal].dest, data[indexLocal].destPort, written, data[indexLocal].sentBytes);
        } else {
            dbg(SOCKET_CHANNEL, "node %hu:%hu -> %hu:%hu sent %hu bytes, total bytes sent: %hu\n", TOS_NODE_ID, data[indexLocal].srcPort, data[indexLocal].dest, data[indexLocal].destPort, written, data[indexLocal].sentBytes);
        }


    }

    event void appTimer.fired(){

        uint8_t i = 0;
        for(i = 0; i < used; i++){
            if(data[i].released == 1){
                call Application.socketSend(i);
            }
        }
    }

    command void Application.startingServer(uint8_t port){
        //Calls socket, gets the index
        uint8_t slot = call Socket.socket();
        uint32_t currentTime = call appTimer.getNow();
        if(slot == 0){
            dbg(SOCKET_CHANNEL, "No connection available\n");
            return;
        }
        //Binds the connection
        if(call Socket.bind(slot, TOS_NODE_ID, port) != 0){
            dbg(SOCKET_CHANNEL, "Failure on Bind\n");
            call Socket.close(slot);
            return;
        }
        //Ensures listening is working
        if(call Socket.listen(slot, 2) != 0){
            dbg(SOCKET_CHANNEL, "Failure on listen\n");
            call Socket.close(slot);
            return;
        }
        serverSlot = slot;
        dbg(SOCKET_CHANNEL, "t=%u Node:%hu listening on port:%hu\n", currentTime, TOS_NODE_ID, port);

    }                                                 

    command void Application.startSend(uint8_t srcPort){
        uint8_t i = 0;
        for(i = 0; i < used; i++){
            if(data[i].srcPort == srcPort){
                data[i].released = 1;
                dbg(SOCKET_CHANNEL, "Release on node:%hu:%hu\n", TOS_NODE_ID, srcPort);
                call appTimer.startPeriodic(500);
                return;
            }
        }
        dbg(SOCKET_CHANNEL, "Nothing on node:%hu:%hu", TOS_NODE_ID, srcPort);
    }                                                  
    command void Application.pauseRead(uint16_t remote, uint8_t remotePort, uint8_t pause){

    } 

    command void Application.startingSend(uint16_t dest, uint8_t srcPort, uint8_t destPort, uint8_t tag){
        uint8_t slot = 0;
        uint16_t i = 0;
        uint32_t currentTime = call appTimer.getNow();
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
        dbg(SOCKET_CHANNEL, "node=%u fd=%hhu\n", data[used].dest, data[used].indexLocally);
        used++;


    }

    //On receiving data
    command void Application.readData(message_t* msg, void* payload, uint8_t len){
        uint8_t i = 0;
        uint8_t *bytes = (uint8_t *)payload;
        uint32_t currentTime = call appTimer.getNow();


        
        dbg(SOCKET_CHANNEL, "Printing:");
        for(i = 0; i < len; i++){
            dbg_clear(SOCKET_CHANNEL, "%c", bytes[i]);
        }
        dbg_clear(SOCKET_CHANNEL, "\n");
    }

    
    


}