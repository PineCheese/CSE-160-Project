interface CommandHandler{
   // Events
   event void ping(uint16_t destination, uint8_t *payload);
   event void printNeighbors();
   event void printRouteTable();
   event void printLinkState();
   event void printDistanceVector();
   event void setTestServer(uint8_t port);
   event void setTestClient(uint16_t dest, uint8_t srcPort, uint8_t destPort, uint16_t bytes);
   event void clientClose(uint16_t dest, uint8_t srcPort, uint8_t destPort);
   event void consumerControl(uint8_t localPort, uint16_t remote, uint8_t remotePort, uint8_t pause);
   event void socketServer(uint8_t port);
   event void socketClient(uint8_t localPort, uint8_t serverNode, uint8_t serverPort, uint8_t *tag);
   event void socketStart(uint8_t localPort);
   event void setAppServer();
   event void setAppClient();
}
