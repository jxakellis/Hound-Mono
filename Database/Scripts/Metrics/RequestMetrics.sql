/*
 * API REQUEST PERFORMANCE OVERVIEW
 */
WITH reportingConstants AS (
    SELECT
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 1 DAY) AS lookback_1d,
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 7 DAY) AS lookback_7d,
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS lookback_30d,
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 90 DAY) AS lookback_90d,
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 365 DAY) AS lookback_365d,
        '/watchdog' AS heartbeatEndpoint,
        100.0 AS percentageMultiplier,
        1000.0 AS microsecondsPerMillisecond
),
requestUniverse AS (
    SELECT
        pr.requestDate,
        pr.requestUserId,
        pr.requestFamilyId,
        pr.responseStatus,
        pr.numberOfQueries,
        pr.responseDate
    FROM previousRequests pr
    CROSS JOIN reportingConstants rc
    WHERE pr.requestOriginalURL <> rc.heartbeatEndpoint
)
SELECT
    COUNT(*) AS 'Total Requests',
    SUM(CASE WHEN ru.requestDate >= rc.lookback_1d THEN 1 ELSE 0 END) AS 'Requests Last 24 Hours',
    SUM(CASE WHEN ru.requestDate >= rc.lookback_7d THEN 1 ELSE 0 END) AS 'Requests Last 7 Days',
    SUM(CASE WHEN ru.requestDate >= rc.lookback_30d THEN 1 ELSE 0 END) AS 'Requests Last 30 Days',
    SUM(CASE WHEN ru.requestDate >= rc.lookback_90d THEN 1 ELSE 0 END) AS 'Requests Last 90 Days',
    SUM(CASE WHEN ru.requestDate >= rc.lookback_365d THEN 1 ELSE 0 END) AS 'Requests Last 365 Days',
    COUNT(DISTINCT CASE WHEN ru.requestDate >= rc.lookback_30d THEN ru.requestUserId END) AS 'Active Users (30d)',
    COUNT(DISTINCT CASE WHEN ru.requestDate >= rc.lookback_30d THEN ru.requestFamilyId END) AS 'Active Families (30d)',
    ROUND(SUM(CASE WHEN ru.responseStatus BETWEEN 200 AND 299 THEN 1 ELSE 0 END) * rc.percentageMultiplier / NULLIF(COUNT(*), 0), 2) AS 'Success Rate (%)',
    ROUND(SUM(CASE WHEN ru.responseStatus BETWEEN 400 AND 499 THEN 1 ELSE 0 END) * rc.percentageMultiplier / NULLIF(COUNT(*), 0), 2) AS 'Client Error Rate (%)',
    ROUND(SUM(CASE WHEN ru.responseStatus BETWEEN 500 AND 599 THEN 1 ELSE 0 END) * rc.percentageMultiplier / NULLIF(COUNT(*), 0), 2) AS 'Server Error Rate (%)',
    ROUND(SUM(CASE WHEN ru.requestUserId IS NULL THEN 1 ELSE 0 END) * rc.percentageMultiplier / NULLIF(COUNT(*), 0), 2) AS 'Unauthenticated Requests (%)',
    ROUND(SUM(CASE WHEN ru.requestFamilyId IS NULL THEN 1 ELSE 0 END) * rc.percentageMultiplier / NULLIF(COUNT(*), 0), 2) AS 'Requests Without Family (%)',
    ROUND(AVG(CASE WHEN ru.responseDate IS NOT NULL THEN TIMESTAMPDIFF(MICROSECOND, ru.requestDate, ru.responseDate) / rc.microsecondsPerMillisecond END), 2) AS 'Avg Response Time (ms)',
    ROUND(SUM(CASE WHEN ru.responseDate IS NULL THEN 1 ELSE 0 END) * rc.percentageMultiplier / NULLIF(COUNT(*), 0), 2) AS 'Missing Response (%)',
    ROUND(AVG(COALESCE(ru.numberOfQueries, 0)), 2) AS 'Avg Queries Per Request'
FROM requestUniverse ru
CROSS JOIN reportingConstants rc;



/*
 * DAILY REQUEST TREND (LAST 45 DAYS)
 */
