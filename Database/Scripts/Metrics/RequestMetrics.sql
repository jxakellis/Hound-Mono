/*
 * REQUEST VOLUME SUMMARY
 */
WITH
    windowConfiguration AS (
        SELECT
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 1 DAY) AS singleDayWindowStart,
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 7 DAY) AS sevenDayWindowStart,
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS thirtyDayWindowStart,
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 90 DAY) AS ninetyDayWindowStart,
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 365 DAY) AS threeHundredSixtyFiveDayWindowStart
    )
SELECT
    COUNT(*) AS 'Total Requests',
    SUM(CASE WHEN pr.requestDate >= wc.singleDayWindowStart THEN 1 ELSE 0 END) AS 'Requests Last 24 Hours',
    SUM(CASE WHEN pr.requestDate >= wc.sevenDayWindowStart THEN 1 ELSE 0 END) AS 'Requests Last 7 Days',
    SUM(CASE WHEN pr.requestDate >= wc.thirtyDayWindowStart THEN 1 ELSE 0 END) AS 'Requests Last 30 Days',
    SUM(CASE WHEN pr.requestDate >= wc.ninetyDayWindowStart THEN 1 ELSE 0 END) AS 'Requests Last 90 Days',
    SUM(CASE WHEN pr.requestDate >= wc.threeHundredSixtyFiveDayWindowStart THEN 1 ELSE 0 END) AS 'Requests Last 365 Days',
    COUNT(DISTINCT CASE WHEN pr.requestDate >= wc.thirtyDayWindowStart THEN pr.requestUserId END) AS 'Active Users Last 30 Days',
    COUNT(DISTINCT CASE WHEN pr.requestDate >= wc.thirtyDayWindowStart THEN pr.requestFamilyId END) AS 'Active Families Last 30 Days',
    ROUND(SUM(CASE WHEN pr.responseStatus BETWEEN 200 AND 299 THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0) * 100, 2) AS 'Overall Success Rate (%)',
    ROUND(SUM(CASE WHEN pr.responseStatus BETWEEN 400 AND 499 THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0) * 100, 2) AS 'Client Error Rate (%)',
    ROUND(SUM(CASE WHEN pr.responseStatus BETWEEN 500 AND 599 THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0) * 100, 2) AS 'Server Error Rate (%)',
    ROUND(AVG(pr.numberOfQueries), 2) AS 'Average Queries Per Request'
FROM previousRequests pr
CROSS JOIN windowConfiguration wc
WHERE pr.requestOriginalURL != '/watchdog';



/*
 * DAILY REQUEST TREND (LAST 30 DAYS)
 */
WITH
    windowConfiguration AS (
        SELECT DATE_SUB(CURRENT_DATE, INTERVAL 29 DAY) AS thirtyDayWindowStart
    ),
    recentRequests AS (
        SELECT
            pr.requestDate,
            pr.requestUserId,
            pr.requestFamilyId,
            pr.responseStatus,
            pr.numberOfQueries
        FROM previousRequests pr
        CROSS JOIN windowConfiguration wc
        WHERE pr.requestDate >= wc.thirtyDayWindowStart
            AND pr.requestOriginalURL != '/watchdog'
    )
SELECT
    DATE(rr.requestDate) AS 'Request Date',
    COUNT(*) AS 'Total Requests',
    COUNT(DISTINCT rr.requestUserId) AS 'Unique Users',
    COUNT(DISTINCT rr.requestFamilyId) AS 'Unique Families',
    ROUND(SUM(CASE WHEN rr.responseStatus BETWEEN 200 AND 299 THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0) * 100, 2) AS 'Success Rate (%)',
    ROUND(AVG(rr.numberOfQueries), 2) AS 'Avg Queries Per Request'
FROM recentRequests rr
GROUP BY DATE(rr.requestDate)
ORDER BY DATE(rr.requestDate);



/*
 * TOP API ENDPOINTS BY REQUEST COUNT (LAST 30 DAYS)
 */
