from TestSim import TestSim

def main():
    # Get simulation ready to run.
    s = TestSim();

    # Before we do anything, lets simulate the network off.
    s.runTime(1);

    # Load the the layout of the network.
    s.loadTopo("tuna-melt.topo");

    # Add a noise model to all of the motes.
    s.loadNoise("no_noise.txt");

    # Turn on all of the sensors.
    s.bootAll();

    # Add the main channels. These channels are declared in includes/channels.h
    s.addChannel(s.COMMAND_CHANNEL);
    s.addChannel(s.GENERAL_CHANNEL);
    s.addChannel(s.TRANSPORT_CHANNEL);
    # s.addChannel(s.ROUTING_CHANNEL);

    # After sending a ping, simulate a little to prevent collision.

    s.runTime(300);
    s.ping(4, 1, "hi"); s.runTime(20)
    s.ping(1, 4, "hi"); s.runTime(20)
    s.testServer(1, port=20);
    s.runTime(60);
    # Test 4: flow control, pause the receiver mid-transfer
    s.testClient(4, dest=1, bytesCount=1024);
    s.runTime(5);                          
    s.pauseConsumer(1, remote=4);         
    s.runTime(15);                          
    s.resumeConsumer(1, remote=4);
    s.runTime(600);



if __name__ == '__main__':
    main()