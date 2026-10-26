//Author: UCM ANDES Lab
//$Author: abeltran2 $
//$LastChangedDate: 2014-06-16 13:16:24 -0700 (Mon, 16 Jun 2014) $

#ifndef PROTOCOL_H
#define PROTOCOL_H

//PROTOCOLS
enum{
	PROTOCOL_PING = 0,
	PROTOCOL_PINGREPLY = 1,
	PROTOCOL_LINKEDLIST = 2,
	PROTOCOL_NAME = 3,
	PROTOCOL_TCP= 4,
	PROTOCOL_DV = 5,
    PROTOCOL_CMD = 99,
	// Added neighbor ping protocols
	PROTOCOL_NEIGHPING = 6,
	PROTOCOL_NEIGHPINGREPLY = 7,
	//Routing protocols
	PROTOCOL_ROUTINGPING = 8,
	PROTOCOL_ROUTINGPINGREPLY = 9,
	PROTOCOL_ROUTINGNEIGHBOR = 10

};



#endif /* PROTOCOL_H */