WITH reportingConstants AS (
    SELECT
        DATE_SUB(CURRENT_DATE, INTERVAL 44 DAY) AS windowStartDate,
        '/watchdog' AS heartbeatEndpoint,
        100.0 AS percentageMultiplier,
        1000.0 AS microsecondsPerMillisecond
),
recentRequests AS (
    SELECT
        pr.requestDate,
        DATE(pr.requestDate) AS requestDay,
        pr.requestUserId,
        pr.requestFamilyId,
        pr.responseStatus,
        pr.responseDate,
        pr.numberOfQueries
    FROM previousRequests pr
    CROSS JOIN reportingConstants rc
    WHERE pr.requestDate >= rc.windowStartDate
        AND pr.requestOriginalURL <> rc.heartbeatEndpoint
),
recentUsers AS (
    SELECT DISTINCT rr.requestUserId
    FROM recentRequests rr
    WHERE rr.requestUserId IS NOT NULL
),
firstUserRequests AS (
    SELECT
        pr.requestUserId,
        DATE(MIN(pr.requestDate)) AS firstRequestDate
    FROM previousRequests pr
    JOIN recentUsers ru ON pr.requestUserId = ru.requestUserId
    CROSS JOIN reportingConstants rc
    WHERE pr.requestOriginalURL <> rc.heartbeatEndpoint
    GROUP BY pr.requestUserId
),
recentFamilies AS (
    SELECT DISTINCT rr.requestFamilyId
    FROM recentRequests rr
    WHERE rr.requestFamilyId IS NOT NULL
),
firstFamilyRequests AS (
    SELECT
        pr.requestFamilyId,
        DATE(MIN(pr.requestDate)) AS firstRequestDate
    FROM previousRequests pr
    JOIN recentFamilies rf ON pr.requestFamilyId = rf.requestFamilyId
    CROSS JOIN reportingConstants rc
    WHERE pr.requestOriginalURL <> rc.heartbeatEndpoint
    GROUP BY pr.requestFamilyId
)
SELECT
    rr.requestDay AS 'Request Date',
    COUNT(*) AS 'Total Requests',
    COUNT(DISTINCT rr.requestUserId) AS 'Unique Users',
    COUNT(DISTINCT rr.requestFamilyId) AS 'Unique Families',
    SUM(CASE WHEN rr.requestUserId IS NOT NULL AND fur.firstRequestDate = rr.requestDay THEN 1 ELSE 0 END) AS 'New User Requests',
    SUM(CASE WHEN rr.requestFamilyId IS NOT NULL AND ffr.firstRequestDate = rr.requestDay THEN 1 ELSE 0 END) AS 'New Family Requests',
    ROUND(SUM(CASE WHEN rr.responseStatus BETWEEN 200 AND 299 THEN 1 ELSE 0 END) * rc.percentageMultiplier / NULLIF(COUNT(*), 0), 2) AS 'Success Rate (%)',
    ROUND(SUM(CASE WHEN rr.responseStatus BETWEEN 400 AND 599 THEN 1 ELSE 0 END) * rc.percentageMultiplier / NULLIF(COUNT(*), 0), 2) AS 'Error Rate (%)',
    ROUND(AVG(CASE WHEN rr.responseDate IS NOT NULL THEN TIMESTAMPDIFF(MICROSECOND, rr.requestDate, rr.responseDate) / rc.microsecondsPerMillisecond END), 2) AS 'Avg Response Time (ms)',
    ROUND(AVG(COALESCE(rr.numberOfQueries, 0)), 2) AS 'Avg Queries Per Request'
FROM recentRequests rr
CROSS JOIN reportingConstants rc
LEFT JOIN firstUserRequests fur ON rr.requestUserId = fur.requestUserId
LEFT JOIN firstFamilyRequests ffr ON rr.requestFamilyId = ffr.requestFamilyId
GROUP BY rr.requestDay
ORDER BY rr.requestDay;



/*
 * HOURLY REQUEST DISTRIBUTION (LAST 14 DAYS)
 */
WITH reportingConstants AS (
    SELECT
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 14 DAY) AS windowStart,
        '/watchdog' AS heartbeatEndpoint,
        100.0 AS percentageMultiplier
),
recentRequests AS (
    SELECT
        pr.requestDate,
        pr.requestUserId,
        pr.responseStatus
    FROM previousRequests pr
    CROSS JOIN reportingConstants rc
    WHERE pr.requestDate >= rc.windowStart
        AND pr.requestOriginalURL <> rc.heartbeatEndpoint
),
windowTotals AS (
    SELECT COUNT(*) AS totalRequests
    FROM recentRequests
)
SELECT
    LPAD(HOUR(rr.requestDate), 2, '0') AS 'Hour (UTC)',
    COUNT(*) AS 'Requests',
    COUNT(DISTINCT rr.requestUserId) AS 'Unique Users',
    ROUND(SUM(CASE WHEN rr.responseStatus BETWEEN 200 AND 299 THEN 1 ELSE 0 END) * rc.percentageMultiplier / NULLIF(COUNT(*), 0), 2) AS 'Success Rate (%)',
    ROUND(COUNT(*) * rc.percentageMultiplier / NULLIF(wt.totalRequests, 0), 2) AS 'Share Of Window (%)'
FROM recentRequests rr
CROSS JOIN reportingConstants rc
CROSS JOIN windowTotals wt
GROUP BY HOUR(rr.requestDate)
ORDER BY HOUR(rr.requestDate);



/*
 * REQUEST METHOD PERFORMANCE (LAST 30 DAYS)
 */
