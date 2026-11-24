Test 1: Line
Topology File Used: line.topo
Python Script used: line.py
Description of Script: This is a simple script intended to show the costs to reach from Node 1 to Node 4, and Node 4 to Node 1.
Simulated Run Time: 50 seconds
Node boot sequence: All nodes boot at start, with Distance Vector Module having a built in 5 second delay when starting the program
to allow Neighbor Discovery to discover neighbors.
Noise model: no_noise.txt
Commands to start program:
make micaz sim
python line.py > line.txt

Expected Outcome:
0:1:37.253479553 DEBUG (1): Routing table of node 1:
0:1:37.253479553 DEBUG (1): Dest	NextHop	Cost	State
0:1:37.253479553 DEBUG (1): 1	1	0	VALID
0:1:37.253479553 DEBUG (1): 2	2	1	VALID
0:1:37.253479553 DEBUG (1): 3	2	2	VALID
0:1:37.253479553 DEBUG (1): 4	2	3	VALID

0:1:44.878906527 DEBUG (4): Routing table of node 4:
0:1:44.878906527 DEBUG (4): Dest	NextHop	Cost	State
0:1:44.878906527 DEBUG (4): 4	4	0	VALID
0:1:44.878906527 DEBUG (4): 3	3	1	VALID
0:1:44.878906527 DEBUG (4): 2	3	2	VALID
0:1:44.878906527 DEBUG (4): 1	3	3	VALID

Test 2: Alternate Path
Topology File Used: alternate_path.topo
Python Script Used: alternate_path.py
Description of Script: This script is intended to show recovery of node 1's forwarding table when its best route goes down. It should
first display a cost of 2 to reach 4, then a line it was using will go down, which should cause it to display cost 3 now, and then the
line will go back up, causing it to display cost 2 again. We will have 50 seconds of runtime when it displays its first forwarding table,
then remove the link between 2 and 4, which will increase cost to 3, then have 50 more seconds of runtime to allow node 1 to converge to 
its new forwarding table, then add back the link between 2 and 4, which will decrease the cost back down to 2.
Node boot sequence: All nodes boot at start, with Distance Vector Module having a built in 5 second delay when starting the program
to allow Neighbor Discovery to discover neighbors.
Simulated Run Time: 300 seconds
Noise model: no_noise.txt
Commands to start program:
make micaz sim
python alternate_path.py > alternate_path.txt

Expected Outcome:
At t = 100s
0:2:51.823242884 DEBUG (1): Routing table of node 1:
0:2:51.823242884 DEBUG (1): Dest	NextHop	Cost	State
0:2:51.823242884 DEBUG (1): 1	1	0	VALID
0:2:51.823242884 DEBUG (1): 3	3	1	VALID
0:2:51.823242884 DEBUG (1): 2	2	1	VALID
0:2:51.823242884 DEBUG (1): 5	3	2	VALID
0:2:51.823242884 DEBUG (1): 4	2	2	VALID

At t = 200s
0:6:10.342774001 DEBUG (1): Routing table of node 1:
0:6:10.342774001 DEBUG (1): Dest	NextHop	Cost	State
0:6:10.342774001 DEBUG (1): 1	1	0	VALID
0:6:10.342774001 DEBUG (1): 3	3	1	VALID
0:6:10.342774001 DEBUG (1): 2	2	1	VALID
0:6:10.342774001 DEBUG (1): 5	3	2	VALID
0:6:10.342774001 DEBUG (1): 4	3	3	VALID

At t = 300s
0:9:18.422699644 DEBUG (1): Routing table of node 1:
0:9:18.422699644 DEBUG (1): Dest	NextHop	Cost	State
0:9:18.422699644 DEBUG (1): 1	1	0	VALID
0:9:18.422699644 DEBUG (1): 3	3	1	VALID
0:9:18.422699644 DEBUG (1): 2	2	1	VALID
0:9:18.422699644 DEBUG (1): 5	3	2	VALID
0:9:18.422699644 DEBUG (1): 4	2	2	VALID

