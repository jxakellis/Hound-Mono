# Hound TODOs

## 🚀 Now
DONE
GOOGLE SIGN-IN
SERVER SIDE APPLE ID VERIFICATION
BATCH LOG UPDATES
SERVER SHOULD SEND LATEST VERSION
API SCHEMA FORMAT CHANGES

WIP
 - create or update api calls should return the full object itself (dogs, logs, remidners...), not just the id or nothing. this will help ensure that client reflects what the server has
 
 - implement a "mismatch" detector for create / update paths. basically the idea is simple, we have a log we want to create / update. from the server, we will then get the items created/updated. we update our local store with the new id/createdDate/modifiedDate/etc.... (since the server writes to those values) Then, we compare to see if the local item equals the server item. if they don't, then there is some data mismatch going on.

---

## 🎯 Future

- REFERRAL PROGRAM
    - “Give a Month, Get a Month”: users share a code; when a friend signs up and completes 30 days, both receive a free month. See how Monarch Money does it  
    - Build referral page that users can get a code to share with other users
    - They can also track the progress of their rewards
    - Only get reward if user actually buys subscription
    
- LOG ANALYTICS PAGE (like DogLog)
    - e.g. for the past 14 days for feed, you've had this many logs for each days
    - further, you could aggregate this data then bin it by hour, so over the past 14 days youve had x logs between 6-7am, x logs between 7-8am, etc.

- MULTIPLE TIMES OF DAY FOR SINGLE REMINDERS
    - e.g. a reminder could be for MWF, then a user instead of a single time of day 7:00AM they could make as many times as they want

- WEBSOCKETS
    - Use web sockets to update logs in real-time across devices

- ABOUT PAGE
    - Brief description of me and how hound came to be
    - Picture or two
    
- SYNCRONIZE CONTINUE WITH GOOGLE AND APPLE STYLING
    - these two buttons have similar styling, but it isnt the same. remake the style in hound with houndbuttons so they look identical 
    
- 24 HOUR TIME/CLOCK SETTING

- OFFLINE MODE MANAGER FOR EVERYTHING
    - have it also sync user config changes too so settings work

- VISUAL CHANGES IMMEDIATELY FOR API CALLS
    - on almost all api calls we wait to update the UI (e.g. add/remove element) until call completes
    - ideally we should do that automatically, then, if it fails (aka != success && != no response), we revert the change

- CODABLE
    - investigate using codable for storing/retrieving local data as well as sending/receiving files from server

- DYNAMIC ERROR MESSAGES
    - if an error cannot be matched to one defined in Constant.Error / ErrorConstant, then create a custom one. This should pull all available info from the error returned by the server.

- API CALLS RETURN UPDATED/CREATED OBJECT
    - instead of returning success or the id of the created item, the api call should return the full object
    - will help in detection of data saving faults along with tricky scenarios where server may save part of object 
    - e.g. take this kinda stupid hypothetical. updateLog is called with a log. it has new logLikeUserIds that haven't been synced (it was in offline mode), so offline mode manager knows the log needs to update with some new info, sending the log to the server. however, in the process, it detects that one of the new/removed userIds is invalid for some reason. thus everything succeeds but maybe only some of the userIds are added/saved.
    - or maybe the server may mutate certain data, we want the user to have the accurate representation

- CALENDAR VIEW
    - Visualize logs on a calendar grid in addition to the daily scroll.
    
- EMAIL SERVICE
    - whenever a user submits feedback about the app, send me an email
    - later we can do actual email that go to users about stuff but thats a whole thing

- MULTIPLE FAMILIES SIMULTANOUESLY
    - you should be able to invite users (e.g. dog walker or sitter) to your family temporarily and possible limit permissions or visibility
    - need a way to manage multiple families at once
        - create page for multiple navigation.
        - if you open the app and you have multiple families, then you can select which family to view
        - in settings page, nexxt to delete/leave family, would be "create another family" and "join another family"
        - permissions would need to be revamped. lock a user's subscption to a single family, but still allow them to navigate to diff families
    - revamp family invitations
        - add inviting by: username, email, and invitation links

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

- CUSTOM ALARM UI
    - Replace default alerts with a branded, Hound-styled view
    - Also, if there are a lot of pending reminders, offer a view that allows for bulk actions (e.g. See all, snooze all, dismiss all)
    
- LIVE ACTIVITIES (similar to Pup-To-Date)
    - Add live activities for tracking walks or other activities in real-time
    - Show on lock screen and notification center
      - Tap to stop and save duration as a log.

- NOTIFICATION ACTIONS
    - Rich actions for reminders  
    - In the iOS notification, dynamically offer “Log Now,” “Snooze,” or “Dismiss,” matching in-app options.
    
- MEDIA SYNC
    - Sync icons and photos across devices
    - family member icons, dog icons, log photos
    - Show dog photo + name and family-member icon + name in each log cell; tap to view full-size images.

- SWIFT METRICS
    - Integrate SwiftMetrics to track app usage and performance
    - Monitor daily/weekly active users, feature usage, and crash data
    - Helpful for understanding user engagement and app health

- COMMENTING SYSTEM
    - Allow users to comment on logs
    - Comment has: text, user, timestamp
    - You could also go indepth and allow editing of comment 
    - Allow comment delete but then show deleted comment in log
    - Show comments in a collapsible section below each log

---

## 💡 Additional Ideas

- **Siri Shortcuts & Widgets**  
  Quick “Log a Walk” or “Log Water” shortcuts; Home Screen widget showing today’s reminders.  
- **HealthKit Integration**  
  Import weight trends or export pet health data alongside HealthKit.  
- **Community Features**  
  Optional in-app feed to share pet moments; family chat or notes section.