WITH reportingConstants AS (
    SELECT
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS windowStart,
        '/watchdog' AS heartbeatEndpoint,
        100.0 AS percentageMultiplier,
        1000.0 AS microsecondsPerMillisecond
),
recentRequests AS (
    SELECT
        pr.requestMethod,
        pr.requestDate,
        pr.responseStatus,
        pr.responseDate,
        pr.numberOfQueries
    FROM previousRequests pr
    CROSS JOIN reportingConstants rc
    WHERE pr.requestDate >= rc.windowStart
        AND pr.requestOriginalURL <> rc.heartbeatEndpoint
)
SELECT
    rr.requestMethod AS 'Method',
    COUNT(*) AS 'Requests',
    ROUND(SUM(CASE WHEN rr.responseStatus BETWEEN 200 AND 299 THEN 1 ELSE 0 END) * rc.percentageMultiplier / NULLIF(COUNT(*), 0), 2) AS 'Success Rate (%)',
    ROUND(SUM(CASE WHEN rr.responseStatus BETWEEN 400 AND 499 THEN 1 ELSE 0 END) * rc.percentageMultiplier / NULLIF(COUNT(*), 0), 2) AS 'Client Error Rate (%)',
    ROUND(SUM(CASE WHEN rr.responseStatus BETWEEN 500 AND 599 THEN 1 ELSE 0 END) * rc.percentageMultiplier / NULLIF(COUNT(*), 0), 2) AS 'Server Error Rate (%)',
    ROUND(AVG(CASE WHEN rr.responseDate IS NOT NULL THEN TIMESTAMPDIFF(MICROSECOND, rr.requestDate, rr.responseDate) / rc.microsecondsPerMillisecond END), 2) AS 'Avg Response Time (ms)',
    ROUND(AVG(COALESCE(rr.numberOfQueries, 0)), 2) AS 'Avg Queries Per Request'
FROM recentRequests rr
CROSS JOIN reportingConstants rc
GROUP BY rr.requestMethod
ORDER BY COUNT(*) DESC;



/*
 * TOP API ENDPOINTS BY REQUEST COUNT (LAST 30 DAYS)
 */
WITH reportingConstants AS (
    SELECT
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS windowStart,
        '/watchdog' AS heartbeatEndpoint,
        25 AS minimumRequests,
        20 AS maxRows,
        100.0 AS percentageMultiplier,
        1000.0 AS microsecondsPerMillisecond
),
recentRequests AS (
    SELECT
        pr.requestMethod,
        SUBSTRING_INDEX(pr.requestOriginalURL, '?', 1) AS requestPath,
        pr.requestUserId,
        pr.requestFamilyId,
        pr.responseStatus,
        pr.numberOfQueries,
        pr.requestDate,
        pr.responseDate
    FROM previousRequests pr
    CROSS JOIN reportingConstants rc
    WHERE pr.requestDate >= rc.windowStart
        AND pr.requestOriginalURL <> rc.heartbeatEndpoint
),
windowTotals AS (
    SELECT COUNT(*) AS totalRequests
    FROM recentRequests
),
endpointAggregates AS (
    SELECT
        rr.requestMethod,
        rr.requestPath,
        COUNT(*) AS totalRequests,
        COUNT(DISTINCT rr.requestUserId) AS uniqueUsers,
        COUNT(DISTINCT rr.requestFamilyId) AS uniqueFamilies,
        SUM(CASE WHEN rr.responseStatus BETWEEN 200 AND 299 THEN 1 ELSE 0 END) AS successfulRequests,
        SUM(CASE WHEN rr.responseStatus BETWEEN 400 AND 499 THEN 1 ELSE 0 END) AS clientErrors,
        SUM(CASE WHEN rr.responseStatus BETWEEN 500 AND 599 THEN 1 ELSE 0 END) AS serverErrors,
        ROUND(AVG(CASE WHEN rr.responseDate IS NOT NULL THEN TIMESTAMPDIFF(MICROSECOND, rr.requestDate, rr.responseDate) / rc.microsecondsPerMillisecond END), 2) AS avgResponseMs,
        ROUND(AVG(COALESCE(rr.numberOfQueries, 0)), 2) AS avgQueries
    FROM recentRequests rr
    CROSS JOIN reportingConstants rc
    GROUP BY
        rr.requestMethod,
        rr.requestPath
    HAVING COUNT(*) >= rc.minimumRequests
),
endpointLatency AS (
    SELECT
        latency.requestMethod,
        latency.requestPath,
        ROUND(
            MAX(
                CASE
                    WHEN latency.rowNumber = CEIL(latency.totalCount * 0.95)
                    THEN latency.responseTimeMs
                    ELSE NULL
                END
            ),
            2
        ) AS p95ResponseMs
    FROM (
        SELECT
            ordered.requestMethod,
            ordered.requestPath,
            ordered.responseTimeMs,
            ROW_NUMBER() OVER (
                PARTITION BY ordered.requestMethod, ordered.requestPath
                ORDER BY ordered.responseTimeMs
            ) AS rowNumber,
            COUNT(*) OVER (
                PARTITION BY ordered.requestMethod, ordered.requestPath
            ) AS totalCount
        FROM (
            SELECT
                rr.requestMethod,
                rr.requestPath,
                TIMESTAMPDIFF(
                    MICROSECOND,
                    rr.requestDate,
                    rr.responseDate
                ) / rc.microsecondsPerMillisecond AS responseTimeMs
            FROM recentRequests rr
            INNER JOIN endpointAggregates ea
                ON rr.requestMethod = ea.requestMethod
                AND rr.requestPath = ea.requestPath
            CROSS JOIN reportingConstants rc
            WHERE rr.responseDate IS NOT NULL
        ) ordered
    ) latency
    GROUP BY
        latency.requestMethod,
        latency.requestPath
),
endpointMetrics AS (
    SELECT
        ea.requestMethod,
        ea.requestPath,
        ea.totalRequests,
        ea.uniqueUsers,
        ea.uniqueFamilies,
        ea.successfulRequests,
        ea.clientErrors,
        ea.serverErrors,
        ea.avgResponseMs,
        ea.avgQueries,
        el.p95ResponseMs
    FROM endpointAggregates ea
    LEFT JOIN endpointLatency el
        ON ea.requestMethod = el.requestMethod
        AND ea.requestPath = el.requestPath
)
SELECT
    ranked.requestMethod AS 'Method',
    ranked.requestPath AS 'Endpoint',
    ranked.totalRequests AS 'Requests',
    ranked.uniqueUsers AS 'Unique Users',
    ranked.uniqueFamilies AS 'Unique Families',
    ranked.successRatePct AS 'Success Rate (%)',
    ranked.errorRatePct AS 'Error Rate (%)',
    ranked.clientErrors AS '4xx Count',
    ranked.serverErrors AS '5xx Count',
    ranked.avgResponseMs AS 'Avg Response (ms)',
    ranked.p95ResponseMs AS 'P95 Response (ms)',
    ranked.avgQueries AS 'Avg Queries',
    ranked.shareOfWindowPct AS 'Share Of Window (%)'
