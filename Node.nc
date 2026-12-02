/*
 * ANDES Lab - University of California, Merced
 * This class provides the basic functions of a network node.
 *
 * @author UCM ANDES Lab
 * @date   2013/09/03
 *
 */
#include <Timer.h>
#include "includes/command.h"
#include "includes/packet.h"
#include "includes/CommandMsg.h"
#include "includes/sendInfo.h"
#include "includes/channels.h"
#include "includes/protocol.h"

module Node{
   uses interface Boot;

   uses interface SplitControl as AMControl;
   //uses interface Receive;

   //uses interface SimpleSend as Sender;

   uses interface CommandHandler;

   uses interface NDiscovery;
   //uses interface Flood;

   uses interface DistanceVector;
   uses interface IP;

   uses interface TCP;

   uses interface Application;
}

implementation{
   //pack sendPackage;

   // Prototypes
   //void makePack(pack *Package, uint16_t src, uint16_t dest, uint16_t TTL, uint16_t Protocol, uint16_t seq, uint8_t *payload, uint8_t length);

   event void Boot.booted(){
      call AMControl.start();

      dbg(GENERAL_CHANNEL, "Booted\n");

      
      
   }

   event void AMControl.startDone(error_t err){
      if(err == SUCCESS){
         dbg(GENERAL_CHANNEL, "Radio On\n");
         call NDiscovery.start();
         //call NDiscovery.printNeighbors();
         //call Flood.called();
         call DistanceVector.start();
      }else{
         //Retry until successful
         call AMControl.start();
         // NDiscovery.printNeighbors();
         //call Flood.called();
      }

   }

   event void AMControl.stopDone(error_t err){}
/*
   event message_t* Receive.receive(message_t* msg, void* payload, uint8_t len){
      dbg(GENERAL_CHANNEL, "Packet Received\n");
      if(len==sizeof(pack)){
         pack* myMsg=(pack*) payload;
         dbg(GENERAL_CHANNEL, "Package Payload: %s\n", myMsg->payload);
         return msg;
      }
      dbg(GENERAL_CHANNEL, "Unknown Packet Type %d\n", len);
      return msg;
   }
*/

   event void CommandHandler.ping(uint16_t destination, uint8_t *payload){
      uint8_t ttl = MAX_TTL;
      dbg(GENERAL_CHANNEL, "PING EVENT \n");
      if(payload[0] == 'T' && payload[1] == 'T' && payload[2] == 'L' && payload[3] >= '0' && payload[3] <= '9'){
         ttl = payload[3] - '0';
         if(payload[4] >= '0' && payload[4] <= '9'){
            ttl = ttl * 10 + (payload[4] - '0');
         }
      }
      call IP.sendWithTTL(destination, PROTOCOL_PING, ttl, payload);
   }

   // Newly added
   /*
   event void Flood.receive(pack *myMsg){
      switch(myMsg->protocol){
         case PROTOCOL_PING:
            dbg(FLOODING_CHANNEL, "PING from %hhu: %s\n", myMsg -> src, myMsg -> payload);
            call Flood.send(myMsg->src, PROTOCOL_PINGREPLY, myMsg -> payload);
            break;

         case PROTOCOL_PINGREPLY:
            dbg(FLOODING_CHANNEL, "PING_REPLY from %hhu: %s\n", myMsg -> src, myMsg -> payload);
            break;

         default:
            // dbg(GENERAL_CHANNEL, "Unknown protocol %hhu from %hhu\n", myMsg -> protocol, myMsg -> src);
      }
   }
   */

    event void IP.receive(pack *myMsg){
      switch(myMsg->protocol){
         case PROTOCOL_PING:
            dbg(GENERAL_CHANNEL, "PING from %hhu: %s\n", myMsg -> src, myMsg -> payload);
            call IP.send(myMsg->src, PROTOCOL_PINGREPLY, (uint8_t*) myMsg -> payload);
            break;

         case PROTOCOL_PINGREPLY:
            dbg(GENERAL_CHANNEL, "PING_REPLY from %hhu: %s\n", myMsg -> src, myMsg -> payload);
            break;

         case PROTOCOL_TCP:
            call TCP.receive(myMsg);
            break;

         default:
            dbg(GENERAL_CHANNEL, "Unknown protocol %hhu from %hhu\n", myMsg -> protocol, myMsg -> src);
      }
   }

   event void NDiscovery.receive(pack *myMsg){
      switch(myMsg->protocol){
 
         case PROTOCOL_NEIGHPING:
            // dbg(NEIGHBOR_CHANNEL, "PING from %hhu: %s\n", myMsg -> src, myMsg -> payload);
            call NDiscovery.send(myMsg->src, PROTOCOL_NEIGHPINGREPLY, (uint8_t*)myMsg -> payload);
            break;

         case PROTOCOL_NEIGHPINGREPLY:
            // dbg(NEIGHBOR_CHANNEL, "PING_REPLY from %hhu: %s\n", myMsg -> src, (uint8_t*)myMsg -> payload);
 
            call NDiscovery.updateNeighbor(myMsg -> src, myMsg -> seq);
            call NDiscovery.printNeighbors();
            break;

         default:
            // dbg(GENERAL_CHANNEL, "Unknown protocol %hhu from %hhu\n", myMsg -> protocol, myMsg -> src);
      }
   }

   event void DistanceVector.receive(pack *myMsg){
      switch(myMsg->protocol){
         case PROTOCOL_ROUTINGPING:
            dbg(ROUTING_CHANNEL, "RECEIVED Node.nc\n");
            call DistanceVector.receivedTuple(myMsg);
         // case PROTOCOL_ROUTINGPINGREPLY:
         default:

          
      }
   }

   event void CommandHandler.printNeighbors(){
      call NDiscovery.printNeighbors();
   }

   event void CommandHandler.printRouteTable(){
      call DistanceVector.printTable();
   }

   event void CommandHandler.printLinkState(){}

   event void CommandHandler.printDistanceVector(){}

   event void CommandHandler.setTestServer(uint8_t port){
      call TCP.listen(port); //listens on port 20
   }

   event void CommandHandler.setTestClient(uint16_t dest, uint8_t srcPort, uint8_t destPort, uint16_t bytes){
      call TCP.startingSend(dest, srcPort, destPort, bytes); // connect to node 4 port 20 from port 10 and sends 40 bytes
   }

   event void CommandHandler.clientClose(uint16_t dest, uint8_t srcPort, uint8_t destPort){
      call TCP.closeConnection(dest, srcPort, destPort);
   }

   event void CommandHandler.consumerControl(uint8_t localPort, uint16_t remote, uint8_t remotePort, uint8_t pause){
      call TCP.consumerControl(localPort, remote, remotePort, pause);
      call Application.pauseRead(remote, remotePort, pause);   // stream sockets: stop or restart the server's reads
   }
   }

   event void CommandHandler.socketServer(uint8_t port){
      dbg(SOCKET_CHANNEL, "Socket Server: %hu:%hu\n", TOS_NODE_ID, port);
      call Application.startingServer(port);
   }

   event void CommandHandler.socketClient(uint8_t localPort, uint8_t serverNode, uint8_t serverPort, uint8_t *tag){
      dbg(SOCKET_CHANNEL, "Socket Client: %hu:%hu -> %hu:%hu with tag %c\n", TOS_NODE_ID, localPort, serverNode, serverPort, tag[0]);
      call Application.startingSend(serverNode, localPort, serverPort, tag[0]);
   }
   event void CommandHandler.socketStart(uint8_t localPort){
      dbg(SOCKET_CHANNEL, "Socket Start: %hu:%hu\n", TOS_NODE_ID, localPort);
      call Application.startSend(localPort);
   }

   event void CommandHandler.setAppServer(){}

   event void CommandHandler.setAppClient(){}

   void makePack(pack *Package, uint16_t src, uint16_t dest, uint16_t TTL, uint16_t protocol, uint16_t seq, uint8_t* payload, uint8_t length){
      Package->src = src;
      Package->dest = dest;
      Package->TTL = TTL;
      Package->seq = seq;
      Package->protocol = protocol;
      memcpy(Package->payload, payload, length);
   }

}
