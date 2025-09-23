/*
 * ACTIVE REMINDER INVENTORY
 */
WITH activeReminders AS (
    SELECT
        dr.reminderUUID,
        dr.dogUUID,
        dr.reminderType,
        dr.reminderIsTriggerResult,
        COALESCE(rat.readableValue, dr.reminderCustomActionName) AS reminderAction
    FROM dogReminders dr
    LEFT JOIN reminderActionType rat ON dr.reminderActionTypeId = rat.reminderActionTypeId
    WHERE
        dr.reminderIsDeleted = 0
        AND dr.reminderIsEnabled = 1
)
SELECT
    ar.reminderType AS 'Reminder Type',
    ar.reminderAction AS 'Action',
    COUNT(*) AS 'Active Reminders',
    SUM(CASE WHEN ar.reminderIsTriggerResult = 1 THEN 1 ELSE 0 END) AS 'Trigger Generated',
    SUM(CASE WHEN ar.reminderIsTriggerResult = 0 THEN 1 ELSE 0 END) AS 'User Created'
FROM activeReminders ar
GROUP BY
    ar.reminderType,
    ar.reminderAction
ORDER BY
    COUNT(*) DESC,
    ar.reminderType,
    ar.reminderAction;


/*
 * REMINDER CREATION TREND (LAST 12 WEEKS)
 */
WITH timeframeConstants AS (
    SELECT 12 AS weeksToReview
),
recentReminders AS (
    SELECT
        dr.reminderUUID,
        dr.dogUUID,
        DATE(dr.reminderCreated) AS reminderCreatedDate,
        YEARWEEK(dr.reminderCreated, 1) AS reminderYearWeek
    FROM dogReminders dr
    CROSS JOIN timeframeConstants tc
    WHERE
        dr.reminderIsDeleted = 0
        AND dr.reminderCreated >= DATE_SUB(CURRENT_DATE, INTERVAL tc.weeksToReview WEEK)
)
SELECT
    DATE_SUB(MIN(rr.reminderCreatedDate), INTERVAL WEEKDAY(MIN(rr.reminderCreatedDate)) DAY) AS 'Week Start',
    COUNT(*) AS 'Reminders Created',
    COUNT(DISTINCT rr.dogUUID) AS 'Dogs Creating Reminders'
FROM recentReminders rr
GROUP BY
    rr.reminderYearWeek
ORDER BY
    rr.reminderYearWeek DESC;


/*
 * REMINDER COMPLETION VOLUME BY ACTION (LAST 30 DAYS)
 */
WITH timeframeConstants AS (
    SELECT 30 AS daysToReview
),
logsWithinPeriod AS (
    SELECT
        dl.logUUID,
        dl.logStartDate,
        dl.logCreatedByReminderUUID
    FROM dogLogs dl
    CROSS JOIN timeframeConstants tc
    WHERE
        dl.logIsDeleted = 0
        AND dl.logStartDate >= DATE_SUB(CURRENT_TIMESTAMP, INTERVAL tc.daysToReview DAY)
),
reminderLogs AS (
    SELECT
        lwp.logUUID,
        lwp.logStartDate,
        dr.reminderUUID,
        dr.reminderType,
        COALESCE(rat.readableValue, dr.reminderCustomActionName) AS reminderAction
    FROM logsWithinPeriod lwp
    JOIN dogReminders dr ON lwp.logCreatedByReminderUUID = dr.reminderUUID
    LEFT JOIN reminderActionType rat ON dr.reminderActionTypeId = rat.reminderActionTypeId
    WHERE
        dr.reminderIsDeleted = 0
)
SELECT
    rl.reminderAction AS 'Action',
    rl.reminderType AS 'Reminder Type',
    COUNT(*) AS 'Reminder Driven Logs',
    ROUND(COUNT(*) / NULLIF((SELECT COUNT(*) FROM logsWithinPeriod), 0) * 100, 2) AS 'Share of Period Logs (%)'
FROM reminderLogs rl
GROUP BY
    rl.reminderAction,
    rl.reminderType
ORDER BY
    COUNT(*) DESC,
    rl.reminderAction;


/*
 * REMINDER COMPLETION TIMELINESS (MINUTES, LAST 30 DAYS)
 */