FROM (
    SELECT
        em.requestMethod,
        em.requestPath,
        em.totalRequests,
        em.uniqueUsers,
        em.uniqueFamilies,
        em.successfulRequests,
        em.clientErrors,
        em.serverErrors,
        em.avgResponseMs,
        em.p95ResponseMs,
        em.avgQueries,
        ROUND(em.successfulRequests * rc.percentageMultiplier / NULLIF(em.totalRequests, 0), 2) AS successRatePct,
        ROUND((em.clientErrors + em.serverErrors) * rc.percentageMultiplier / NULLIF(em.totalRequests, 0), 2) AS errorRatePct,
        ROUND(em.totalRequests * rc.percentageMultiplier / NULLIF(wt.totalRequests, 0), 2) AS shareOfWindowPct,
        ROW_NUMBER() OVER (ORDER BY em.totalRequests DESC) AS rowNumber,
        rc.maxRows
    FROM endpointMetrics em
    CROSS JOIN reportingConstants rc
    CROSS JOIN windowTotals wt
) ranked
WHERE ranked.rowNumber <= ranked.maxRows
ORDER BY ranked.totalRequests DESC;



/*
 * ENDPOINT ERROR AND LATENCY HOTSPOTS (LAST 30 DAYS)
 */
WITH reportingConstants AS (
    SELECT
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS windowStart,
        '/watchdog' AS heartbeatEndpoint,
        50 AS minimumRequests,
        5.0 AS errorRateAlertThreshold,
        750.0 AS latencyAlertThresholdMs,
        100.0 AS percentageMultiplier,
        1000.0 AS microsecondsPerMillisecond
),
recentRequests AS (
    SELECT
        pr.requestMethod,
        SUBSTRING_INDEX(pr.requestOriginalURL, '?', 1) AS requestPath,
        pr.responseStatus,
        pr.requestDate,
        pr.responseDate
    FROM previousRequests pr
    CROSS JOIN reportingConstants rc
    WHERE pr.requestDate >= rc.windowStart
        AND pr.requestOriginalURL <> rc.heartbeatEndpoint
),
endpointAggregates AS (
    SELECT
        rr.requestMethod,
        rr.requestPath,
        COUNT(*) AS totalRequests,
        SUM(CASE WHEN rr.responseStatus BETWEEN 200 AND 299 THEN 1 ELSE 0 END) AS successfulRequests,
        SUM(CASE WHEN rr.responseStatus BETWEEN 400 AND 499 THEN 1 ELSE 0 END) AS clientErrors,
        SUM(CASE WHEN rr.responseStatus BETWEEN 500 AND 599 THEN 1 ELSE 0 END) AS serverErrors,
        ROUND(AVG(CASE WHEN rr.responseDate IS NOT NULL THEN TIMESTAMPDIFF(MICROSECOND, rr.requestDate, rr.responseDate) / rc.microsecondsPerMillisecond END), 2) AS avgResponseMs
    FROM recentRequests rr
    CROSS JOIN reportingConstants rc
    GROUP BY
        rr.requestMethod,
        rr.requestPath
    HAVING COUNT(*) >= rc.minimumRequests
)
SELECT
    ea.requestMethod AS 'Method',
    ea.requestPath AS 'Endpoint',
    ea.totalRequests AS 'Requests',
    ROUND((ea.clientErrors + ea.serverErrors) * rc.percentageMultiplier / NULLIF(ea.totalRequests, 0), 2) AS 'Error Rate (%)',
    ea.clientErrors AS '4xx Count',
    ea.serverErrors AS '5xx Count',
    ea.avgResponseMs AS 'Avg Response (ms)'