Test 3: Partition
Topology File Used: line.topo
Python Script Used: partition.py
Description of Script: This script is intended to show that Node 1 will mark a previously reachable node as unreachable if all possible 
paths go down. The link between nodes 2 and 3 will go down at 40 seconds, and will come back up at 80 seconds
Simulated Run Time: 120 seconds
Noise model: no_noise.txt
Commands to start program:
make micaz sim
python partition.py > partition.txt

Expected Result:
At t = 40s
0:0:11.718750143 DEBUG (1): Routing table of node 1:
0:0:11.718750143 DEBUG (1): Dest	NextHop	Cost	State
0:0:11.718750143 DEBUG (1): 1	1	0	VALID
0:0:11.718750143 DEBUG (1): 2	2	1	VALID
0:0:11.718750143 DEBUG (1): 3	2	2	VALID
0:0:11.718750143 DEBUG (1): 4	2	3	VALID

At t = 80s
0:3:43.878906393 DEBUG (1): Routing table of node 1:
0:3:43.878906393 DEBUG (1): Dest	NextHop	Cost	State
0:3:43.878906393 DEBUG (1): 1	1	0	VALID
0:3:43.878906393 DEBUG (1): 2	2	1	VALID
0:3:43.878906393 DEBUG (1): 3	-	INF	UNREACHABLE
0:3:43.878906393 DEBUG (1): 4	-	INF	UNREACHABLE

At t = 120s
0:5:40.453125277 DEBUG (1): Routing table of node 1:
0:5:40.453125277 DEBUG (1): Dest	NextHop	Cost	State
0:5:40.453125277 DEBUG (1): 1	1	0	VALID
0:5:40.453125277 DEBUG (1): 2	2	1	VALID
0:5:40.453125277 DEBUG (1): 3	2	2	VALID
0:5:40.453125277 DEBUG (1): 4	2	3	VALID

Test 4: Poison Reverse
Topology File Used: triangle.topo
Python Script Used: triangle.py
Description of Script: There is no special characteristics of the script just we are choosing to focus on the packets being sent
itself rather than the routing table. We want to verify poison reverse works correctly. Node 1(A) is connected to Node 2(B) and Node 3
(C) directly, and Node 2 is connected to Node 4(dest routed through B) and validating the advertisements are correct to B to illustrate 
Poison Reverse is working. Advertisements of Node 1 to Node 2 should show infinity to reach Node 4, while the advertisement to Node 3
should be a finite value. 16 is infinity in our code.
Simulated Run Time: 40 seconds
Noise model: no_noise.txt
make micaz sim
python triangle.py > triangle.txt

Expected Result:
Advertisement to Node 2 from Node 1
0:1:29.270034929 DEBUG (2): DV: advert from 1, seq number: 22
0:1:29.270034929 DEBUG (2): DV: got tuple dest 1 nextHop 1 cost 1
0:1:29.270034929 DEBUG (2): DV: after tuple: route to 1 via 1 cost 1 (backup via 0 cost 16)
0:1:29.270034929 DEBUG (2): DV: got tuple dest 3 nextHop 1 cost 2
0:1:29.270034929 DEBUG (2): DV: after tuple: route to 3 via 1 cost 2 (backup via 0 cost 16)
0:1:29.270034929 DEBUG (2): DV: got tuple dest 4 nextHop 1 cost 16
0:1:29.270034929 DEBUG (2): DV: after tuple: route to 4 via 4 cost 1 (backup via 0 cost 16)

Advertisement to Node 3 from Node 1
0:1:32.355102677 DEBUG (3): DV: advert from 1, seq number: 23
0:1:32.355102677 DEBUG (3): DV: got tuple dest 1 nextHop 1 cost 1
0:1:32.355102677 DEBUG (3): DV: after tuple: route to 1 via 1 cost 1 (backup via 0 cost 16)
0:1:32.355102677 DEBUG (3): DV: got tuple dest 2 nextHop 1 cost 2
0:1:32.355102677 DEBUG (3): DV: after tuple: route to 2 via 1 cost 2 (backup via 0 cost 16)
0:1:32.355102677 DEBUG (3): DV: got tuple dest 4 nextHop 1 cost 3
0:1:32.355102677 DEBUG (3): DV: after tuple: route to 4 via 1 cost 3 (backup via 0 cost 16)


