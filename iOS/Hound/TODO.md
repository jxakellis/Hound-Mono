# 🚀 Now
# DONE
GOOGLE SIGN-IN
NOTIFICATION ACTIONS
DOUBLE TAP TO LIKE/UNLIKE
SWIPE TO LIKE/UNLIKE

SERVER SIDE APPLE ID VERIFICATION
BATCH LOG UPDATES
SERVER SHOULD SEND LATEST VERSION
API SCHEMA FORMAT CHANGES
TRANSACTION LINKING LOGIC REWORK
API CALLS RETURN UPDATED/CREATED OBJECT
API CALLS MISMATCH INPUT OBJECT VS RETURNED OBJECT DETECTOR

# TEST
- TODO BUG if you create a new account transacitons dont link (thats expected), however if you create a new family for a same account, only some link
    - the expiring transaction appears and i can see it, but the renewing one doesnt appear
    
- swipe to link / unlike
- delete button in edit log/dog/etc page (bug caused view to not dismiss)

- transactions & linking
    - buy trans
    - delete family and make new one (does it relink?)
    - delete family and join one (nothing should link)
- offline mode
    - create a dog and make sure it and everything under it creates
    - update dog then CRUD some of its logs/reminders/triggers. make sure it all updates
- CRUD for dogs/logs/reminders/triggers
    - make sure that ui and everything updates as expected and we dont get mismatch errors
    
# WIP
- 24 HOUR TIME/CLOCK SETTING
    - ability to toggle 24-hour display in settings
    - apply consistently across reminders, logs, and analytics
- CUSTOM ALARM UI
    - Replace default alerts with a branded, Hound-styled view
    - Also, if there are a lot of pending reminders, offer a view that allows for bulk actions (e.g. See all, snooze all, dismiss all)
- INFO BUBBLES FOR NEW FEATURES

---

# 🎯 Future

# GROWTH & Engagement
- REFERRAL PROGRAM
    - “Give a Month, Get a Month”: users share a code; when a friend signs up and completes 30 days, both receive a free month. See how Monarch Money does it  
    - Build referral page that users can get a code to share with other users
    - They can also track the progress of their rewards
    - Only get reward if user actually buys subscription
- Community Features
  - Optional in-app feed to share pet moments; family chat or notes section.
  - Include moderation tools and the ability to mute or report content.
    
# FEATURE SETS
- LOG ANALYTICS PAGE (like DogLog)
    - e.g. for the past 14 days for feed, you've had this many logs for each days
    - further, you could aggregate this data then bin it by hour, so over the past 14 days youve had x logs between 6-7am, x logs between 7-8am, etc.
- LIVE ACTIVITIES (similar to Pup-To-Date)
    - Add live activities for tracking walks or other activities in real-time
    - Show on lock screen and notification center
      - Tap to stop and save duration as a log.
    - Live activity location tracking
        - Attach GPS route or park location to walk entries
        - Display basic stats like distance and duration
- ADDITIONAL DOG FIELDS
    - There should be static 1:1 fields on a dog itself
        - Date of birth  
        - Sex  
        - Microchip #  
        - License #  
        - Rabies vaccine #  
        - Insurance provider & #  
        - Notes  
    - there should also be dynamic fields
        - weight
        - temperature
        - etc.
        - you could view statistics on these fields over time, see how your dog is envolving. tie into "Analytics on Dogs"
- TAGGING SYSTEM
    - Custom tags like #training or #meds for better filtering
    - Filter analytics and reminders by tag
- MULTIPLE TIMES OF DAY FOR SINGLE REMINDERS
    - e.g. a reminder could be for MWF, then a user instead of a single time of day 7:00AM they could make as many times as they want
- MULTIPLE FAMILIES SIMULTANOUESLY
    - you should be able to invite users (e.g. dog walker or sitter) to your family temporarily and possible limit permissions or visibility
    - need a way to manage multiple families at once
        - create page for multiple navigation.
        - if you open the app and you have multiple families, then you can select which family to view
        - in settings page, nexxt to delete/leave family, would be "create another family" and "join another family"
        - permissions would need to be revamped. lock a user's subscption to a single family, but still allow them to navigate to diff families
    - revamp family invitations
        - add inviting by: username, email, and invitation links
- COMMENTING SYSTEM
    - Allow users to comment on logs
    - Comment has: text, user, timestamp
    - You could also go indepth and allow editing of comment 
    - Allow comment delete but then show deleted comment in log
    - Show comments in a collapsible section below each log
- LOG TEMPLATES
    - allow users to save frequently used log formats (e.g., walk, feeding)
    - templates prefill fields to speed up creation
- Location‑Based Reminders
  - Trigger reminders when arriving at or leaving locations like home, the dog park, or the vet clinic.
  - Include geofence management and battery‑friendly location updates.

# UI & STYLING
- CALENDAR VIEW
    - Visualize logs on a calendar grid in addition to the daily scroll.
- LOGS QUICK SEARCH
    - add magnifying glass to quickly search for things without opening the filter page
    - ensure that as many things as possible are searchable on a log
- ABOUT PAGE
    - Brief description of me and how hound came to be
    - Picture or two
- SYNCRONIZE CONTINUE WITH GOOGLE AND APPLE STYLING
    - these two buttons have similar styling, but it isnt the same. remake the style in hound with houndbuttons so they look identical 
- TVC SELECTION ANIMATIONS
    - add back animations for when TVCs are selected. reminder, log, etc...
    - its tricky because it shouldnt select the whole cell (we are offset by abshori on each side) but we cant also make the table view inset b/c then when you swipe to delete, then it will look weird and not start from the edge of the screen. is there a way to isnet cells so the swipe to delete/interact starts at the edge of ths screen but the actual content inside is inset (and the deafult selection animation looks fine?).
- USE setCustomSpacing
    - inside stack views instead of nesting lots of stacks to get desired spacing
    
# SYNC & DATA HANDLING
- WEBSOCKETS
    - Use web sockets to update logs in real-time across devices
- OFFLINE MODE MANAGER FOR EVERYTHING
    - have it also sync user config changes too so settings work
- VISUAL CHANGES IMMEDIATELY FOR API CALLS
    - on almost all api calls we wait to update the UI (e.g. add/remove element) until call completes
    - ideally we should do that automatically, then, if it fails (aka != success && != no response), we revert the change
- CODABLE
    - investigate using codable for storing/retrieving local data as well as sending/receiving files from server
- DYNAMIC ERROR MESSAGES
    - if an error cannot be matched to one defined in Constant.Error / ErrorConstant, then create a custom one. This should pull all available info from the error returned by the server.
- MICROSOFT AND FACEBOOK SIGN-IN
    - add microsoft and facebook sign-in options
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