WITH
    windowConfiguration AS (
        SELECT DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS thirtyDayWindowStart
    ),
    recentRequests AS (
        SELECT
            pr.requestMethod,
            pr.requestOriginalURL,
            pr.requestUserId,
            pr.requestFamilyId,
            pr.responseStatus,
            pr.numberOfQueries
        FROM previousRequests pr
        CROSS JOIN windowConfiguration wc
        WHERE pr.requestDate >= wc.thirtyDayWindowStart
            AND pr.requestOriginalURL != '/watchdog'
    ),
    endpointAggregates AS (
        SELECT
            rr.requestMethod,
            rr.requestOriginalURL,
            COUNT(*) AS totalRequests,
            SUM(CASE WHEN rr.responseStatus BETWEEN 200 AND 299 THEN 1 ELSE 0 END) AS successfulRequests,
            SUM(CASE WHEN rr.responseStatus BETWEEN 400 AND 499 THEN 1 ELSE 0 END) AS clientErrors,
            SUM(CASE WHEN rr.responseStatus BETWEEN 500 AND 599 THEN 1 ELSE 0 END) AS serverErrors,
            COUNT(DISTINCT rr.requestUserId) AS uniqueUsers,
            COUNT(DISTINCT rr.requestFamilyId) AS uniqueFamilies,
            ROUND(AVG(rr.numberOfQueries), 2) AS avgQueriesPerRequest,
            MAX(rr.numberOfQueries) AS peakQueriesPerRequest
        FROM recentRequests rr
        GROUP BY rr.requestMethod, rr.requestOriginalURL
    )
SELECT
    ea.requestMethod AS 'Method',
    ea.requestOriginalURL AS 'Endpoint',
    ea.totalRequests AS 'Total Requests',
    ea.uniqueUsers AS 'Unique Users',
    ea.uniqueFamilies AS 'Unique Families',
    ROUND(ea.successfulRequests / NULLIF(ea.totalRequests, 0) * 100, 2) AS 'Success Rate (%)',
    ROUND((ea.clientErrors + ea.serverErrors) / NULLIF(ea.totalRequests, 0) * 100, 2) AS 'Error Rate (%)',
    ea.clientErrors AS '4xx Count',
    ea.serverErrors AS '5xx Count',
    ea.avgQueriesPerRequest AS 'Avg Queries',
    ea.peakQueriesPerRequest AS 'Peak Queries',
    ROUND(ea.totalRequests / NULLIF(SUM(ea.totalRequests) OVER (), 0) * 100, 2) AS 'Share of Traffic (%)'
FROM endpointAggregates ea
ORDER BY ea.totalRequests DESC
LIMIT 20;



/*
 * ENDPOINTS WITH HIGHEST ERROR RATE (LAST 30 DAYS)
 */
WITH
    configuration AS (
        SELECT
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS thirtyDayWindowStart,
            25 AS minimumSampleSize
    ),
    recentRequests AS (
        SELECT
            pr.requestMethod,
            pr.requestOriginalURL,
            pr.responseStatus,
            pr.numberOfQueries
        FROM previousRequests pr
        CROSS JOIN configuration c
        WHERE pr.requestDate >= c.thirtyDayWindowStart
            AND pr.requestOriginalURL != '/watchdog'
    ),
    endpointAggregates AS (
        SELECT
            rr.requestMethod,
            rr.requestOriginalURL,
            COUNT(*) AS totalRequests,
            SUM(CASE WHEN rr.responseStatus BETWEEN 400 AND 499 THEN 1 ELSE 0 END) AS clientErrors,
            SUM(CASE WHEN rr.responseStatus BETWEEN 500 AND 599 THEN 1 ELSE 0 END) AS serverErrors,
            SUM(CASE WHEN rr.responseStatus BETWEEN 200 AND 299 THEN 1 ELSE 0 END) AS successfulRequests
        FROM recentRequests rr
        GROUP BY rr.requestMethod, rr.requestOriginalURL
    )
SELECT
    ea.requestMethod AS 'Method',
    ea.requestOriginalURL AS 'Endpoint',
    ea.totalRequests AS 'Total Requests',
    (ea.totalRequests - ea.successfulRequests) AS 'Total Errors',
    ea.clientErrors AS '4xx Count',
    ea.serverErrors AS '5xx Count',
    ROUND((ea.totalRequests - ea.successfulRequests) / NULLIF(ea.totalRequests, 0) * 100, 2) AS 'Error Rate (%)'
FROM endpointAggregates ea
CROSS JOIN configuration c
WHERE ea.totalRequests >= c.minimumSampleSize
    AND (ea.totalRequests - ea.successfulRequests) > 0
ORDER BY ROUND((ea.totalRequests - ea.successfulRequests) / NULLIF(ea.totalRequests, 0) * 100, 2) DESC, ea.totalRequests DESC
LIMIT 20;



/*
 * RESPONSE STATUS DISTRIBUTION (LAST 30 DAYS)
 */
WITH
    windowConfiguration AS (
        SELECT DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS thirtyDayWindowStart
    )
