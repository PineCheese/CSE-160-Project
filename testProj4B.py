from TestSim import TestSim

def main():
    # Get simulation ready to run.
    s = TestSim();

    # Before we do anything, lets simulate the network off.
    s.runTime(1);

    # Load the the layout of the network.
    s.loadTopo("socket.topo");

    # Add a noise model to all of the motes.
    s.loadNoise("no_noise.txt");

    # Turn on all of the sensors.
    s.bootAll();

    # Add the main channels. These channels are declared in includes/channels.h
    s.addChannel(s.COMMAND_CHANNEL);
    s.addChannel(s.GENERAL_CHANNEL);
    s.addChannel(s.TRANSPORT_CHANNEL);
    s.addChannel(s.SOCKET_CHANNEL);

    # After sending a ping, simulate a little to prevent collision.

    s.runTime(150);
    s.ping(3, 1, "hi");
    s.runTime(20)
    s.ping(1, 3, "hi");
    s.runTime(20)
    s.ping(4, 1, "hi");
    s.runTime(20)
    s.ping(1, 4, "hi");
    s.runTime(20)
    s.socketServer(3, 41);
    s.runTime(2);
    s.socketServer(4, 41);
    s.runTime(2);
    s.socketClient(1, 10, 3, 41, "A");
    s.runTime(2);
    s.socketClient(1, 11, 4, 41, "B");
    s.runTime(30);
    s.socketStart(1, 10);
    s.runTime(2);
    s.socketStart(1, 11);
    s.runTime(200);



if __name__ == '__main__':
    main()