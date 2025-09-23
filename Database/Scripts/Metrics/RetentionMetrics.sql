/*
 * COHORT RETENTION SUMMARY (MONTHLY)
 */
WITH
    configuration AS (
        SELECT
            DATE_FORMAT(DATE_SUB(CURRENT_DATE, INTERVAL 5 MONTH), '%Y-%m-01') AS cohortWindowStart,
            DATE_FORMAT(DATE_ADD(CURRENT_DATE, INTERVAL 1 MONTH), '%Y-%m-01') AS cohortWindowEnd
    ),
    cohortUsers AS (
        SELECT
            DATE_FORMAT(u.userAccountCreationDate, '%Y-%m-01') AS cohortMonth,
            TIMESTAMPDIFF(DAY, u.userAccountCreationDate, u.userLatestRequestDate) AS daysActiveFromCreation
        FROM users u
        CROSS JOIN configuration c
        WHERE u.userAccountCreationDate >= c.cohortWindowStart
            AND u.userAccountCreationDate < c.cohortWindowEnd
    ),
    cohortSummary AS (
        SELECT
            cu.cohortMonth,
            COUNT(*) AS newUsers,
            SUM(CASE WHEN cu.daysActiveFromCreation >= 1 THEN 1 ELSE 0 END) AS retainedDay1,
            SUM(CASE WHEN cu.daysActiveFromCreation >= 7 THEN 1 ELSE 0 END) AS retainedDay7,
            SUM(CASE WHEN cu.daysActiveFromCreation >= 30 THEN 1 ELSE 0 END) AS retainedDay30,
            SUM(CASE WHEN cu.daysActiveFromCreation >= 90 THEN 1 ELSE 0 END) AS retainedDay90
        FROM cohortUsers cu
        GROUP BY cu.cohortMonth
    )
SELECT
    cs.cohortMonth AS 'Cohort Month',
    cs.newUsers AS 'New Users',
    cs.retainedDay1 AS 'Retained Day 1',
    ROUND(cs.retainedDay1 / NULLIF(cs.newUsers, 0) * 100, 2) AS 'Day 1 Retention (%)',
    cs.retainedDay7 AS 'Retained Day 7',
    ROUND(cs.retainedDay7 / NULLIF(cs.newUsers, 0) * 100, 2) AS 'Day 7 Retention (%)',
    cs.retainedDay30 AS 'Retained Day 30',
    ROUND(cs.retainedDay30 / NULLIF(cs.newUsers, 0) * 100, 2) AS 'Day 30 Retention (%)',
    cs.retainedDay90 AS 'Retained Day 90',
    ROUND(cs.retainedDay90 / NULLIF(cs.newUsers, 0) * 100, 2) AS 'Day 90 Retention (%)'
FROM cohortSummary cs
ORDER BY cs.cohortMonth;



/*
 * ACCOUNT AGE AND ACTIVITY SUMMARY
 */
