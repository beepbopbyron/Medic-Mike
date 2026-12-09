Medic mike notes

For loop to increase alerts based on progressive predicted probability.



Progressive vibration alert?



Keter alerts off after time frame.



banner alerts and alerts that take up space, create them at random times throughout the runtime of the project.

&#x20;

box that appears in foreground for alert



Multiple alerts simultaneously

Alert based on probability similar to cardiac monitor, red noise and alert for immediate intervention, yellow for monitor, blue for maybe, none for none.



Make it so the .csv that is updated prompts alerts to the app rather than buttons, so it is more like a hospital run board.



Look into alternatives for .csv??

Stock images based on the type of LSI, along with more vibrance to the color.

Integrate percentiles for comparison 

Remove score, more color

Make patient name more visible

Remove demo and color, just LSI and patient name, background colored based on rank



1/3 button for icon, 2/3 for text

different contrasts



FRONT END REDESIGN

* Focus on Cupertino design
* Maybe an old dvd logo bouncing around until the .csv is updated with a potential alert. 

11/13

Add a referesh button for the LiveCSV app demo, add auto refresh ever ~30s

Size up alerts

Add grid view for alerts???? After theyre tapped okay.

Remove random setting, default to livecsv func, 

Remove all demo buttons and repeat alert, app demo is now main functionality. Change it to scene assesment, move down to 4 buttons. Livecsv update to home page, but only stack alerts and do the hold when scene assessment is clicked. 

Dict where LSI is entry, 

IF intervetion is airway then 

if lsi = 'airway management':
    if prob > dict[airway_management][75%]:
        red
    elif prob > dict[airway_management][50%]:
        yellow
    elif prob > dict[airway_management][25%]
        blue
    else:
        pass

TEST EMULATOR

Front end redesign?

11/20

Include TESTFLIGHT in slides

Make sure to fix the order of PT's in scene assessment
Make sure that it holds the gridview when moving screens
Look into landscape view that splits the app into the scene assessment and also the Protocols
Also implement PDF reader for the protocol button

Make the boxes filled better, icons bigger, throb with color based on alert

Small slideshow what and why, limitations, etc.
ALternatives to .csv files?

super ambitions idea : Emulate the app

