**App States**  
**Not Running:**   
initially the app is not running

**Inactive:**  
first briefly entered when the app is launched

**Active:**  
once startup logic and state restoration finished, app transitions to active state  
in this state app’s user interface is displayed, receiving and processing events

**Background:**  
triggers by a number of events, e.g. hitting home button or receiving a call  
when moving to background the app is not terminated instantly, can still execute short tasks while interface is not displayed  
app may be brought back to foreground, i.e. switches back to inactive then to active state

**Suspended:**  
when user force quits application, it briefly enters background then it gets suspended  
application may be terminated by operating system while in suspended state without notification

**Complete state machine of an iOS app:**

“Understanding the state changes of an app is important. Let's dive into the application states and the transitions between them. The following state chart diagram shows the possible states of an iOS app. Initially, the app is in the not running state. After we launch the app, it briefly enters the inactive state. Once the startup logic and state restoration finishes, the app transitions to the active state. In this state, the app's user interface is displayed, and it's receiving and processing events. The app may switch to the background. Switching to the background state may occur for various reasons. Hitting the Home button or a phone call can also trigger the transition to this state. When moving to the background, the app is not terminated instantly. It can still execute short tasks, but its user interface is not being displayed. The app can be brought back to the foreground. From the background state the app first switches to the inactive state. This is needed to perform the necessary initializations before we transition to the active state. When users forced with the app, it briefly moves to the background state, and then it gets suspended. The application may be terminated by the operating system while in the suspended state without further notifications.”