WITH
    configuration AS (
        SELECT
            CURRENT_DATE AS today,
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 1 DAY) AS oneDayWindowStart,
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 7 DAY) AS sevenDayWindowStart,
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS thirtyDayWindowStart,
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 90 DAY) AS ninetyDayWindowStart,
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 180 DAY) AS oneEightyDayWindowStart,
            7 AS sevenDayThreshold,
            30 AS thirtyDayThreshold,
            90 AS ninetyDayThreshold,
            180 AS oneEightyDayThreshold,
            365 AS threeSixtyFiveDayThreshold
    ),
    userActivity AS (
        SELECT
            CASE
                WHEN TIMESTAMPDIFF(DAY, u.userAccountCreationDate, c.today) < c.sevenDayThreshold THEN '0-6 Days Old'
                WHEN TIMESTAMPDIFF(DAY, u.userAccountCreationDate, c.today) < c.thirtyDayThreshold THEN '7-29 Days Old'
                WHEN TIMESTAMPDIFF(DAY, u.userAccountCreationDate, c.today) < c.ninetyDayThreshold THEN '30-89 Days Old'
                WHEN TIMESTAMPDIFF(DAY, u.userAccountCreationDate, c.today) < c.oneEightyDayThreshold THEN '90-179 Days Old'
                WHEN TIMESTAMPDIFF(DAY, u.userAccountCreationDate, c.today) < c.threeSixtyFiveDayThreshold THEN '180-364 Days Old'
                ELSE '365+ Days Old'
            END AS accountAgeBucket,
            CASE WHEN u.userLatestRequestDate >= c.oneDayWindowStart THEN 1 ELSE 0 END AS activePastDay,
            CASE WHEN u.userLatestRequestDate >= c.sevenDayWindowStart THEN 1 ELSE 0 END AS activePastSevenDays,
            CASE WHEN u.userLatestRequestDate >= c.thirtyDayWindowStart THEN 1 ELSE 0 END AS activePastThirtyDays,
            CASE WHEN u.userLatestRequestDate >= c.ninetyDayWindowStart THEN 1 ELSE 0 END AS activePastNinetyDays,
            CASE WHEN u.userLatestRequestDate >= c.oneEightyDayWindowStart THEN 1 ELSE 0 END AS activePastOneEightyDays
        FROM users u
        CROSS JOIN configuration c
    ),
    aggregated AS (
        SELECT
            ua.accountAgeBucket,
            COUNT(*) AS totalUsers,
            SUM(ua.activePastDay) AS activePastDay,
            SUM(ua.activePastSevenDays) AS activePastSevenDays,
            SUM(ua.activePastThirtyDays) AS activePastThirtyDays,
            SUM(ua.activePastNinetyDays) AS activePastNinetyDays,
            SUM(ua.activePastOneEightyDays) AS activePastOneEightyDays
        FROM userActivity ua
        GROUP BY ua.accountAgeBucket
    )
SELECT
    a.accountAgeBucket AS 'Account Age Bucket',
    a.totalUsers AS 'Users',
    a.activePastDay AS 'Active Past 24h',
    ROUND(a.activePastDay / NULLIF(a.totalUsers, 0) * 100, 2) AS '24h Activity Rate (%)',
    a.activePastSevenDays AS 'Active Past 7d',
    ROUND(a.activePastSevenDays / NULLIF(a.totalUsers, 0) * 100, 2) AS '7d Activity Rate (%)',
    a.activePastThirtyDays AS 'Active Past 30d',
    ROUND(a.activePastThirtyDays / NULLIF(a.totalUsers, 0) * 100, 2) AS '30d Activity Rate (%)',
    a.activePastNinetyDays AS 'Active Past 90d',
    ROUND(a.activePastNinetyDays / NULLIF(a.totalUsers, 0) * 100, 2) AS '90d Activity Rate (%)',
    a.activePastOneEightyDays AS 'Active Past 180d',
    ROUND(a.activePastOneEightyDays / NULLIF(a.totalUsers, 0) * 100, 2) AS '180d Activity Rate (%)'
FROM aggregated a
ORDER BY
    CASE a.accountAgeBucket
        WHEN '0-6 Days Old' THEN 1
        WHEN '7-29 Days Old' THEN 2
        WHEN '30-89 Days Old' THEN 3
        WHEN '90-179 Days Old' THEN 4
        WHEN '180-364 Days Old' THEN 5
        ELSE 6
    END;



/*
 * INACTIVE USER SUMMARY
 */
WITH
    configuration AS (
        SELECT
            CURRENT_DATE AS today,
            30 AS firstThreshold,
            60 AS secondThreshold,
            90 AS thirdThreshold,
            180 AS fourthThreshold
    ),
    userInactivity AS (
        SELECT
            CASE
                WHEN TIMESTAMPDIFF(DAY, u.userLatestRequestDate, c.today) BETWEEN c.firstThreshold AND c.secondThreshold - 1 THEN '30-59 Days Inactive'
                WHEN TIMESTAMPDIFF(DAY, u.userLatestRequestDate, c.today) BETWEEN c.secondThreshold AND c.thirdThreshold - 1 THEN '60-89 Days Inactive'
                WHEN TIMESTAMPDIFF(DAY, u.userLatestRequestDate, c.today) BETWEEN c.thirdThreshold AND c.fourthThreshold - 1 THEN '90-179 Days Inactive'
                WHEN TIMESTAMPDIFF(DAY, u.userLatestRequestDate, c.today) >= c.fourthThreshold THEN '180+ Days Inactive'
            END AS inactivityBucket,
            CASE WHEN u.userEmail IS NOT NULL THEN 1 ELSE 0 END AS hasContactEmail
        FROM users u
        CROSS JOIN configuration c
        WHERE TIMESTAMPDIFF(DAY, u.userLatestRequestDate, c.today) >= c.firstThreshold
    ),
    aggregated AS (
        SELECT
            ui.inactivityBucket,
            COUNT(*) AS userCount,
            SUM(ui.hasContactEmail) AS usersWithEmail
        FROM userInactivity ui
        GROUP BY ui.inactivityBucket
    ),
    totals AS (
        SELECT SUM(userCount) AS totalUsers FROM aggregated
    )
