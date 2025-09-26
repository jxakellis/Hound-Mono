# 🤖 CODEX PROMPTS

DO ALL OF THESE TASKS. ANY CODE YOUR WRITE MUST FOLLOW STANDARD HOUND CODE CONVENTIONS. THIS MEANS YOU MUST WRITE CODE IN HOUNDS STYLE, TONE, AND FORMATTING. IF YOU ADD COMMENTS, THEY SHOULD BE EITHER TO EXPLAIN NICHE/CONFUSING CONCEPTS TO ADD GENUINE VALUE (NO SURFACE LEVEL COMMENTS THAT ARENT HELPFUL TO A DEVELOPER) OR FOLLOW STANDARD HOUND STYLE CONVETION (E.G. IN SWIFT CODE THERE ARE STANDARD MARKs TO USE). DONT USE MAGIC NUMBERS, USE CONSTANTS. REMEMBER, LOOK AT OTHER HOUND FILES IN ORDER TO FOLLOW STANDARD CONVENTIONS.

If you have to make changes to SQL, do this by adding new lines to the bottom of the expisting Development Modifications.sql script. Do NOT edit any of the other sql files. Do NOT edit any of the existing sql lines in Development Modifications.sql. If you have to make changes, that is done by adding new lines to the bottom of the file.

---------------

# 🚀 Now



# DONE
## RELEASE FEATURES
DOG INFO FIELDS
DOG CONTACTS
TEMPERATURE
LIVE ACTIVITIES
BIRTHDAY NOTIFICATIONS
 
## INTERNAL FEATURES
GENERATION DEV TOOL
RELEASE NOTES VERSION DROPDOWN SELECTOR
DOG INFO BUBBLE
LOGSCREATEDOG INFO BUBBLE
REMINDERSINTRODUCTIONVC NEW TEXT
HOUND ALERT CONTROLLER ANIMATION
GLOBAL TYPES DEFAULT ARRAY VALUES AND CACHING
DEV TOOLS WARNING
NEW ERROR CONSTANT PARSING
BUNCH OF NEW TESTS
PREWARM DATE PICKERS
SETTING SUBSCRIPTION LOAD FIXES
HOUND LOGGER REVAMP
NEW FILE STORAGE



# TEST



# WIP
    
- CALENDAR VIEW
    - Visualize logs on a calendar grid in addition to the daily scroll
    
- DYNAMIC ERROR MESSAGES
    - if an error cannot be matched to one defined in Constant.Error / ErrorConstant, then create a custom one. This should pull all available info from the error returned by the server.

---------------

# 🎯 Future



# GROWTH & Engagement
- REFERRAL PROGRAM
    - “Give a Month, Get a Month”: users share a code; when a friend signs up and completes 30 days, both receive a free month. See how Monarch Money does it  
    - Build referral page that users can get a code to share with other users
    - They can also track the progress of their rewards
    - Only get reward if user actually buys subscription
- COMMUNITY FEATURES
  - Optional in-app feed to share pet moments; family chat or notes section.
  - Include moderation tools and the ability to mute or report content.
    
    
    
# FEATURE SETS
## HIGH
- LOG ANALYTICS PAGE (like DogLog)
    - e.g. for the past 14 days for feed, you've had this many logs for each days
    - further, you could aggregate this data then bin it by hour, so over the past 14 days youve had x logs between 6-7am, x logs between 7-8am, etc.
- LOCK SCREEN WIDGET (PupToDate)
    - similar to how i have weather and battery for my devices on LOCK screen, one with the two nearest reminders would be helpful
    - e.g. 💦 Ginger - 3h 3m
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



# UI & STYLING
## HIGH
- VIEW PAGES
    - instead of always having to edit something to view it, we need just standard view pages (with then an option inside to change to edit mode)
## MEDIUM
- WIDGETS
    - show recent logs
    - show upcoming reminders
## LOW
- ABOUT PAGE
    - Brief description of me and how hound came to be
    - Picture or two
- TVC SELECTION ANIMATIONS
    - add back animations for when TVCs are selected. reminder, log, etc...
    - its tricky because it shouldnt select the whole cell (we are offset by abshori on each side) but we cant also make the table view inset b/c then when you swipe to delete, then it will look weird and not start from the edge of the screen. is there a way to isnet cells so the swipe to delete/interact starts at the edge of ths screen but the actual content inside is inset (and the deafult selection animation looks fine?).
    
    

# SYNC & DATA HANDLING
## HIGH
- WEBSOCKETS
    - Use web sockets to update logs in real-time across devices
## MEDIUM
- OFFLINE MODE MANAGER FOR EVERYTHING
    - have it also sync user config changes too so settings work
- LIMIT and LENGTH CONSTANT SYNC W SERVER
    - add api enpoint which pulls these values from server on launch. devault to ones from houndconstant but attempt to pull if possible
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
