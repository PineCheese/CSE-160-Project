Test 6: Loss and Packet Lifetime
Topology File Used: pizza.topo
Python Script Used: test6.py
Description of Script: This test displays the case where a node is unreachable, with the path being analyzed being nodes 1 and 13. Node 13 attempts to send a SYN packet, but it is unable to receive a packet back from Node 1 due to no path existing. Node 13 has attempts to resend the SYN packet every 3.75 seconds, and will attempt to retransmit 5 times. When it has not received a SYN ACK after all 5 retransmits, it assumes the node is now unreachable, thereby stopping its attempts at sending packets, and releasing the connection

Simulated Run Time: 360 seconds
Noise model: meyer-heavy.txt
Commands to start program:
make micaz sim
python testB.py > testB.txt

Retry policy and cleanup
0:3:53.166992361 DEBUG (13): conn=13:10->1:20 t=238762 SYN_TX state=2 sendUna=100 sendNext=101 recvNext=0
0:3:56.828126742 DEBUG (13): conn=13:10->1:20 t=242512 RETRANSMIT state=2 sendUna=100 sendNext=101 recvNext=0
0:4:0.490236117 DEBUG (13): conn=13:10->1:20 t=246262 RETRANSMIT state=2 sendUna=100 sendNext=101 recvNext=0
0:4:4.152345492 DEBUG (13): conn=13:10->1:20 t=250012 RETRANSMIT state=2 sendUna=100 sendNext=101 recvNext=0
0:4:7.814454867 DEBUG (13): conn=13:10->1:20 t=253762 RETRANSMIT state=2 sendUna=100 sendNext=101 recvNext=0
0:4:11.476564242 DEBUG (13): conn=13:10->1:20 t=257512 RETRANSMIT state=2 sendUna=100 sendNext=101 recvNext=0
0:4:15.138673617 DEBUG (13): conn=13:10->1:20 t=261262 FAILED: retries exhausted, connection released state=2 sendUna=100 sendNext=101 recvNext=0