SELECT
    a.inactivityBucket AS 'Inactivity Bucket',
    a.userCount AS 'Users',
    a.usersWithEmail AS 'Users With Email',
    ROUND(a.usersWithEmail / NULLIF(a.userCount, 0) * 100, 2) AS 'Contactable Users (%)',
    ROUND(a.userCount / NULLIF(t.totalUsers, 0) * 100, 2) AS 'Share of Inactive Users (%)'
FROM aggregated a
CROSS JOIN totals t
ORDER BY
    CASE a.inactivityBucket
        WHEN '30-59 Days Inactive' THEN 1
        WHEN '60-89 Days Inactive' THEN 2
        WHEN '90-179 Days Inactive' THEN 3
        ELSE 4
    END;


/*
 * DAILY ACTIVE USERS VS NEW ACCOUNTS (LAST 30 DAYS)
 */
WITH RECURSIVE
    configuration AS (
        SELECT
            DATE_SUB(CURRENT_DATE, INTERVAL 29 DAY) AS startDate,
            CURRENT_DATE AS endDate
    ),
    calendar AS (
        SELECT c.startDate AS activityDate
        FROM configuration c
        UNION ALL
        SELECT DATE_ADD(calendar.activityDate, INTERVAL 1 DAY)
        FROM calendar
        CROSS JOIN configuration c
        WHERE calendar.activityDate < c.endDate
    ),
    dailyActiveUsers AS (
        SELECT
            DATE(pr.requestDate) AS activityDate,
            COUNT(DISTINCT pr.requestUserId) AS dailyActiveUsers
        FROM previousRequests pr
        CROSS JOIN configuration c
        WHERE pr.requestDate >= c.startDate
            AND pr.requestDate < DATE_ADD(c.endDate, INTERVAL 1 DAY)
            AND pr.requestUserId IS NOT NULL
            AND pr.requestOriginalURL != '/watchdog'
        GROUP BY DATE(pr.requestDate)
    ),
    dailyNewUsers AS (
        SELECT
            DATE(u.userAccountCreationDate) AS activityDate,
            COUNT(*) AS newUsers
        FROM users u
        CROSS JOIN configuration c
        WHERE u.userAccountCreationDate >= c.startDate
            AND u.userAccountCreationDate < DATE_ADD(c.endDate, INTERVAL 1 DAY)
        GROUP BY DATE(u.userAccountCreationDate)
    )