Test 5: Packet Capacity
Topology File Used: medium_line.topo
Python Script Used: medium_line.py
Description of Script: This script is intended to highlight that forwarding table packets can be fragmented yet will stil be 
processed at the destination. We wlil focus on Node 8 for this simulation primarily, even though most nodes are applicable. If
the script works, packets should arrive at a destination with the same sequence number if they are from the same round of forwarding
table data being sent. If its a new round, then the sequence number should increase. In addition, the table should not clear data purely
because it did not arrive in a specific packet, and lastly there will be a final packet which contains destination 0 to indicate that
all data entries have been sent
Simulated Run Time: 400 seconds
Noise model: no_noise.txt
Commands to start program:
make micaz sim
python medium_line.py > medium_line.txt

Expected Result:
Table of Node 8:
0:4:37.236099484 DEBUG (8): Routing table of node 8:
0:4:37.236099484 DEBUG (8): Dest	NextHop	Cost	State
0:4:37.236099484 DEBUG (8): 8	8	0	VALID
0:4:37.236099484 DEBUG (8): 9	9	1	VALID
0:4:37.236099484 DEBUG (8): 7	7	1	VALID
0:4:37.236099484 DEBUG (8): 10	9	2	VALID
0:4:37.236099484 DEBUG (8): 6	7	2	VALID
0:4:37.236099484 DEBUG (8): 11	9	3	VALID
0:4:37.236099484 DEBUG (8): 5	7	3	VALID
0:4:37.236099484 DEBUG (8): 12	9	4	VALID
0:4:37.236099484 DEBUG (8): 4	7	4	VALID
0:4:37.236099484 DEBUG (8): 3	7	5	VALID
0:4:37.236099484 DEBUG (8): 2	7	6	VALID
0:4:37.236099484 DEBUG (8): 1	7	7	VALID


Advertisement from Node 7 to Node 8:
Packet 1:
0:4:39.544754919 DEBUG (8): RECEIVED
0:4:39.544754919 DEBUG (8): DV: advert from 7, seq number: 62
0:4:39.544754919 DEBUG (8): DV: got tuple dest 7 nextHop 7 cost 1
0:4:39.544754919 DEBUG (8): DV: after tuple: route to 7 via 7 cost 1 (backup via 0 cost 16)
0:4:39.544754919 DEBUG (8): DV: got tuple dest 6 nextHop 7 cost 2
0:4:39.544754919 DEBUG (8): DV: after tuple: route to 6 via 7 cost 2 (backup via 0 cost 16)
0:4:39.544754919 DEBUG (8): DV: got tuple dest 9 nextHop 7 cost 16
0:4:39.544754919 DEBUG (8): DV: after tuple: route to 9 via 9 cost 1 (backup via 0 cost 16)
Packet 2:
0:4:39.756058657 DEBUG (8): RECEIVED
0:4:39.756058657 DEBUG (8): DV: advert from 7, seq number: 62
0:4:39.756058657 DEBUG (8): DV: got tuple dest 5 nextHop 7 cost 3
0:4:39.756058657 DEBUG (8): DV: after tuple: route to 5 via 7 cost 3 (backup via 0 cost 16)
0:4:39.756058657 DEBUG (8): DV: got tuple dest 10 nextHop 7 cost 16
0:4:39.756058657 DEBUG (8): DV: after tuple: route to 10 via 9 cost 2 (backup via 0 cost 16)
0:4:39.756058657 DEBUG (8): DV: got tuple dest 4 nextHop 7 cost 4
0:4:39.756058657 DEBUG (8): DV: after tuple: route to 4 via 7 cost 4 (backup via 0 cost 16)
0:4:39.756058657 DEBUG (8): DV: got tuple dest 3 nextHop 7 cost 5
0:4:39.756058657 DEBUG (8): DV: after tuple: route to 3 via 7 cost 5 (backup via 0 cost 16)
Packet 3:
0:4:39.927964191 DEBUG (8): RECEIVED
0:4:39.927964191 DEBUG (8): DV: advert from 7, seq number: 62
0:4:39.927964191 DEBUG (8): DV: got tuple dest 2 nextHop 7 cost 6
0:4:39.927964191 DEBUG (8): DV: after tuple: route to 2 via 7 cost 6 (backup via 0 cost 16)
0:4:39.927964191 DEBUG (8): DV: got tuple dest 1 nextHop 7 cost 7
0:4:39.927964191 DEBUG (8): DV: after tuple: route to 1 via 7 cost 7 (backup via 0 cost 16)
0:4:39.927964191 DEBUG (8): DV: got tuple dest 11 nextHop 7 cost 16
0:4:39.927964191 DEBUG (8): DV: after tuple: route to 11 via 9 cost 3 (backup via 0 cost 16)
0:4:39.927964191 DEBUG (8): DV: got tuple dest 12 nextHop 7 cost 16
0:4:39.927964191 DEBUG (8): DV: after tuple: route to 12 via 9 cost 4 (backup via 0 cost 16)
Packet 4:
0:4:39.998185116 DEBUG (8): DV: advert from 7, seq number: 62
0:4:39.998185116 DEBUG (8): DV: got tuple dest 7 nextHop 7 cost 1
0:4:39.998185116 DEBUG (8): DV: after tuple: route to 7 via 7 cost 1 (backup via 0 cost 16)
0:4:39.998185116 DEBUG (8): DV: got tuple dest 0 nextHop 7 cost 16


