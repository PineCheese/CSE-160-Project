#include "../../includes/channels.h"

module ApplicationP {
    provides interface Application;

    uses interface Socket;
    uses interface Timer<TMilli> as appTimer;

}

implementation {
    #define LENGTHTEXT 256
    #define MAXCONNECTIONS 2
    #define MAXSERVED 3        // accepted sockets a server node serves at once
    #define MAX_SEND 32
    #define MAX_READ 19        // client read buffer size, so reads can be partial
    #define SERVER_CHUNK 32    // server read/echo buffer size
    #define BYTES 256
    #define APP_TICK 500       // ms between service passes
    #define LINGER_TICKS 120    // after a validated echo the socket stays open this many ticks (10 s), a new socketStart reuses it

    // same values as SocketP/TCPP
    #define SOCK_WOULD_BLOCK -6
    #define SOCK_EOF -7

    uint8_t used = 0;
    uint8_t serverSlot = 0;
    uint8_t serverPort = 0;
    uint8_t timerRunning = 0;
    char text[LENGTHTEXT];
    char printText[MAXCONNECTIONS][LENGTHTEXT];
    uint8_t textGenerated = 1;
    typedef struct {
        uint16_t dest;
        uint8_t srcPort;
        uint8_t destPort;
        uint16_t bytesToSend;
        uint16_t sentBytes;
        uint16_t echoedBytes;   // echo bytes read back and checked against printText
        uint8_t tag;

        uint8_t indexLocally; // This is the value obtained from the socket module
        uint8_t released;
        uint8_t finished;     // done or failed, socket closed
        uint8_t lingerLeft;   // ticks left before the socket closes after a validated message

    } applicationData;

    // typedef struct {
    //     uint8_t packetData;
    // } packet;
    // packet packet[20];
    applicationData data[MAXCONNECTIONS];

    // One row per accepted connection on the server
    typedef struct {
        uint8_t indexLocally;   // index returned by Socket.accept
        uint16_t remote;
        uint8_t remotePort;
        uint8_t pending[SERVER_CHUNK];  // bytes read but not yet fully echoed
        uint8_t pendingLen;
        uint8_t pendingSent;
        uint16_t received;
        uint16_t echoed;
        uint8_t paused;
        uint8_t active;
    } servedData;
    servedData served[MAXSERVED];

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
                text[i/textGenerated] = '0' + (packets % 10); // a plain counter hits 10 = newline, only the last byte may be one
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

    //The timer is shared by clients and server, start it only once
    void startTimerOnce(){
        if(timerRunning == 0){
            timerRunning = 1;
            call appTimer.startPeriodic(APP_TICK);
        }
    }

    void finishClient(uint8_t row){
        data[row].finished = 1;
        call Socket.close(data[row].indexLocally);
    }

    //Print bytes as text on one line, the newline byte shows as \n so the log line is not cut
    void printBytes(uint8_t *bytes, uint16_t len){
        uint16_t i = 0;
        for(i = 0; i < len; i++){
            if(bytes[i] == 0x0A){
                dbg_clear(SOCKET_CHANNEL, "\\n");
            } else {
                dbg_clear(SOCKET_CHANNEL, "%c", bytes[i]);
            }
        }
        dbg_clear(SOCKET_CHANNEL, "\n");
    }

    //Take at most one new connection from the listening socket
    void acceptNew(){
        uint8_t newIndex = 0;
        uint8_t row = 0;
        uint8_t remoteNode = 0;
        uint8_t remotePort = 0;
        uint32_t currentTime = call appTimer.getNow();

        if(serverSlot == 0){
            return;
        }
        for(row = 0; row < MAXSERVED; row++){
            if(served[row].active == 0){
                break;
            }
        }
        if(row == MAXSERVED){
            return; // no free row, the connection waits in the listen queue
        }
        newIndex = call Socket.accept(serverSlot);
        if(newIndex == 0){
            return; // nothing ready
        }
        call Socket.peer(newIndex, &remoteNode, &remotePort);
        served[row].indexLocally = newIndex;
        served[row].remote = remoteNode;
        served[row].remotePort = remotePort;
        served[row].pendingLen = 0;
        served[row].pendingSent = 0;
        served[row].received = 0;
        served[row].echoed = 0;
        served[row].paused = 0;
        served[row].active = 1;
        dbg(SOCKET_CHANNEL, "t=%u node=%hu fd=%hhu ACCEPT local=%hu:%hhu remote=%hu:%hhu\n",
            currentTime, TOS_NODE_ID, newIndex, TOS_NODE_ID, serverPort, remoteNode, remotePort);
    }

    //One pass for one accepted connection: flush pending echo first, then read more
    void serveOne(uint8_t row){
        uint32_t currentTime = call appTimer.getNow();
        uint8_t left = 0;
        uint8_t i = 0;
        int16_t r = 0;

        if(served[row].pendingSent < served[row].pendingLen){
            left = served[row].pendingLen - served[row].pendingSent;
            r = call Socket.write(served[row].indexLocally, &served[row].pending[served[row].pendingSent], left);
            if(r > 0){
                served[row].pendingSent += r;
                served[row].echoed += r;
                dbg(SOCKET_CHANNEL, "t=%u node=%hu fd=%hhu ECHO_WRITE asked=%hhu wrote=%d remote=%hu:%hhu\n",
                    currentTime, TOS_NODE_ID, served[row].indexLocally, left, r, served[row].remote, served[row].remotePort);
            } else if(r != SOCK_WOULD_BLOCK){
                dbg(SOCKET_CHANNEL, "t=%u node=%hu fd=%hhu echo write error %d\n", currentTime, TOS_NODE_ID, served[row].indexLocally, r);
                call Socket.close(served[row].indexLocally);
                served[row].active = 0;
                return;
            }
        }

        // only read more when everything already read was echoed back
        if(served[row].pendingSent == served[row].pendingLen && served[row].paused == 0){
            r = call Socket.read(served[row].indexLocally, served[row].pending, SERVER_CHUNK);
            if(r > 0){
                served[row].pendingLen = r;
                served[row].pendingSent = 0;
                served[row].received += r;
                dbg(SOCKET_CHANNEL, "t=%u node=%hu fd=%hhu READ got=%d total=%hu remote=%hu:%hhu\n",
                    currentTime, TOS_NODE_ID, served[row].indexLocally, r, served[row].received, served[row].remote, served[row].remotePort);
                dbg(SOCKET_CHANNEL, "node=%hu fd=%hhu RECEIVED_TEXT remote=%hu:%hhu: ", TOS_NODE_ID, served[row].indexLocally, served[row].remote, served[row].remotePort);
                printBytes(served[row].pending, served[row].pendingLen);
                for(i = 0; i < served[row].pendingLen; i++){
                    if(served[row].pending[i] == 0x0A){
                        dbg(SOCKET_CHANNEL, "t=%u node=%hu fd=%hhu MESSAGE_END remote=%hu:%hhu\n",
                            currentTime, TOS_NODE_ID, served[row].indexLocally, served[row].remote, served[row].remotePort);
                    }
                }
            } else if(r == SOCK_EOF){
                dbg(SOCKET_CHANNEL, "t=%u node=%hu fd=%hhu CLOSED_BY_PEER received=%hu echoed=%hu remote=%hu:%hhu\n",
                    currentTime, TOS_NODE_ID, served[row].indexLocally, served[row].received, served[row].echoed, served[row].remote, served[row].remotePort);
                call Socket.close(served[row].indexLocally);
                served[row].active = 0;
            } else if(r != SOCK_WOULD_BLOCK){
                dbg(SOCKET_CHANNEL, "t=%u node=%hu fd=%hhu read error %d\n", currentTime, TOS_NODE_ID, served[row].indexLocally, r);
                call Socket.close(served[row].indexLocally);
                served[row].active = 0;
            }
        }
    }

    //One pass for one client row: write the next piece, then read the echo
    command void Application.socketSend(uint8_t indexLocal){
        uint32_t currentTime = call appTimer.getNow();
        uint16_t remainingBytes = 0;
        uint8_t echo[MAX_READ];
        uint8_t len = 0;
        uint8_t i = 0;
        int16_t written = 0;
        int16_t got = 0;

        if(indexLocal >= used || data[indexLocal].finished == 1){
            return;
        }
        remainingBytes = data[indexLocal].bytesToSend - data[indexLocal].sentBytes;

        if(remainingBytes > 0){
            len = (remainingBytes > MAX_SEND) ? MAX_SEND : (uint8_t) remainingBytes;

            written = call Socket.write(data[indexLocal].indexLocally, (uint8_t *) &printText[indexLocal][data[indexLocal].sentBytes], len);

            if(written > 0){
                data[indexLocal].sentBytes += written;
                dbg(SOCKET_CHANNEL, "t=%u node=%hu fd=%hhu WRITE asked=%hhu wrote=%d total=%hu local=%hhu remote=%hu:%hhu\n",
                    currentTime, TOS_NODE_ID, data[indexLocal].indexLocally, len, written, data[indexLocal].sentBytes,
                    data[indexLocal].srcPort, data[indexLocal].dest, data[indexLocal].destPort);
            } else if(written != SOCK_WOULD_BLOCK){
                dbg(SOCKET_CHANNEL, "t=%u node=%hu fd=%hhu write error %d\n", currentTime, TOS_NODE_ID, data[indexLocal].indexLocally, written);
                finishClient(indexLocal);
                return;
            }
        }

        // the echo comes back while we are still writing
        got = call Socket.read(data[indexLocal].indexLocally, echo, MAX_READ);
        if(got > 0){
            for(i = 0; i < got; i++){
                if(echo[i] != (uint8_t) printText[indexLocal][data[indexLocal].echoedBytes + i]){
                    dbg(SOCKET_CHANNEL, "t=%u node=%hu fd=%hhu ECHO_BAD at byte %hu\n",
                        currentTime, TOS_NODE_ID, data[indexLocal].indexLocally, data[indexLocal].echoedBytes + i);
                    finishClient(indexLocal);
                    return;
                }
            }
            data[indexLocal].echoedBytes += got;
            dbg(SOCKET_CHANNEL, "t=%u node=%hu fd=%hhu ECHO_READ got=%d total=%hu\n",
                currentTime, TOS_NODE_ID, data[indexLocal].indexLocally, got, data[indexLocal].echoedBytes);
            dbg(SOCKET_CHANNEL, "node=%hu fd=%hhu ECHO_TEXT local=%hhu: ", TOS_NODE_ID, data[indexLocal].indexLocally, data[indexLocal].srcPort);
            printBytes(echo, got);
            if(data[indexLocal].echoedBytes == data[indexLocal].bytesToSend){
                dbg(SOCKET_CHANNEL, "node=%hu fd=%hhu FULL_MESSAGE local=%hhu: ", TOS_NODE_ID, data[indexLocal].indexLocally, data[indexLocal].srcPort);
                printBytes((uint8_t *) printText[indexLocal], data[indexLocal].bytesToSend);
                dbg(SOCKET_CHANNEL, "t=%u node=%hu fd=%hhu ECHO_OK bytes=%hu local=%hhu remote=%hu:%hhu\n",
                    currentTime, TOS_NODE_ID, data[indexLocal].indexLocally, data[indexLocal].echoedBytes,
                    data[indexLocal].srcPort, data[indexLocal].dest, data[indexLocal].destPort);
                data[indexLocal].released = 0;      // message done, keep the socket open for a while
                data[indexLocal].lingerLeft = LINGER_TICKS;
            }
        } else if(got != SOCK_WOULD_BLOCK){
            dbg(SOCKET_CHANNEL, "t=%u node=%hu fd=%hhu read error %d (echoed %hu)\n",
                currentTime, TOS_NODE_ID, data[indexLocal].indexLocally, got, data[indexLocal].echoedBytes);
            finishClient(indexLocal);
        }

    }

    event void appTimer.fired(){

        uint8_t i = 0;
        acceptNew();
        for(i = 0; i < MAXSERVED; i++){
            if(served[i].active == 1){
                serveOne(i);
            }
        }
        for(i = 0; i < used; i++){
            if(data[i].released == 1 && data[i].finished == 0){
                call Application.socketSend(i);
            } else if(data[i].lingerLeft > 0 && data[i].finished == 0){
                data[i].lingerLeft--;
                if(data[i].lingerLeft == 0){
                    dbg(SOCKET_CHANNEL, "t=%u node=%hu fd=%hhu CLOSE local=%hhu remote=%hu:%hhu\n", call appTimer.getNow(), TOS_NODE_ID,
                        data[i].indexLocally, data[i].srcPort, data[i].dest, data[i].destPort);
                    finishClient(i);
                }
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
        serverPort = port;
        startTimerOnce();   // the timer accepts and serves
        dbg(SOCKET_CHANNEL, "t=%u Node:%hu listening on port:%hu\n", currentTime, TOS_NODE_ID, port);

    }                                                 

    command void Application.startSend(uint8_t srcPort){
        uint8_t i = 0;
        for(i = 0; i < used; i++){
            if(data[i].srcPort == srcPort && data[i].finished == 0){
                if(data[i].released == 1){
                    dbg(SOCKET_CHANNEL, "node:%hu:%hu is already sending\n", TOS_NODE_ID, srcPort);
                    return;
                }
                data[i].sentBytes = 0;        // a second start sends the message again on the same open socket
                data[i].echoedBytes = 0;
                data[i].lingerLeft = 0;
                data[i].released = 1;
                dbg(SOCKET_CHANNEL, "Release on node:%hu:%hu\n", TOS_NODE_ID, srcPort);
                startTimerOnce();
                return;
            }
        }
        dbg(SOCKET_CHANNEL, "Nothing on node:%hu:%hu", TOS_NODE_ID, srcPort);
    }                                                  

    //Pause or resume reading on one accepted socket, found by the client's node and port
    command void Application.pauseRead(uint16_t remote, uint8_t remotePort, uint8_t pause){
        uint8_t i = 0;
        uint32_t currentTime = call appTimer.getNow();
        for(i = 0; i < MAXSERVED; i++){
            if(served[i].active == 1 && served[i].remote == remote && served[i].remotePort == remotePort){
                served[i].paused = pause;
                dbg(SOCKET_CHANNEL, "t=%u node=%hu fd=%hhu %s remote=%hu:%hhu\n", currentTime, TOS_NODE_ID,
                    served[i].indexLocally, (pause == 1) ? "PAUSE" : "RESUME", remote, remotePort);
                return;
            }
        }
        dbg(SOCKET_CHANNEL, "t=%u node=%hu no accepted socket for remote=%hu:%hhu\n", currentTime, TOS_NODE_ID, remote, remotePort);
    } 

    command void Application.startingSend(uint16_t dest, uint8_t srcPort, uint8_t destPort, uint8_t tag){
        uint8_t slot = 0;
        uint8_t row = 0;
        uint16_t i = 0;
        uint32_t currentTime = call appTimer.getNow();
        // reuse the row of a client that already closed, otherwise take the next free one
        for(row = 0; row < used; row++){
            if(data[row].finished == 1){
                break;
            }
        }
        if(row == MAXCONNECTIONS){
            return;
        }
        if(tag == 0x0A){
            tag = '?'; // a newline inside the message would end it early
        }
        slot = call Socket.socket(); // Get the index number being used for this
        // 0 means no connection allocated due to space issues
        if(slot == 0){
            return;
        }
        
        if(call Socket.bind(slot, TOS_NODE_ID, srcPort) != 0){
            dbg(SOCKET_CHANNEL, "Failure on Bind\n");
            call Socket.close(slot);
            return;
        }

        if(call Socket.connect(slot, dest, destPort) != SUCCESS){
            call Socket.close(slot);
            return;
        }
        
        generateText();
        for(i = 0; i < LENGTHTEXT; i++){
            printText[row][i] = text[i];
        }
        printText[row][1] = tag; // the message starts (tag)... so the server log shows which client it is
        data[row].dest = dest;
        data[row].srcPort = srcPort;
        data[row].destPort = destPort;
        data[row].bytesToSend = BYTES;
        data[row].sentBytes = 0;
        data[row].echoedBytes = 0;
        data[row].indexLocally = slot;
        data[row].tag = tag;
        data[row].released = 0;
        data[row].finished = 0;
        data[row].lingerLeft = 0;
        dbg(SOCKET_CHANNEL, "t=%u node=%hu fd=%hhu CONNECT local=%hhu remote=%hu:%hhu\n", currentTime, TOS_NODE_ID, slot, srcPort, dest, destPort);
        if(row == used){
            used++;
        }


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