FROM endpointAggregates ea
CROSS JOIN reportingConstants rc
WHERE
    (
        ROUND((ea.clientErrors + ea.serverErrors) * rc.percentageMultiplier / NULLIF(ea.totalRequests, 0), 2) >= rc.errorRateAlertThreshold
        OR ea.avgResponseMs >= rc.latencyAlertThresholdMs
    )
ORDER BY
    ROUND((ea.clientErrors + ea.serverErrors) * rc.percentageMultiplier / NULLIF(ea.totalRequests, 0), 2) DESC,
    ea.avgResponseMs DESC
LIMIT 20;


/*
 * REQUESTS AROUND NON-200 STATUSES
 */
WITH reportingConstants AS (
    SELECT
        '/watchdog' AS heartbeatEndpoint,
        5 AS contextWindow,
        200 AS successStatus,
        404 AS invalidPathStatus
),
flaggedRequests AS (
    SELECT
        pr.requestId
    FROM previousRequests pr
    CROSS JOIN reportingConstants rc
    WHERE pr.requestOriginalURL <> rc.heartbeatEndpoint
        AND (
            pr.responseStatus IS NULL
            OR pr.responseStatus <> rc.successStatus
        )
        AND (
            pr.responseStatus IS NULL
            OR pr.responseStatus <> rc.invalidPathStatus
        )
),
contextRequests AS (
    SELECT
        ctx.requestId,
        ctx.requestDate,
        ctx.requestMethod,
        ctx.requestOriginalURL,
        ctx.requestUserId,
        ctx.requestFamilyId,
        ctx.responseStatus,
        ctx.responseDate,
        ctx.numberOfQueries,
        CASE WHEN ctx.requestId = fr.requestId THEN 1 ELSE 0 END AS isFlagged
    FROM flaggedRequests fr
    CROSS JOIN reportingConstants rc
    JOIN previousRequests ctx
        ON ctx.requestId BETWEEN fr.requestId - rc.contextWindow AND fr.requestId + rc.contextWindow
    WHERE ctx.requestOriginalURL <> rc.heartbeatEndpoint
),
rankedContext AS (
    SELECT
        cr.requestId,
        cr.requestDate,
        cr.requestMethod,
        cr.requestOriginalURL,
        cr.requestUserId,
        cr.requestFamilyId,
        cr.responseStatus,
        cr.responseDate,
        cr.numberOfQueries,
        cr.isFlagged,
        ROW_NUMBER() OVER (
            PARTITION BY cr.requestId
            ORDER BY cr.isFlagged DESC, cr.requestDate DESC, cr.requestId DESC
        ) AS dedupeRank
    FROM contextRequests cr
)
SELECT
    ROW_NUMBER() OVER (ORDER BY rcx.requestDate DESC, rcx.requestId DESC) AS 'Sequence #',
    rcx.requestDate AS 'Request Date',
    rcx.requestMethod AS 'Method',
    rcx.requestOriginalURL AS 'Endpoint',
    rcx.requestUserId AS 'User',
    rcx.requestFamilyId AS 'Family',
    rcx.responseStatus AS 'Status',
    rcx.responseDate AS 'Response Date',
    rcx.numberOfQueries AS 'Queries',
    CASE WHEN rcx.isFlagged = 1 THEN 'Flagged' ELSE 'Context' END AS 'Entry Type'
FROM rankedContext rcx
WHERE rcx.dedupeRank = 1
ORDER BY rcx.requestDate DESC, rcx.requestId DESC;



/*
 * RESPONSE STATUS DISTRIBUTION (LAST 30 DAYS)
 */