SELECT
    CASE
        WHEN pr.responseStatus BETWEEN 200 AND 299 THEN '2xx Success'
        WHEN pr.responseStatus BETWEEN 300 AND 399 THEN '3xx Redirect'
        WHEN pr.responseStatus BETWEEN 400 AND 499 THEN '4xx Client Error'
        WHEN pr.responseStatus BETWEEN 500 AND 599 THEN '5xx Server Error'
        ELSE 'Unknown Status'
    END AS 'Status Bucket',
    COUNT(*) AS 'Requests'
FROM previousRequests pr
CROSS JOIN windowConfiguration wc
WHERE pr.requestDate >= wc.thirtyDayWindowStart
    AND pr.requestOriginalURL != '/watchdog'
GROUP BY 1
ORDER BY COUNT(*) DESC;



/*
 * REQUEST LATENCY SUMMARY (LAST 30 DAYS)
 */
WITH
    windowConfiguration AS (
        SELECT DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS thirtyDayWindowStart
    ),
    recentDurations AS (
        SELECT
            TIMESTAMPDIFF(MICROSECOND, pr.requestDate, pr.responseDate) / 1000 AS responseTimeMilliseconds
        FROM previousRequests pr
        CROSS JOIN windowConfiguration wc
        WHERE pr.requestDate >= wc.thirtyDayWindowStart
            AND pr.requestOriginalURL != '/watchdog'
            AND pr.responseDate IS NOT NULL
    )
SELECT
    ROUND(AVG(rd.responseTimeMilliseconds), 2) AS 'Average Response Time (ms)',
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY rd.responseTimeMilliseconds) OVER (), 2) AS 'Median Response Time (ms)',
    ROUND(PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY rd.responseTimeMilliseconds) OVER (), 2) AS 'P90 Response Time (ms)',
    ROUND(PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY rd.responseTimeMilliseconds) OVER (), 2) AS 'P95 Response Time (ms)',
    ROUND(MAX(rd.responseTimeMilliseconds), 2) AS 'Max Response Time (ms)',
    COUNT(*) AS 'Measured Requests'
FROM recentDurations rd
LIMIT 1;



/*
 * REQUEST LATENCY DISTRIBUTION BUCKETS (LAST 30 DAYS)
 */
WITH
    windowConfiguration AS (
        SELECT DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS thirtyDayWindowStart
    ),
    recentDurations AS (
        SELECT
            TIMESTAMPDIFF(MICROSECOND, pr.requestDate, pr.responseDate) / 1000 AS responseTimeMilliseconds
        FROM previousRequests pr
        CROSS JOIN windowConfiguration wc
        WHERE pr.requestDate >= wc.thirtyDayWindowStart
            AND pr.requestOriginalURL != '/watchdog'
            AND pr.responseDate IS NOT NULL
    )
SELECT
    SUM(CASE WHEN rd.responseTimeMilliseconds < 100 THEN 1 ELSE 0 END) AS 'Under 100ms',
    SUM(CASE WHEN rd.responseTimeMilliseconds BETWEEN 100 AND 249 THEN 1 ELSE 0 END) AS '100ms - 249ms',
    SUM(CASE WHEN rd.responseTimeMilliseconds BETWEEN 250 AND 499 THEN 1 ELSE 0 END) AS '250ms - 499ms',
    SUM(CASE WHEN rd.responseTimeMilliseconds BETWEEN 500 AND 999 THEN 1 ELSE 0 END) AS '500ms - 999ms',
    SUM(CASE WHEN rd.responseTimeMilliseconds >= 1000 THEN 1 ELSE 0 END) AS '1s+',
    COUNT(*) AS 'Measured Requests'
FROM recentDurations rd;



/*
 * REQUESTS BY APP VERSION (LAST 60 DAYS)
 */
WITH
    windowConfiguration AS (
        SELECT DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 60 DAY) AS sixtyDayWindowStart
    )
SELECT
    COALESCE(NULLIF(pr.requestAppVersion, ''), 'Unknown') AS 'App Version',
    COUNT(*) AS 'Requests',
    COUNT(DISTINCT pr.requestUserId) AS 'Unique Users',
    ROUND(SUM(CASE WHEN pr.responseStatus BETWEEN 200 AND 299 THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0) * 100, 2) AS 'Success Rate (%)'
FROM previousRequests pr
CROSS JOIN windowConfiguration wc
WHERE pr.requestDate >= wc.sixtyDayWindowStart
    AND pr.requestOriginalURL != '/watchdog'
GROUP BY 1
ORDER BY 2 DESC;



/*
 * TOP REQUESTING USERS (LAST 30 DAYS)
 */
