

configuration ApplicationC {
    provides interface Socket;

}

implementation {
    components SocketC;
    ApplicationP.Socket -> SocketC.Socket;
}