WITH reportingConstants AS (
    SELECT
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS windowStart,
        '/watchdog' AS heartbeatEndpoint,
        100.0 AS percentageMultiplier
),
recentRequests AS (
    SELECT
        pr.responseStatus
    FROM previousRequests pr
    CROSS JOIN reportingConstants rc
    WHERE pr.requestDate >= rc.windowStart
        AND pr.requestOriginalURL <> rc.heartbeatEndpoint
),
windowTotals AS (
    SELECT COUNT(*) AS totalRequests
    FROM recentRequests
)
SELECT
    CASE
        WHEN rr.responseStatus BETWEEN 200 AND 299 THEN '2xx Success'
        WHEN rr.responseStatus BETWEEN 300 AND 399 THEN '3xx Redirect'
        WHEN rr.responseStatus BETWEEN 400 AND 499 THEN '4xx Client Error'
        WHEN rr.responseStatus BETWEEN 500 AND 599 THEN '5xx Server Error'
        ELSE 'Unknown Status'
    END AS 'Status Bucket',
    COUNT(*) AS 'Requests',
    ROUND(COUNT(*) * rc.percentageMultiplier / NULLIF(wt.totalRequests, 0), 2) AS 'Share Of Window (%)'
FROM recentRequests rr
CROSS JOIN reportingConstants rc
CROSS JOIN windowTotals wt
GROUP BY 1
ORDER BY COUNT(*) DESC;



/*
 * RESPONSE LATENCY SUMMARY (LAST 30 DAYS)
 */
WITH reportingConstants AS (
    SELECT
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS windowStart,
        '/watchdog' AS heartbeatEndpoint,
        1000.0 AS microsecondsPerMillisecond
),
recentDurations AS (
    SELECT
        TIMESTAMPDIFF(MICROSECOND, pr.requestDate, pr.responseDate) / rc.microsecondsPerMillisecond AS responseTimeMs
    FROM previousRequests pr
    CROSS JOIN reportingConstants rc
    WHERE pr.requestDate >= rc.windowStart
        AND pr.requestOriginalURL <> rc.heartbeatEndpoint
        AND pr.responseDate IS NOT NULL
),
orderedDurations AS (
    SELECT
        rd.responseTimeMs,
        ROW_NUMBER() OVER (ORDER BY rd.responseTimeMs) AS rowNumber,
        COUNT(*) OVER () AS totalCount
    FROM recentDurations rd
)
SELECT
    ROUND(AVG(od.responseTimeMs), 2) AS 'Average Response (ms)',
    ROUND(MAX(CASE WHEN od.rowNumber = CEIL(od.totalCount * 0.5) THEN od.responseTimeMs END), 2) AS 'Median Response (ms)',
    ROUND(MAX(CASE WHEN od.rowNumber = CEIL(od.totalCount * 0.9) THEN od.responseTimeMs END), 2) AS 'P90 Response (ms)',
    ROUND(MAX(CASE WHEN od.rowNumber = CEIL(od.totalCount * 0.95) THEN od.responseTimeMs END), 2) AS 'P95 Response (ms)',
    ROUND(MAX(CASE WHEN od.rowNumber = CEIL(od.totalCount * 0.99) THEN od.responseTimeMs END), 2) AS 'P99 Response (ms)',
    ROUND(MAX(od.responseTimeMs), 2) AS 'Max Response (ms)',
    COUNT(*) AS 'Measured Requests'
FROM orderedDurations od
LIMIT 1;



/*
 * RESPONSE LATENCY BUCKETS (LAST 30 DAYS)
 */
WITH reportingConstants AS (
    SELECT
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS windowStart,
        '/watchdog' AS heartbeatEndpoint,
        1000.0 AS microsecondsPerMillisecond,
        150.0 AS fastThresholdMs,
        300.0 AS steadyThresholdMs,
        600.0 AS slowThresholdMs,
        1000.0 AS timeoutThresholdMs
),
recentDurations AS (
    SELECT
        TIMESTAMPDIFF(MICROSECOND, pr.requestDate, pr.responseDate) / rc.microsecondsPerMillisecond AS responseTimeMs
    FROM previousRequests pr
    CROSS JOIN reportingConstants rc
    WHERE pr.requestDate >= rc.windowStart
        AND pr.requestOriginalURL <> rc.heartbeatEndpoint
        AND pr.responseDate IS NOT NULL
)
SELECT
    SUM(CASE WHEN rd.responseTimeMs < rc.fastThresholdMs THEN 1 ELSE 0 END) AS 'Under 150ms',
    SUM(CASE WHEN rd.responseTimeMs >= rc.fastThresholdMs AND rd.responseTimeMs < rc.steadyThresholdMs THEN 1 ELSE 0 END) AS '150ms - 299ms',
    SUM(CASE WHEN rd.responseTimeMs >= rc.steadyThresholdMs AND rd.responseTimeMs < rc.slowThresholdMs THEN 1 ELSE 0 END) AS '300ms - 599ms',
    SUM(CASE WHEN rd.responseTimeMs >= rc.slowThresholdMs AND rd.responseTimeMs < rc.timeoutThresholdMs THEN 1 ELSE 0 END) AS '600ms - 999ms',
    SUM(CASE WHEN rd.responseTimeMs >= rc.timeoutThresholdMs THEN 1 ELSE 0 END) AS '1s+',
    COUNT(*) AS 'Measured Requests'