WITH
    windowConfiguration AS (
        SELECT DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS thirtyDayWindowStart
    ),
    recentRequests AS (
        SELECT
            pr.requestUserId,
            pr.requestFamilyId,
            pr.responseStatus,
            pr.numberOfQueries
        FROM previousRequests pr
        CROSS JOIN windowConfiguration wc
        WHERE pr.requestDate >= wc.thirtyDayWindowStart
            AND pr.requestOriginalURL != '/watchdog'
            AND pr.requestUserId IS NOT NULL
    )
SELECT
    rr.requestUserId AS 'User Id',
    COALESCE(u.userFirstName, 'Unknown') AS 'First Name',
    COUNT(*) AS 'Total Requests',
    COUNT(DISTINCT rr.requestFamilyId) AS 'Families Accessed',
    ROUND(SUM(CASE WHEN rr.responseStatus BETWEEN 200 AND 299 THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0) * 100, 2) AS 'Success Rate (%)',
    ROUND(AVG(rr.numberOfQueries), 2) AS 'Avg Queries Per Request'
FROM recentRequests rr
LEFT JOIN users u ON rr.requestUserId = u.userId
GROUP BY rr.requestUserId, u.userFirstName
ORDER BY COUNT(*) DESC
LIMIT 20;



/*
 * REQUEST HOTSPOTS BY FAMILY (LAST 30 DAYS)
 */
WITH
    windowConfiguration AS (
        SELECT DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS thirtyDayWindowStart
    ),
    recentRequests AS (
        SELECT
            pr.requestFamilyId,
            pr.responseStatus,
            pr.numberOfQueries
        FROM previousRequests pr
        CROSS JOIN windowConfiguration wc
        WHERE pr.requestDate >= wc.thirtyDayWindowStart
            AND pr.requestOriginalURL != '/watchdog'
            AND pr.requestFamilyId IS NOT NULL
    )
SELECT
    rr.requestFamilyId AS 'Family Id',
    COUNT(*) AS 'Total Requests',
    ROUND(SUM(CASE WHEN rr.responseStatus BETWEEN 200 AND 299 THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0) * 100, 2) AS 'Success Rate (%)',
    ROUND(AVG(rr.numberOfQueries), 2) AS 'Avg Queries Per Request'
FROM recentRequests rr
GROUP BY rr.requestFamilyId
ORDER BY COUNT(*) DESC
LIMIT 20;



/*
 * HIGH QUERY COUNT REQUESTS (LAST 30 DAYS)
 */
WITH
    configuration AS (
        SELECT
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS thirtyDayWindowStart,
            50 AS highQueryThreshold
    ),
    recentRequests AS (
        SELECT
            pr.requestDate,
            pr.requestMethod,
            pr.requestOriginalURL,
            pr.requestUserId,
            pr.requestFamilyId,
            pr.numberOfQueries
        FROM previousRequests pr
        CROSS JOIN configuration c
        WHERE pr.requestDate >= c.thirtyDayWindowStart
            AND pr.requestOriginalURL != '/watchdog'
            AND pr.numberOfQueries IS NOT NULL
            AND pr.numberOfQueries >= c.highQueryThreshold
    )
SELECT
    rr.requestDate AS 'Request Date',
    rr.requestMethod AS 'Method',
    rr.requestOriginalURL AS 'Endpoint',
    rr.requestUserId AS 'User Id',
    rr.requestFamilyId AS 'Family Id',
    rr.numberOfQueries AS 'Number Of Queries'
FROM recentRequests rr
ORDER BY rr.numberOfQueries DESC, rr.requestDate DESC
LIMIT 50;



/*
 * DOG LOG CREATION SUMMARY (LAST 30 DAYS)
 */
WITH
    windowConfiguration AS (
        SELECT DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS thirtyDayWindowStart
    )
SELECT
    COUNT(*) AS 'Logs Created',
    COUNT(DISTINCT dl.dogUUID) AS 'Dogs With Logs',
    COUNT(DISTINCT dl.logCreatedBy) AS 'Users Creating Logs',
    SUM(CASE WHEN dl.logCreatedByReminderUUID IS NOT NULL THEN 1 ELSE 0 END) AS 'Logs From Reminders',
    ROUND(SUM(CASE WHEN dl.logCreatedByReminderUUID IS NOT NULL THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0) * 100, 2) AS 'Logs From Reminders (%)',
    ROUND(AVG(dl.logNumberOfLogUnits), 2) AS 'Avg Quantity Logged'
