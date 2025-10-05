# 🚀 Now

## DONE
DOCU RELEASE FEATURES
- timeline view: badge w/ num logs for each day

NON-DOCU RELEASE FEATURES
- fixed presentation bug where if queue multiple simultaneously, then it tried to present them all (aka multiple alarms at once, one 1 alert/vc appears)
- LogTVC 3 actions for swipe right
- hex colors for all log types
 
INTERNAL FEATURES
- date range for generation manager
- change a bunch of views/pages to use Houndxxx components instead of default UI components
- dev page to open "independent" vcs
- logsfilter, logssort, logsfiltersortconfiguration, & dogmanager tests
- log filter / sort independent component


BUG FIXES
- 

## TEST
    
- stats page
    - day by day bar graph
        - for this given day, have a vertical bar
        - each segment is the number of logs (e.g. 3/5 of height for 3 feed logs, 1/5 of height for walk log, 1/5 height for train log)
        - you can see day by day how many logs you've had and what the breakdown is like
    - bins
        - 24 bins for the 24 hours
        - selectable time frame (past day, week, month)
        - shows how many logs for that given bin
    - efficency
        - have it used sorted log stores for calculations (if possible)
        - have the filter button on both logs and analytics page, then apply those filters to the analytics
        - have defined colors for every log type

## WIP

- lock screen widget

## QUEUE

- websockets


---------------

# 🎯 Future



# GROWTH & Engagement
## HIGH
- REFERRAL PROGRAM
    - “Give a Month, Get a Month”: users share a code; when a friend signs up and completes 30 days, both receive a free month. See how Monarch Money does it  
    - Build referral page that users can get a code to share with other users
    - They can also track the progress of their rewards
    - Only get reward if user actually buys subscription

## MEDIUM

## LOW
- COMMUNITY FEATURES
  - Optional in-app feed to share pet moments; family chat or notes section.
  - Include moderation tools and the ability to mute or report content.
    
    

# FEATURE SETS
## HIGH

    
## MEDIUM
- MULTIPLE FAMILIES SIMULTANOUESLY
    - you should be able to invite users (e.g. dog walker or sitter) to your family temporarily and possible limit permissions or visibility
    - need a way to manage multiple families at once
        - create page for multiple navigation.
        - if you open the app and you have multiple families, then you can select which family to view
        - in settings page, nexxt to delete/leave family, would be "create another family" and "join another family"
        - permissions would need to be revamped. lock a user's subscption to a single family, but still allow them to navigate to diff families
    - revamp family invitations
        - add inviting by: username, email, and invitation links
- TRACK STEPS / GPS LOCATIONS FOR WALKS
    - this can give you a map and total number of steps for the walk
    - this would them be turned into a leaderboard for the top steps total for dogs / top walk of the month
- MULTIPLE TIMES OF DAY FOR SINGLE REMINDERS
    - e.g. a reminder could be for MWF, then a user instead of a single time of day 7:00AM they could make as many times as they want

## LOW
- YEAR IN REVIEW
    - be able to see cumulative counts for different logs/things for a given year
- COMMENTING SYSTEM
    - Allow users to comment on logs
    - Comment has: text, user, timestamp
    - You could also go indepth and allow editing of comment 
    - Allow comment delete but then show deleted comment in log
    - Show comments in a collapsible section below each log
- TAGGING SYSTEM
    - Custom tags like #training or #meds for better filtering
    - Filter analytics and reminders by tag
- LOCATION-BASED REMINDERS
  - Trigger reminders when arriving at or leaving locations like home, the dog park, or the vet clinic.
  - Include geofence management and battery‑friendly location updates
- VACATION MODE FOR REMINDERS
    - allow families to pause notifications for selected dogs and time ranges without deleting or editing their reminder logic; resume automatically once the break ends


# UI & STYLING
## HIGH

## MEDIUM
- WIDGETS
    - show recent logs
    - show upcoming reminders
    
## LOW

    

# SYNC & DATA HANDLING
## HIGH

## MEDIUM
- OFFLINE MODE MANAGER FOR EVERYTHING
    - have it also sync user config changes too so settings work
- SIGN IN WITH APPLE SERVER NOTIFIATIONS
    - can enable through develop apple portal and have backend receieve messages
    
## LOW
- GO THROUGH development.apple.com
    - find other capabilities or features we can enable or used (e.g. never knew about server notifications for sign in with apple)
- VISUAL CHANGES IMMEDIATELY FOR API CALLS
    - on almost all api calls we wait to update the UI (e.g. add/remove element) until call completes
    - ideally we should do that automatically, then, if it fails (aka != success && != no response), we revert the change
- CODABLE
    - investigate using codable for storing/retrieving local data as well as sending/receiving files from server
- MEDIA SYNC
    - Sync icons and photos across devices
    - family member icons, dog icons, log photos
    - Show dog photo + name and family-member icon + name in each log cell; tap to view full-size images.



# Integrations & External Services
- EMAIL SERVICE
    - whenever a user submits feedback about the app, send me an email
    - later we can do actual email that go to users about stuff but thats a whole thing
- SWIFT METRICS
    - Integrate SwiftMetrics to track app usage and performance
    - Monitor daily/weekly active users, feature usage, and crash data
    - Helpful for understanding user engagement and app health