SELECT
    cal.activityDate AS 'Activity Date',
    COALESCE(dau.dailyActiveUsers, 0) AS 'Daily Active Users',
    COALESCE(dnu.newUsers, 0) AS 'New Accounts',
    ROUND(AVG(COALESCE(dau.dailyActiveUsers, 0)) OVER (ORDER BY cal.activityDate ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 2) AS '7-Day Avg Active Users',
    ROUND(COALESCE(dau.dailyActiveUsers, 0) / NULLIF(COALESCE(dnu.newUsers, 0), 0), 2) AS 'Active-to-New Ratio'
FROM calendar cal
LEFT JOIN dailyActiveUsers dau ON dau.activityDate = cal.activityDate
LEFT JOIN dailyNewUsers dnu ON dnu.activityDate = cal.activityDate
ORDER BY cal.activityDate;



/*
 * LIFETIME LOG ACTIVITY DISTRIBUTION
 */
WITH
    configuration AS (
        SELECT
            5 AS lightUsageUpperBound,
            20 AS coreUsageUpperBound,
            50 AS powerUsageUpperBound
    ),
    logCounts AS (
        SELECT
            dl.logCreatedBy AS userId,
            COUNT(*) AS logCount
        FROM dogLogs dl
        WHERE dl.logIsDeleted = 0
        GROUP BY dl.logCreatedBy
    ),
    userLogCounts AS (
        SELECT
            u.userId,
            COALESCE(lc.logCount, 0) AS logCount
        FROM users u
        LEFT JOIN logCounts lc ON lc.userId = u.userId
    ),
    bucketed AS (
        SELECT
            CASE
                WHEN ulc.logCount = 0 THEN '0 Logs Created'
                WHEN ulc.logCount <= c.lightUsageUpperBound THEN CONCAT('1-', c.lightUsageUpperBound, ' Logs Created')
                WHEN ulc.logCount <= c.coreUsageUpperBound THEN CONCAT(c.lightUsageUpperBound + 1, '-', c.coreUsageUpperBound, ' Logs Created')
                WHEN ulc.logCount <= c.powerUsageUpperBound THEN CONCAT(c.coreUsageUpperBound + 1, '-', c.powerUsageUpperBound, ' Logs Created')
                ELSE CONCAT(c.powerUsageUpperBound + 1, '+ Logs Created')
            END AS activityBucket,
            CASE
                WHEN ulc.logCount = 0 THEN 1
                WHEN ulc.logCount <= c.lightUsageUpperBound THEN 2
                WHEN ulc.logCount <= c.coreUsageUpperBound THEN 3
                WHEN ulc.logCount <= c.powerUsageUpperBound THEN 4
                ELSE 5
            END AS bucketOrder,
            COUNT(*) AS userCount
        FROM userLogCounts ulc
        CROSS JOIN configuration c
        GROUP BY activityBucket, bucketOrder
    ),
    totals AS (
        SELECT SUM(userCount) AS totalUsers FROM bucketed
    )
SELECT
    b.activityBucket AS 'Lifetime Log Activity',
    b.userCount AS 'Users',
    ROUND(b.userCount / NULLIF(t.totalUsers, 0) * 100, 2) AS 'Share of Users (%)'
FROM bucketed b
CROSS JOIN totals t
ORDER BY b.bucketOrder;



/*
 * RECENT LOG ACTIVITY DISTRIBUTION (LAST 30 DAYS)
 */
WITH
    configuration AS (
        SELECT
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS windowStart,
            3 AS lightUsageUpperBound,
            10 AS coreUsageUpperBound,
            25 AS powerUsageUpperBound
    ),
    logCounts AS (
        SELECT
            dl.logCreatedBy AS userId,
            COUNT(*) AS logCount
        FROM dogLogs dl
        CROSS JOIN configuration c
        WHERE dl.logIsDeleted = 0
            AND dl.logCreated >= c.windowStart
        GROUP BY dl.logCreatedBy
    ),
    eligibleUsers AS (
        SELECT
            u.userId
        FROM users u
        CROSS JOIN configuration c
        WHERE u.userLatestRequestDate >= c.windowStart
    ),
    userLogCounts AS (
        SELECT
            eu.userId,
            COALESCE(lc.logCount, 0) AS logCount
        FROM eligibleUsers eu
        LEFT JOIN logCounts lc ON lc.userId = eu.userId
    ),
    bucketed AS (
        SELECT
            CASE
                WHEN ulc.logCount = 0 THEN '0 Logs Created'
                WHEN ulc.logCount <= c.lightUsageUpperBound THEN CONCAT('1-', c.lightUsageUpperBound, ' Logs Created')
                WHEN ulc.logCount <= c.coreUsageUpperBound THEN CONCAT(c.lightUsageUpperBound + 1, '-', c.coreUsageUpperBound, ' Logs Created')
                WHEN ulc.logCount <= c.powerUsageUpperBound THEN CONCAT(c.coreUsageUpperBound + 1, '-', c.powerUsageUpperBound, ' Logs Created')
                ELSE CONCAT(c.powerUsageUpperBound + 1, '+ Logs Created')
            END AS activityBucket,
            CASE
                WHEN ulc.logCount = 0 THEN 1
                WHEN ulc.logCount <= c.lightUsageUpperBound THEN 2
                WHEN ulc.logCount <= c.coreUsageUpperBound THEN 3
                WHEN ulc.logCount <= c.powerUsageUpperBound THEN 4
                ELSE 5
            END AS bucketOrder,
            COUNT(*) AS userCount
        FROM userLogCounts ulc
        CROSS JOIN configuration c
        GROUP BY activityBucket, bucketOrder
    ),
    totals AS (
        SELECT SUM(userCount) AS totalUsers FROM bucketed
    )
SELECT
    b.activityBucket AS '30-Day Log Activity (Active Users)',
    b.userCount AS 'Users',
    ROUND(b.userCount / NULLIF(t.totalUsers, 0) * 100, 2) AS 'Share of Active Users (%)'
FROM bucketed b
CROSS JOIN totals t
ORDER BY b.bucketOrder;



/*
 * FAMILY SIZE SNAPSHOT (CURRENT MEMBERSHIP)
 */
WITH
    activeFamilies AS (
        SELECT
            fm.familyId,
            COUNT(*) AS currentMemberCount
        FROM familyMembers fm
        GROUP BY fm.familyId
    ),
    distribution AS (
        SELECT
            af.currentMemberCount,
            COUNT(*) AS familyCount,
            SUM(af.currentMemberCount) AS memberCount
        FROM activeFamilies af
        GROUP BY af.currentMemberCount
    ),
    totals AS (
        SELECT
            SUM(familyCount) AS totalFamilies,
            SUM(memberCount) AS totalMembers
        FROM distribution
    )
SELECT
    d.currentMemberCount AS 'Current Family Size',
    d.familyCount AS 'Families',
    d.memberCount AS 'Members Across Families',
    ROUND(d.familyCount / NULLIF(t.totalFamilies, 0) * 100, 2) AS 'Share of Families (%)',
    ROUND(d.memberCount / NULLIF(t.totalMembers, 0) * 100, 2) AS 'Share of Members (%)'
FROM distribution d
CROSS JOIN totals t
ORDER BY d.currentMemberCount;



/*
 * FAMILY LIFETIME MEMBER DISTRIBUTION
 */
WITH
    combinedFamilyMembers AS (
        SELECT familyId, userId FROM familyMembers
        UNION ALL
        SELECT familyId, userId FROM previousFamilyMembers
    ),
    lifetimeCounts AS (
        SELECT
            cfm.familyId,
            COUNT(DISTINCT cfm.userId) AS lifetimeMemberCount
        FROM combinedFamilyMembers cfm
        GROUP BY cfm.familyId
    ),
    distribution AS (
        SELECT
            lc.lifetimeMemberCount,
            COUNT(*) AS familyCount
        FROM lifetimeCounts lc
        GROUP BY lc.lifetimeMemberCount
    ),
    totals AS (
        SELECT SUM(familyCount) AS totalFamilies FROM distribution
    )
SELECT
    d.lifetimeMemberCount AS 'Lifetime Members Per Family',
    d.familyCount AS 'Families',
    ROUND(d.familyCount / NULLIF(t.totalFamilies, 0) * 100, 2) AS 'Share of Families (%)'
FROM distribution d
CROSS JOIN totals t
ORDER BY d.lifetimeMemberCount;



/*
 * FAMILY FEATURE ADOPTION OVERVIEW
 */
WITH
    configuration AS (
        SELECT
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS thirtyDayWindowStart,
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 90 DAY) AS ninetyDayWindowStart
    ),
    adoptionFlags AS (
        SELECT
            'All Active Families' AS cohortLabel,
            f.familyId,
            CASE
                WHEN EXISTS (
                    SELECT 1
                    FROM dogs d
                    WHERE d.familyId = f.familyId
                        AND d.dogIsDeleted = 0
                ) THEN 1 ELSE 0
            END AS hasActiveDog,
            CASE
                WHEN EXISTS (
                    SELECT 1
                    FROM dogLogs dl
                    JOIN dogs d ON d.dogUUID = dl.dogUUID
                    WHERE d.familyId = f.familyId
                        AND dl.logIsDeleted = 0
                        AND dl.logCreated >= c.thirtyDayWindowStart
                ) THEN 1 ELSE 0
            END AS hasRecentLog,
            CASE
                WHEN EXISTS (
                    SELECT 1
                    FROM dogReminders dr
                    JOIN dogs d ON d.dogUUID = dr.dogUUID
                    WHERE d.familyId = f.familyId
                        AND dr.reminderIsDeleted = 0
                        AND dr.reminderIsEnabled = 1
                ) THEN 1 ELSE 0
            END AS hasEnabledReminder,
            CASE
                WHEN EXISTS (
                    SELECT 1
                    FROM dogTriggers dt
                    JOIN dogs d ON d.dogUUID = dt.dogUUID
                    WHERE d.familyId = f.familyId
                        AND dt.triggerIsDeleted = 0
                ) THEN 1 ELSE 0
            END AS hasActiveAutomation
        FROM families f
        CROSS JOIN configuration c
        UNION ALL
        SELECT
            'Families Created Last 90 Days' AS cohortLabel,
            f.familyId,
            CASE
                WHEN EXISTS (
                    SELECT 1
                    FROM dogs d
                    WHERE d.familyId = f.familyId
                        AND d.dogIsDeleted = 0
                ) THEN 1 ELSE 0
            END AS hasActiveDog,
            CASE
                WHEN EXISTS (
                    SELECT 1
                    FROM dogLogs dl
                    JOIN dogs d ON d.dogUUID = dl.dogUUID
                    WHERE d.familyId = f.familyId
                        AND dl.logIsDeleted = 0
                        AND dl.logCreated >= c.thirtyDayWindowStart
                ) THEN 1 ELSE 0
            END AS hasRecentLog,
            CASE
                WHEN EXISTS (
                    SELECT 1
                    FROM dogReminders dr
                    JOIN dogs d ON d.dogUUID = dr.dogUUID
                    WHERE d.familyId = f.familyId
                        AND dr.reminderIsDeleted = 0
                        AND dr.reminderIsEnabled = 1
                ) THEN 1 ELSE 0
            END AS hasEnabledReminder,
            CASE
                WHEN EXISTS (
                    SELECT 1
                    FROM dogTriggers dt
                    JOIN dogs d ON d.dogUUID = dt.dogUUID
                    WHERE d.familyId = f.familyId
                        AND dt.triggerIsDeleted = 0
                ) THEN 1 ELSE 0
            END AS hasActiveAutomation
        FROM families f
        CROSS JOIN configuration c
        WHERE f.familyAccountCreationDate >= c.ninetyDayWindowStart
    ),
    aggregated AS (
        SELECT
            af.cohortLabel,
            COUNT(*) AS familyCount,
            SUM(af.hasActiveDog) AS familiesWithActiveDog,
            SUM(af.hasRecentLog) AS familiesWithRecentLog,
            SUM(af.hasEnabledReminder) AS familiesWithEnabledReminder,
            SUM(af.hasActiveAutomation) AS familiesWithAutomation
        FROM adoptionFlags af
        GROUP BY af.cohortLabel
    )
SELECT
    a.cohortLabel AS 'Family Cohort',
    a.familyCount AS 'Families',
    a.familiesWithActiveDog AS 'Families With Active Dog',
    ROUND(a.familiesWithActiveDog / NULLIF(a.familyCount, 0) * 100, 2) AS 'Dog Adoption (%)',
    a.familiesWithRecentLog AS 'Families Logging Last 30d',
    ROUND(a.familiesWithRecentLog / NULLIF(a.familyCount, 0) * 100, 2) AS '30d Logging Adoption (%)',
    a.familiesWithEnabledReminder AS 'Families With Enabled Reminder',
    ROUND(a.familiesWithEnabledReminder / NULLIF(a.familyCount, 0) * 100, 2) AS 'Reminder Adoption (%)',
    a.familiesWithAutomation AS 'Families With Automation',
    ROUND(a.familiesWithAutomation / NULLIF(a.familyCount, 0) * 100, 2) AS 'Automation Adoption (%)'
FROM aggregated a
ORDER BY
    CASE a.cohortLabel
        WHEN 'All Active Families' THEN 1
        ELSE 2
    END;