FROM dogLogs dl
CROSS JOIN windowConfiguration wc
WHERE dl.logCreated >= wc.thirtyDayWindowStart
    AND dl.logIsDeleted = 0;



/*
 * DOG LOGS BY ACTION TYPE (LAST 30 DAYS)
 */
WITH
    windowConfiguration AS (
        SELECT DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS thirtyDayWindowStart
    ),
    recentLogs AS (
        SELECT
            dl.logUUID,
            dl.dogUUID,
            dl.logCreatedBy,
            dl.logCreated,
            dl.logActionTypeId,
            dl.logCustomActionName,
            dl.logCreatedByReminderUUID,
            dl.logNumberOfLogUnits
        FROM dogLogs dl
        CROSS JOIN windowConfiguration wc
        WHERE dl.logCreated >= wc.thirtyDayWindowStart
            AND dl.logIsDeleted = 0
    )
SELECT
    COALESCE(NULLIF(rl.logCustomActionName, ''), lat.readableValue) AS 'Action Name',
    COUNT(*) AS 'Logs Created',
    COUNT(DISTINCT rl.dogUUID) AS 'Dogs Logged',
    COUNT(DISTINCT rl.logCreatedBy) AS 'Contributing Users',
    ROUND(SUM(CASE WHEN rl.logCreatedByReminderUUID IS NOT NULL THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0) * 100, 2) AS 'From Reminders (%)',
    ROUND(AVG(rl.logNumberOfLogUnits), 2) AS 'Avg Quantity'
FROM recentLogs rl
LEFT JOIN logActionType lat ON rl.logActionTypeId = lat.logActionTypeId
GROUP BY COALESCE(NULLIF(rl.logCustomActionName, ''), lat.readableValue)
ORDER BY COUNT(*) DESC
LIMIT 20;



/*
 * DOG LOG LIKE ENGAGEMENT (LAST 30 DAYS)
 */
WITH
    windowConfiguration AS (
        SELECT DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS thirtyDayWindowStart
    ),
    recentLogs AS (
        SELECT
            dl.logUUID,
            dl.dogUUID
        FROM dogLogs dl
        CROSS JOIN windowConfiguration wc
        WHERE dl.logCreated >= wc.thirtyDayWindowStart
            AND dl.logIsDeleted = 0
    ),
    logLikes AS (
        SELECT
            dll.logUUID,
            dll.userId
        FROM dogLogLike dll
        JOIN recentLogs rl ON dll.logUUID = rl.logUUID
    )
SELECT
    (SELECT COUNT(*) FROM recentLogs) AS 'Logs Created',
    (SELECT COUNT(DISTINCT rl.dogUUID) FROM recentLogs rl) AS 'Dogs Logged',
    (SELECT COUNT(*) FROM logLikes) AS 'Total Likes',
    (SELECT COUNT(DISTINCT ll.logUUID) FROM logLikes ll) AS 'Liked Logs',
    (SELECT COUNT(DISTINCT ll.userId) FROM logLikes ll) AS 'Users Liking Logs',
    ROUND((SELECT COUNT(DISTINCT ll.logUUID) FROM logLikes ll) / NULLIF((SELECT COUNT(*) FROM recentLogs), 0) * 100, 2) AS 'Logs Liked (%)'
;



/*
 * REMINDER-DRIVEN LOG COMPLETION (LAST 30 DAYS)
 */
WITH
    windowConfiguration AS (
        SELECT DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS thirtyDayWindowStart
    ),
    reminderLogs AS (
        SELECT
            dl.logUUID,
            dl.dogUUID,
            dl.logCreatedBy,
            dl.logCreatedByReminderUUID
        FROM dogLogs dl
        CROSS JOIN windowConfiguration wc
        WHERE dl.logCreated >= wc.thirtyDayWindowStart
            AND dl.logIsDeleted = 0
            AND dl.logCreatedByReminderUUID IS NOT NULL
    ),
    reminderRecipients AS (
        SELECT
            drr.reminderUUID,
            COUNT(DISTINCT drr.userId) AS recipientCount
        FROM dogReminderRecipient drr
        GROUP BY drr.reminderUUID
    )
SELECT
    COUNT(*) AS 'Reminder Triggered Logs',
    COUNT(DISTINCT rl.dogUUID) AS 'Dogs Covered',
    COUNT(DISTINCT rl.logCreatedBy) AS 'Users Completing Reminders',
    ROUND(AVG(rr.recipientCount), 2) AS 'Avg Recipients Notified'
FROM reminderLogs rl
LEFT JOIN reminderRecipients rr ON rl.logCreatedByReminderUUID = rr.reminderUUID;
