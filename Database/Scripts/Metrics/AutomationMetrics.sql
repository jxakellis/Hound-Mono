/*
 * REMINDER CREATION COHORTS FOR LAST 12 WEEKS
 */
WITH reportingConstants AS (
    SELECT
        12 AS weeksToReport,
        100.0 AS percentageMultiplier
),
reminderCreations AS (
    SELECT
        dr.reminderUUID,
        DATE(dr.reminderCreated) AS creationDate,
        DATE_SUB(DATE(dr.reminderCreated), INTERVAL WEEKDAY(dr.reminderCreated) DAY) AS weekStartDate,
        YEARWEEK(dr.reminderCreated, 3) AS creationWeek,
        dr.reminderIsEnabled
    FROM dogReminders dr
    CROSS JOIN reportingConstants rc
    WHERE
        dr.reminderIsDeleted = 0
        AND dr.reminderCreated >= DATE_SUB(CURRENT_DATE, INTERVAL rc.weeksToReport WEEK)
)
SELECT
    rc.weekStartDate AS 'Week Starting',
    COUNT(*) AS 'Reminders Created',
    SUM(CASE WHEN rc.reminderIsEnabled = 1 THEN 1 ELSE 0 END) AS 'Enabled As Of Today',
    ROUND(
        SUM(CASE WHEN rc.reminderIsEnabled = 1 THEN 1 ELSE 0 END) * (SELECT percentageMultiplier FROM reportingConstants)
        / NULLIF(COUNT(*), 0),
        2
    ) AS 'Enablement Rate (%)'
FROM reminderCreations rc
GROUP BY
    rc.creationWeek,
    rc.weekStartDate
ORDER BY
    rc.weekStartDate DESC;



/*
 * TRIGGER UTILIZATION AND PERFORMANCE BY TYPE
 */
WITH reportingConstants AS (
    SELECT
        7 AS daysPastWeek,
        30 AS daysPastMonth
),
activeTriggers AS (
    SELECT
        dt.triggerUUID,
        dt.dogUUID,
        dt.triggerType,
        dt.triggerManualCondition,
        dt.triggerAlarmCreatedCondition
    FROM dogTriggers dt
    WHERE dt.triggerIsDeleted = 0
),
triggerActivationSummary AS (
    SELECT
        at.triggerUUID,
        SUM(
            CASE
                WHEN dta.activationDate >= DATE_SUB(CURRENT_TIMESTAMP, INTERVAL rc.daysPastWeek DAY)
                THEN 1
                ELSE 0
            END
        ) AS activationsPast7Days,
        SUM(
            CASE
                WHEN dta.activationDate >= DATE_SUB(CURRENT_TIMESTAMP, INTERVAL rc.daysPastMonth DAY)
                THEN 1
                ELSE 0
            END
        ) AS activationsPast30Days,
        COUNT(dta.activationId) AS totalActivations
    FROM activeTriggers at
    LEFT JOIN dogTriggerActivation dta ON at.triggerUUID = dta.triggerUUID
    CROSS JOIN reportingConstants rc
    GROUP BY
        at.triggerUUID
),
triggerStats AS (
    SELECT
        at.triggerUUID,
        at.triggerType,
        at.triggerManualCondition,
        at.triggerAlarmCreatedCondition,
        COALESCE(tas.activationsPast7Days, 0) AS activationsPast7Days,
        COALESCE(tas.activationsPast30Days, 0) AS activationsPast30Days,
        COALESCE(tas.totalActivations, 0) AS totalActivations
    FROM activeTriggers at
    LEFT JOIN triggerActivationSummary tas ON at.triggerUUID = tas.triggerUUID
)
SELECT
    ts.triggerType AS 'Trigger Type',
    COUNT(*) AS 'Active Triggers',
    SUM(CASE WHEN ts.triggerManualCondition = 1 THEN 1 ELSE 0 END) AS 'Manual Condition Enabled',
    SUM(CASE WHEN ts.triggerAlarmCreatedCondition = 1 THEN 1 ELSE 0 END) AS 'Alarm Created Condition Enabled',
    ROUND(AVG(ts.activationsPast7Days), 2) AS 'Avg Activations Past 7 Days',
    ROUND(AVG(ts.activationsPast30Days), 2) AS 'Avg Activations Past 30 Days',
    ROUND(AVG(ts.totalActivations), 2) AS 'Avg Lifetime Activations'
FROM triggerStats ts
GROUP BY
    ts.triggerType
ORDER BY
    ts.triggerType;



/*
 * TRIGGER RESULT ACTION MIX
 */
WITH reportingConstants AS (
    SELECT 30 AS daysPastMonth
),
triggerResults AS (
    SELECT
        dtrr.triggerUUID,
        COALESCE(rat.readableValue, dtrr.reminderCustomActionName) AS reminderActionName
    FROM dogTriggerReminderResult dtrr
    LEFT JOIN reminderActionType rat ON dtrr.reminderActionTypeId = rat.reminderActionTypeId
),
triggerActivationCounts AS (
    SELECT
        dta.triggerUUID,
        SUM(
            CASE
                WHEN dta.activationDate >= DATE_SUB(CURRENT_TIMESTAMP, INTERVAL rc.daysPastMonth DAY)
                THEN 1
                ELSE 0
            END
        ) AS activationsPast30Days,
        COUNT(dta.activationId) AS lifetimeActivations
    FROM dogTriggerActivation dta
    CROSS JOIN reportingConstants rc
    GROUP BY
        dta.triggerUUID
),
triggerActionSummary AS (
    SELECT
        tr.reminderActionName,
        COUNT(DISTINCT tr.triggerUUID) AS triggersConfigured,
        SUM(COALESCE(tac.activationsPast30Days, 0)) AS activationsPast30Days,
        SUM(COALESCE(tac.lifetimeActivations, 0)) AS lifetimeActivations
    FROM triggerResults tr
    LEFT JOIN triggerActivationCounts tac ON tr.triggerUUID = tac.triggerUUID
    GROUP BY
        tr.reminderActionName
)
SELECT
    tas.reminderActionName AS 'Action Delivered',
    tas.triggersConfigured AS 'Triggers Configured',
    tas.activationsPast30Days AS 'Activations Past 30 Days',
    tas.lifetimeActivations AS 'Lifetime Activations'
FROM triggerActionSummary tas
ORDER BY
    tas.activationsPast30Days DESC,
    tas.lifetimeActivations DESC;