WITH timeframeConstants AS (
    SELECT 30 AS daysToReview
),
reminderCompletionDelays AS (
    SELECT
        COALESCE(rat.readableValue, dr.reminderCustomActionName) AS reminderAction,
        dr.reminderType,
        TIMESTAMPDIFF(MINUTE, dr.reminderExecutionDate, dl.logStartDate) AS minutesFromSchedule
    FROM dogLogs dl
    JOIN dogReminders dr ON dl.logCreatedByReminderUUID = dr.reminderUUID
    LEFT JOIN reminderActionType rat ON dr.reminderActionTypeId = rat.reminderActionTypeId
    CROSS JOIN timeframeConstants tc
    WHERE
        dl.logIsDeleted = 0
        AND dr.reminderIsDeleted = 0
        AND dr.reminderExecutionDate IS NOT NULL
        AND dl.logStartDate >= DATE_SUB(CURRENT_TIMESTAMP, INTERVAL tc.daysToReview DAY)
        AND dr.reminderExecutionDate >= DATE_SUB(CURRENT_TIMESTAMP, INTERVAL tc.daysToReview DAY)
)
SELECT
    rcd.reminderAction AS 'Action',
    rcd.reminderType AS 'Reminder Type',
    AVG(rcd.minutesFromSchedule) AS 'Average Minutes From Scheduled Time',
    AVG(ABS(rcd.minutesFromSchedule)) AS 'Average Absolute Minutes Difference',
    MIN(rcd.minutesFromSchedule) AS 'Earliest Completion (Minutes)',
    MAX(rcd.minutesFromSchedule) AS 'Latest Completion (Minutes)',
    COUNT(*) AS 'Logged Completions'
FROM reminderCompletionDelays rcd
GROUP BY
    rcd.reminderAction,
    rcd.reminderType
ORDER BY
    AVG(ABS(rcd.minutesFromSchedule)) ASC,
    rcd.reminderAction;


/*
 * REMINDER RECIPIENT DISTRIBUTION
 */
WITH activeReminders AS (
    SELECT
        dr.reminderUUID
    FROM dogReminders dr
    WHERE
        dr.reminderIsDeleted = 0
        AND dr.reminderIsEnabled = 1
),
recipientCounts AS (
    SELECT
        ar.reminderUUID,
        COUNT(drr.userId) AS recipientCount
    FROM activeReminders ar
    LEFT JOIN dogReminderRecipient drr ON ar.reminderUUID = drr.reminderUUID
    GROUP BY
        ar.reminderUUID
),
reminderTotals AS (
    SELECT COUNT(*) AS activeReminderCount FROM activeReminders
)
SELECT
    rc.recipientCount AS 'Recipient Count',
    COUNT(*) AS 'Reminders',
    ROUND(COUNT(*) / NULLIF((SELECT activeReminderCount FROM reminderTotals), 0) * 100, 2) AS 'Share of Active Reminders (%)'
FROM recipientCounts rc
GROUP BY
    rc.recipientCount
ORDER BY
    rc.recipientCount;


/*
 * REMINDER COVERAGE PER DOG
 */
WITH activeDogs AS (
    SELECT
        d.dogUUID
    FROM dogs d
    WHERE
        d.dogIsDeleted = 0
),
activeReminders AS (
    SELECT
        dr.reminderUUID,
        dr.dogUUID
    FROM dogReminders dr
    WHERE
        dr.reminderIsDeleted = 0
        AND dr.reminderIsEnabled = 1
),
remindersPerDog AS (
    SELECT
        ad.dogUUID,
        COUNT(ar.reminderUUID) AS reminderCount
    FROM activeDogs ad
    LEFT JOIN activeReminders ar ON ad.dogUUID = ar.dogUUID
    GROUP BY
        ad.dogUUID
),
dogTotals AS (
    SELECT
        COUNT(*) AS dogCount,
        SUM(CASE WHEN rpd.reminderCount > 0 THEN 1 ELSE 0 END) AS dogsWithReminder,
        AVG(rpd.reminderCount) AS averageRemindersPerDog,
        MAX(rpd.reminderCount) AS maxRemindersPerDog
    FROM remindersPerDog rpd
)
SELECT
    dt.dogCount AS 'Active Dogs',
    dt.dogsWithReminder AS 'Dogs With Active Reminders',
    ROUND(dt.dogsWithReminder / NULLIF(dt.dogCount, 0) * 100, 2) AS 'Coverage (%)',
    dt.averageRemindersPerDog AS 'Average Reminders Per Dog',
    dt.maxRemindersPerDog AS 'Max Reminders Per Dog'
FROM dogTotals dt;