

module ApplicationP {
    provides interface Application;

    uses interface Socket;

}

implementation {
    #define lengthText 256
    char text[lengthText];
    uint8_t textGenerated = 1;
    //Generate text we will send
    //Is using prior knowledge that the packet size is 11 bytes per
    //Call this function to generate a new set of text to send
    void generateText(){

        uint8_t packets = 0;
        uint16_t length = lengthText;
        uint16_t i = 0;
        for(i = 0; i < ((length - 1) * textGenerated); i = i + textGenerated){
            if((i/textGenerated) % 11 == 0){
                text[i/textGenerated] = '(';
            } else if((i/textGenerated) % 11 == 1){
                test[i/textGenerated] = packets;
                packets++;
            } else if((i/textGenerated) % 11 == 2){
                test[i/textGenerated] = ')';
            } else {
                text[i/textGenerated] = 'A' + (i % 26);
            }
        }
        text[lengthText - 1] = 0x0A; // Value 10 which is newline according to the doc
        textGenerated = textGenerated + 2; // +2 instead of +1 so that all alphabet is included, not just even half the time
    }


    
    


}