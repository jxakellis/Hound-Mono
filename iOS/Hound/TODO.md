# 🚀 Now

## DONE
DOCU RELEASE FEATURES
- 

NON-DOCU RELEASE FEATURES
- 
 
INTERNAL FEATURES
-

BUG FIXES
- 

## TEST
    


## WIP



## QUEUE

- referral program
    - “Give a Month, Get a Month”: users share a code; when a friend signs up and completes 30 days, both receive a free month. See how Monarch Money does it  
    - Build referral page that users can get a code to share with other users
    - They can also track the progress of their rewards
    - Only get reward if user actually buys subscription
    
- email service
    - whenever a user submits feedback about the app, send me an email
    - robust framework for stuff
    - notifications should be able to be configured for push & email
        - user can choose what they want
        - would enable emails for a bunch of stuff
            - someone joined your family
            - someone left your family
            - you got kick from family
            - reminders
            - logs
            - etc...

- Find all cases of "// TODO ADD PENCIL"
  - For these swipe right options, they should also be shown the same pencil option that is presented when a user swipes right on a LogTVC. This should open the -   page to edit the associated item. This should be equivalent to the same action that would be done if the user tapped/selected the item in the table view, except   were just giving another way to access that

- there needs to be a share button for the contacts page. if you go to edit/open an existing contact, there should be a share button in the top left of the page. this will create a formatted text (similar to how we do that for sharing an individual log) which is shared with the export manager

- In Hound, we sometimes reset dogManager / types storage (e.g. if upgrading to a new version of Hound that is incompatible with a previous version, we reset local storage). That means during the server sync flow, the dog manager needs be fetched, as otherwise the app will load with no data. However, if this fetch fails/gets no response, the app will still load. This isn't a problem if there is already a dog manager (e.g. we go into offline mode and use the last stored     dogManager) but this is a massive problem if we just reset and have no data (the app will open and the user will think they lost all their data)
  - Evaluate all of this logic. Implement some intelligent safe guard to prevent this scenario. Dont put in a hacky solution to this individual problem, but     rather a holistic approach to deal with this scenario
        

---------------

# 🎯 Future



# GROWTH & Engagement
## HIGH

## MEDIUM
- leaderboards
    - users with most logs for the past week
    - dogs with the most steps (from walks) for the past week

## LOW
    
    

# FEATURE SETS
## HIGH
- 
    
## MEDIUM
- multiple simultaneous families
    - you should be able to invite users (e.g. dog walker or sitter) to your family temporarily and possible limit permissions or visibility
    - need a way to manage multiple families at once
        - create page for multiple navigation.
        - if you open the app and you have multiple families, then you can select which family to view
        - in settings page, nexxt to delete/leave family, would be "create another family" and "join another family"
        - permissions would need to be revamped. lock a user's subscption to a single family, but still allow them to navigate to diff families
    - revamp family invitations
        - add inviting by: username, email, and invitation links
- track steps & gps for walks
    - this can give you a map and total number of steps for the walk
    - this would them be turned into a leaderboard for the top steps total for dogs / top walk of the month
- multiple times of day for single reminder
    - e.g. a reminder could be for MWF, then a user instead of a single time of day 7:00AM they could make as many times as they want

- profile page
    - main dog page
        - have some at a glance read only info (age, pet type, breed...)
        - then show 4 controls: reminders, automations, profile, and contacts
    - bundle all of a dog's stuff under a profile page (icon, name, species, breed, birthday, gender, spayed/neutered, microchip, license, notes, has passed away (this would disable all reminders))
- mark dog as passed away
    - would cause all of the reminders to not send notifications or sound
    - there is a toggle in the settings for "Hide Deceased Pets"
        - this would hide the dog both from the pets page but also cause all of its other data (e.g. logs) to not be factored into logs/stats page
        - basically like the dog doesn't exist
- review unit types for meds
    - e.g. maybe add other stuff like tablets
    - review all units in general and add misisng stuff
- add hybrid custom attributes to reminders
    - we still allow for custom names
    - however, we show a dropdown of options. at the top the user can select custom, which then allows them to select an option
    - however, if they click something that isn't custom, then it'll basically select that in the dropdown and prefill the custom name with that type
- image sync
    - Sync icons and photos across devices
    - family member icons, dog icons, log photos
    - Show dog photo + name and family-member icon + name in each log cell; tap to view full-size images.

## LOW
- year in review
    - be able to see cumulative counts for different logs/things for a given year
- comments on logs
    - Allow users to comment on logs
    - Comment has: text, user, timestamp
    - You could also go indepth and allow editing of comment 
    - Allow comment delete but then show deleted comment in log
    - Show comments in a collapsible section below each log
- location-based reminders
  - Trigger reminders when arriving at or leaving locations like home, the dog park, or the vet clinic.
  - Include geofence management and battery‑friendly location updates


# UI & STYLING
## HIGH
- 

## MEDIUM
-
    
## LOW
- 

    

# SYNC & DATA HANDLING
## HIGH
- websockets

## MEDIUM
- offline mode manager for user config
- sign in with apple server notifications
    - can enable through develop apple portal and have backend receieve messages
    
## LOW
- GO THROUGH development.apple.com
    - find other capabilities or features we can enable or used (e.g. never knew about server notifications for sign in with apple)
- VISUAL CHANGES IMMEDIATELY FOR API CALLS
    - on almost all api calls we wait to update the UI (e.g. add/remove element) until call completes
    - ideally we should do that automatically, then, if it fails (aka != success && != no response), we revert the change
- codable
    - investigate using codable for storing/retrieving local data as well as sending/receiving files from server


# Integrations & External Services
- swift metrics
    - Integrate SwiftMetrics to track app usage and performance
    - Monitor daily/weekly active users, feature usage, and crash data
    - Helpful for understanding user engagement and app health