Test 6: Loss and Packet Lifetime
Topology File Used: line.topo
Python Script Used: iplossttltest.py
Description of Script: Loss and packet lifetime test (lossTtlTest.py). This test runs on a 4-node line (1–2–3–4, links at -54 dBm) under a lossy noise model: uniform random noise from -80 to -58 dBm. It is generated with a fixed formula and a fixed TOSSIM seed, so the run is reproducible. It has two parts. First, it shows that distance vector routing recovers from missed advertisements. Then after the network converges, link 2–3 is removed and then restored. Latly, the routing tables are dumped after each phase. The expected result is that nodes 1 and 4 have routes to each other at cost 3 before the cut, have no route to each other while the link is down, and regain the same routes by themselves after the restore, with no command given. Second, it shows packet lifetime. Three pings are sent from node 1 to node 4, whose path is 3 hops, each with a starting TTL of 2. Each one must be forwarded by nodes 1 and 2 and then dropped at node 3. Node 4 never receives it, no reply is sent, and no circulation afterwards. Waiting times are in simulated time: 50s to converge, 50  after the cut, and 80 s after the restore, which covers several lost advertisement rounds since adverts go out every 3 to 5s.

Simulated Run Time: 120 seconds
Noise model: lossy_noise.txt
Commands to start program:
make micaz sim
python iplossttltest.py > outputip.txt

Route going down
0:1:58.654297181 DEBUG (2): Routing table of node 2:
0:1:58.654297181 DEBUG (2): Dest	NextHop	Cost	State
0:1:58.654297181 DEBUG (2): 2	2	0	VALID
0:1:58.654297181 DEBUG (2): 3	-	INF	UNREACHABLE
0:1:58.654297181 DEBUG (2): 1	1	1	VALID
0:1:58.654297181 DEBUG (2): 4	-	INF	UNREACHABLE

Route Back Up:
0:3:31.583984518 DEBUG (2): Routing table of node 2:
0:3:31.583984518 DEBUG (2): Dest	NextHop	Cost	State
0:3:31.583984518 DEBUG (2): 2	2	0	VALID
0:3:31.583984518 DEBUG (2): 3	3	1	VALID
0:3:31.583984518 DEBUG (2): 1	1	1	VALID
0:3:31.583984518 DEBUG (2): 4	3	2	VALID

Expiration of Packet due to small TTL
0:3:43.683594160 DEBUG (1): IP: sending src 1 dest 4 with TTL 2
0:3:43.683594160 DEBUG (1): Routing Packet - src: 1, dest: 4, seq: 0, next hop: 2, cost: 3
0:3:43.735519481 DEBUG (2): IP: sending src 1 dest 4 with TTL 1
0:3:43.735519481 DEBUG (2): Routing Packet - src: 1, dest: 4, seq: 0, next hop: 3, cost: 2
0:3:43.950073438 DEBUG (3): IP: DROP TTL expired - src: 1, dest: 4, seq: 0