FROM recentDurations rd
CROSS JOIN reportingConstants rc;



/*
 * REQUESTS BY APP VERSION (LAST 60 DAYS)
 */
WITH reportingConstants AS (
    SELECT
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 60 DAY) AS windowStart,
        '/watchdog' AS heartbeatEndpoint,
        100.0 AS percentageMultiplier
),
recentRequests AS (
    SELECT
        COALESCE(NULLIF(pr.requestAppVersion, ''), 'Unknown') AS appVersion,
        pr.requestUserId,
        pr.requestFamilyId,
        pr.responseStatus
    FROM previousRequests pr
    CROSS JOIN reportingConstants rc
    WHERE pr.requestDate >= rc.windowStart
        AND pr.requestOriginalURL <> rc.heartbeatEndpoint
),
windowTotals AS (
    SELECT COUNT(*) AS totalRequests
    FROM recentRequests
)
SELECT
    rr.appVersion AS 'App Version',
    COUNT(*) AS 'Requests',
    COUNT(DISTINCT rr.requestUserId) AS 'Unique Users',
    COUNT(DISTINCT rr.requestFamilyId) AS 'Unique Families',
    ROUND(SUM(CASE WHEN rr.responseStatus BETWEEN 200 AND 299 THEN 1 ELSE 0 END) * rc.percentageMultiplier / NULLIF(COUNT(*), 0), 2) AS 'Success Rate (%)',
    ROUND((COUNT(*) * rc.percentageMultiplier) / NULLIF(wt.totalRequests, 0), 2) AS 'Share Of Window (%)'
FROM recentRequests rr
CROSS JOIN reportingConstants rc
CROSS JOIN windowTotals wt
GROUP BY rr.appVersion
ORDER BY COUNT(*) DESC;



/*
 * REQUESTS BY FAMILY TENURE (LAST 30 DAYS)
 */
WITH reportingConstants AS (
    SELECT
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS windowStart,
        '/watchdog' AS heartbeatEndpoint,
        7 AS newFamilyMaxDays,
        30 AS rampFamilyMaxDays,
        90 AS establishedFamilyMaxDays,
        100.0 AS percentageMultiplier
),
recentFamilyRequests AS (
    SELECT
        pr.requestFamilyId,
        pr.requestUserId,
        pr.responseStatus,
        pr.requestDate
    FROM previousRequests pr
    CROSS JOIN reportingConstants rc
    WHERE pr.requestDate >= rc.windowStart
        AND pr.requestOriginalURL <> rc.heartbeatEndpoint
        AND pr.requestFamilyId IS NOT NULL
),
familyTenure AS (
    SELECT
        rfr.requestFamilyId,
        rfr.requestUserId,
        rfr.responseStatus,
        CASE
            WHEN DATEDIFF(rfr.requestDate, f.familyAccountCreationDate) <= rc.newFamilyMaxDays THEN 'New (0-7 Days)'
            WHEN DATEDIFF(rfr.requestDate, f.familyAccountCreationDate) <= rc.rampFamilyMaxDays THEN 'Early (8-30 Days)'
            WHEN DATEDIFF(rfr.requestDate, f.familyAccountCreationDate) <= rc.establishedFamilyMaxDays THEN 'Growth (31-90 Days)'
            ELSE 'Long-Term (90+ Days)'
        END AS tenureBucket
    FROM recentFamilyRequests rfr
    JOIN families f ON rfr.requestFamilyId = f.familyId
    CROSS JOIN reportingConstants rc
)
SELECT
    ft.tenureBucket AS 'Family Tenure',
    COUNT(*) AS 'Requests',
    COUNT(DISTINCT ft.requestFamilyId) AS 'Unique Families',
    COUNT(DISTINCT ft.requestUserId) AS 'Unique Users',
    ROUND(SUM(CASE WHEN ft.responseStatus BETWEEN 200 AND 299 THEN 1 ELSE 0 END) * rc.percentageMultiplier / NULLIF(COUNT(*), 0), 2) AS 'Success Rate (%)'
FROM familyTenure ft
CROSS JOIN reportingConstants rc
GROUP BY ft.tenureBucket
ORDER BY FIELD(
    ft.tenureBucket,
    'New (0-7 Days)',
    'Early (8-30 Days)',
    'Growth (31-90 Days)',
    'Long-Term (90+ Days)'
);



/*
 * ERROR STATUS SPOTLIGHT (LAST 30 DAYS)
 */
