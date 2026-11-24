from TestSim import TestSim

def main():
    # Get simulation ready to run.
    s = TestSim();

    # Before we do anything, lets simulate the network off.
    s.runTime(1);

    # Load the the layout of the network.
    s.loadTopo("medium_line.topo");

    # Add a noise model to all of the motes.
    s.loadNoise("no_noise.txt");

    # Turn on all of the sensors.
    s.bootAll();

    # Add the main channels. These channels are declared in includes/channels.h
    #s.addChannel(s.COMMAND_CHANNEL);
    #s.addChannel(s.GENERAL_CHANNEL);

    #s.addChannel(s.NEIGHBOR_CHANNEL);
    # Added flooding channel to check correct flooding of nodes.
    #s.addChannel(s.FLOODING_CHANNEL);
    # Added routing channel for dv.
    s.addChannel(s.ROUTING_CHANNEL);

    # After sending a ping, simulate a little to prevent collision.
    s.runTime(1);
    s.ping(2, 3, "Hello, World");
    s.runTime(2);
    
    #s.ping(1, 10, "Hi!");
    #s.runTime(10);
    #s.runTime(2);
    #s.ping(2, 18, "Hello");
    #s.runTime(10);
    #s.neighborDMP(5);
    #s.runTime(10);
    #s.moteOff(4);
    #s.runTime(10);
    #s.neighborDMP(3);
    #s.runTime(10);

    s.runTime(400);  
    s.ping(2, 10, "Hello");
    s.runTime(30);                        
    for n in s.moteids:
        s.routeDMP(n);                    
        s.runTime(1);
    s.runTime(5);

if __name__ == '__main__':
    main()