WITH reportingConstants AS (
    SELECT
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS windowStart,
        '/watchdog' AS heartbeatEndpoint,
        100.0 AS percentageMultiplier
),
monitoredStatusCodes AS (
    SELECT 401 AS statusCode UNION ALL
    SELECT 403 UNION ALL
    SELECT 404 UNION ALL
    SELECT 409 UNION ALL
    SELECT 422 UNION ALL
    SELECT 429 UNION ALL
    SELECT 500 UNION ALL
    SELECT 502 UNION ALL
    SELECT 503
),
recentRequests AS (
    SELECT
        pr.responseStatus
    FROM previousRequests pr
    CROSS JOIN reportingConstants rc
    WHERE pr.requestDate >= rc.windowStart
        AND pr.requestOriginalURL <> rc.heartbeatEndpoint
        AND pr.responseStatus IN (SELECT statusCode FROM monitoredStatusCodes)
),
windowTotals AS (
    SELECT COUNT(*) AS totalRequests
    FROM recentRequests
)
SELECT
    rr.responseStatus AS 'Status Code',
    COUNT(*) AS 'Requests',
    ROUND(COUNT(*) * rc.percentageMultiplier / NULLIF(wt.totalRequests, 0), 2) AS 'Share Among Monitored (%)'
FROM recentRequests rr
CROSS JOIN reportingConstants rc
CROSS JOIN windowTotals wt
GROUP BY rr.responseStatus
ORDER BY COUNT(*) DESC;



/*
 * HIGH QUERY COUNT REQUESTS (LAST 30 DAYS)
 */
WITH reportingConstants AS (
    SELECT
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS windowStart,
        '/watchdog' AS heartbeatEndpoint,
        40 AS highQueryThreshold,
        1000.0 AS microsecondsPerMillisecond
),
recentRequests AS (
    SELECT
        pr.requestDate,
        pr.requestMethod,
        SUBSTRING_INDEX(pr.requestOriginalURL, '?', 1) AS requestPath,
        pr.requestUserId,
        pr.requestFamilyId,
        pr.numberOfQueries,
        pr.responseStatus,
        pr.responseDate
    FROM previousRequests pr
    CROSS JOIN reportingConstants rc
    WHERE pr.requestDate >= rc.windowStart
        AND pr.requestOriginalURL <> rc.heartbeatEndpoint
        AND pr.numberOfQueries IS NOT NULL
        AND pr.numberOfQueries >= rc.highQueryThreshold
)
SELECT
    rr.requestDate AS 'Request Timestamp',
    rr.requestMethod AS 'Method',
    rr.requestPath AS 'Endpoint',
    rr.requestUserId AS 'User Id',
    rr.requestFamilyId AS 'Family Id',
    rr.numberOfQueries AS 'Query Count',
    rr.responseStatus AS 'Response Status',
    ROUND(CASE WHEN rr.responseDate IS NOT NULL THEN TIMESTAMPDIFF(MICROSECOND, rr.requestDate, rr.responseDate) / rc.microsecondsPerMillisecond END, 2) AS 'Response Time (ms)'
FROM recentRequests rr
CROSS JOIN reportingConstants rc
ORDER BY rr.numberOfQueries DESC, rr.requestDate DESC
LIMIT 50;



/*
 * UNAUTHENTICATED REQUESTS BY ENDPOINT (LAST 30 DAYS)
 */
WITH reportingConstants AS (
    SELECT
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS windowStart,
        '/watchdog' AS heartbeatEndpoint,
        10 AS minimumRequests,
        100.0 AS percentageMultiplier
),
recentRequests AS (
    SELECT
        SUBSTRING_INDEX(pr.requestOriginalURL, '?', 1) AS requestPath,
        pr.responseStatus
    FROM previousRequests pr
    CROSS JOIN reportingConstants rc
    WHERE pr.requestDate >= rc.windowStart
        AND pr.requestOriginalURL <> rc.heartbeatEndpoint
        AND pr.requestUserId IS NULL
),
windowTotals AS (
    SELECT COUNT(*) AS totalRequests
    FROM recentRequests
)
SELECT
    rr.requestPath AS 'Endpoint',
    COUNT(*) AS 'Requests',
    ROUND(SUM(CASE WHEN rr.responseStatus BETWEEN 200 AND 299 THEN 1 ELSE 0 END) * rc.percentageMultiplier / NULLIF(COUNT(*), 0), 2) AS 'Success Rate (%)',
    ROUND(COUNT(*) * rc.percentageMultiplier / NULLIF(wt.totalRequests, 0), 2) AS 'Share Of Unauthenticated (%)'
FROM recentRequests rr
CROSS JOIN reportingConstants rc
CROSS JOIN windowTotals wt
GROUP BY rr.requestPath
HAVING COUNT(*) >= rc.minimumRequests
ORDER BY COUNT(*) DESC
LIMIT 20;

