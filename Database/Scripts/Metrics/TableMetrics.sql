/*
 * TABLE STORAGE OVERVIEW BY SCHEMA
 */
WITH
    filteredTables AS (
        SELECT
            t.TABLE_SCHEMA,
            t.TABLE_NAME,
            COALESCE(t.TABLE_ROWS, 0) AS tableRows,
            CAST(t.DATA_LENGTH AS UNSIGNED) AS dataLengthBytes,
            CAST(t.INDEX_LENGTH AS UNSIGNED) AS indexLengthBytes,
            CAST(t.DATA_FREE AS UNSIGNED) AS freeBytes
        FROM information_schema.TABLES t
        WHERE t.TABLE_SCHEMA LIKE '%Hound'
            AND t.TABLE_TYPE = 'BASE TABLE'
    )
SELECT
    ft.TABLE_SCHEMA AS 'Schema',
    COUNT(*) AS 'Table Count',
    SUM(ft.tableRows) AS 'Approx Row Count',
    ROUND(SUM(ft.dataLengthBytes) / 1024 / 1024, 2) AS 'Data Size (MB)',
    ROUND(SUM(ft.indexLengthBytes) / 1024 / 1024, 2) AS 'Index Size (MB)',
    ROUND(SUM(ft.freeBytes) / 1024 / 1024, 2) AS 'Free Space (MB)',
    ROUND(SUM(ft.dataLengthBytes + ft.indexLengthBytes) / 1024 / 1024, 2) AS 'Total Size (MB)'
FROM filteredTables ft
GROUP BY ft.TABLE_SCHEMA
ORDER BY SUM(ft.dataLengthBytes + ft.indexLengthBytes) DESC;


/*
 * TOP TABLES BY DISK FOOTPRINT (HIGHEST 15)
 */
WITH
    filteredTables AS (
        SELECT
            t.TABLE_SCHEMA,
            t.TABLE_NAME,
            COALESCE(t.TABLE_ROWS, 0) AS tableRows,
            CAST(t.DATA_LENGTH AS UNSIGNED) AS dataLengthBytes,
            CAST(t.INDEX_LENGTH AS UNSIGNED) AS indexLengthBytes,
            CAST(t.DATA_FREE AS UNSIGNED) AS freeBytes
        FROM information_schema.TABLES t
        WHERE t.TABLE_SCHEMA LIKE '%Hound'
            AND t.TABLE_TYPE = 'BASE TABLE'
    ),
    rankedTables AS (
        SELECT
            ft.TABLE_SCHEMA,
            ft.TABLE_NAME,
            ft.tableRows,
            ft.dataLengthBytes,
            ft.indexLengthBytes,
            ft.freeBytes,
            (ft.dataLengthBytes + ft.indexLengthBytes) AS totalBytes,
            ROW_NUMBER() OVER (ORDER BY (ft.dataLengthBytes + ft.indexLengthBytes) DESC) AS tableRank
        FROM filteredTables ft
    )
SELECT
    rt.tableRank AS '#',
    CONCAT(rt.TABLE_SCHEMA, '.', rt.TABLE_NAME) AS 'Table',
    rt.tableRows AS 'Approx Rows',
    ROUND(rt.dataLengthBytes / 1024 / 1024, 2) AS 'Data Size (MB)',
    ROUND(rt.indexLengthBytes / 1024 / 1024, 2) AS 'Index Size (MB)',
    ROUND(rt.totalBytes / 1024 / 1024, 2) AS 'Total Size (MB)',
    ROUND(rt.freeBytes / NULLIF(rt.totalBytes, 0) * 100, 2) AS 'Free Space (%)',
    ROUND(rt.totalBytes / NULLIF(rt.tableRows, 0) / 1024, 2) AS 'Avg Row Size (KB)'
FROM rankedTables rt
WHERE rt.tableRank <= 15
ORDER BY rt.tableRank;


/*
 * TABLES WITH HIGHEST FREE SPACE RATIO (HELPFUL FOR OPTIMIZATION TARGETS)
 */
WITH
    configuration AS (
        SELECT 25 AS minimumTotalSizeMB
    ),
    filteredTables AS (
        SELECT
            t.TABLE_SCHEMA,
            t.TABLE_NAME,
            CAST(t.DATA_LENGTH AS UNSIGNED) AS dataLengthBytes,
            CAST(t.INDEX_LENGTH AS UNSIGNED) AS indexLengthBytes,
            CAST(t.DATA_FREE AS UNSIGNED) AS freeBytes
        FROM information_schema.TABLES t
        WHERE t.TABLE_SCHEMA LIKE '%Hound'
            AND t.TABLE_TYPE = 'BASE TABLE'
    )
SELECT
    CONCAT(ft.TABLE_SCHEMA, '.', ft.TABLE_NAME) AS 'Table',
    ROUND((ft.dataLengthBytes + ft.indexLengthBytes) / 1024 / 1024, 2) AS 'Total Size (MB)',
    ROUND(ft.freeBytes / 1024 / 1024, 2) AS 'Free Space (MB)',
    ROUND(ft.freeBytes / NULLIF(ft.dataLengthBytes + ft.indexLengthBytes, 0) * 100, 2) AS 'Free Space (%)'
FROM filteredTables ft
CROSS JOIN configuration c
WHERE (ft.dataLengthBytes + ft.indexLengthBytes) / 1024 / 1024 >= c.minimumTotalSizeMB
    AND ft.freeBytes > 0
ORDER BY ft.freeBytes / NULLIF(ft.dataLengthBytes + ft.indexLengthBytes, 0) DESC,
         ft.dataLengthBytes + ft.indexLengthBytes DESC
LIMIT 20;


/*
 * AUTO-INCREMENT UTILIZATION (MONITOR FOR IDENTIFIER EXHAUSTION)
 */
WITH
    configuration AS (
        SELECT 50 AS warningThresholdPercent
    ),
    numericLimits AS (
        SELECT 'tinyint' AS dataType, 0 AS isUnsigned, 127 AS maxValue UNION ALL
        SELECT 'tinyint', 1, 255 UNION ALL
        SELECT 'smallint', 0, 32767 UNION ALL
        SELECT 'smallint', 1, 65535 UNION ALL
        SELECT 'mediumint', 0, 8388607 UNION ALL
        SELECT 'mediumint', 1, 16777215 UNION ALL
        SELECT 'int', 0, 2147483647 UNION ALL
        SELECT 'int', 1, 4294967295 UNION ALL
        SELECT 'bigint', 0, 9223372036854775807 UNION ALL
        SELECT 'bigint', 1, 18446744073709551615
    ),
    autoIncrementColumns AS (
        SELECT
            t.TABLE_SCHEMA,
            t.TABLE_NAME,
            c.COLUMN_NAME,
            t.AUTO_INCREMENT,
            c.DATA_TYPE,
            CASE WHEN c.COLUMN_TYPE LIKE '%unsigned%' THEN 1 ELSE 0 END AS isUnsigned
        FROM information_schema.TABLES t
        INNER JOIN information_schema.COLUMNS c
            ON t.TABLE_SCHEMA = c.TABLE_SCHEMA
            AND t.TABLE_NAME = c.TABLE_NAME
        WHERE t.TABLE_SCHEMA LIKE '%Hound'
            AND t.TABLE_TYPE = 'BASE TABLE'
            AND t.AUTO_INCREMENT IS NOT NULL
            AND c.EXTRA LIKE '%auto_increment%'
    )
SELECT
    CONCAT(aic.TABLE_SCHEMA, '.', aic.TABLE_NAME) AS 'Table',
    aic.COLUMN_NAME AS 'Column',
    aic.AUTO_INCREMENT AS 'Next Value',
    nl.maxValue AS 'Max Value',
    ROUND(aic.AUTO_INCREMENT / nl.maxValue * 100, 6) AS 'Percent Consumed (%)'
FROM autoIncrementColumns aic
INNER JOIN numericLimits nl
    ON nl.dataType = aic.DATA_TYPE
    AND nl.isUnsigned = aic.isUnsigned
CROSS JOIN configuration c
WHERE aic.AUTO_INCREMENT / nl.maxValue * 100 >= c.warningThresholdPercent
ORDER BY aic.AUTO_INCREMENT / nl.maxValue DESC;


/*
 * MONTHLY ROW CREATION TREND FOR HIGH-VOLUME TABLES (LAST 6 MONTHS INCLUDING CURRENT)
 */
WITH RECURSIVE
    configuration AS (
        SELECT
            DATE_SUB(CURRENT_DATE, INTERVAL DAYOFMONTH(CURRENT_DATE) - 1 DAY) AS currentMonthStart,
            5 AS trailingMonthCount
    ),
    monthSeries AS (
        SELECT
            DATE_SUB(c.currentMonthStart, INTERVAL c.trailingMonthCount MONTH) AS monthStart,
            0 AS step
        FROM configuration c

        UNION ALL

        SELECT
            DATE_ADD(ms.monthStart, INTERVAL 1 MONTH) AS monthStart,
            ms.step + 1 AS step
        FROM monthSeries ms
        INNER JOIN configuration c
            ON ms.step < c.trailingMonthCount
    ),
    previousRequestCounts AS (
        SELECT
            STR_TO_DATE(DATE_FORMAT(pr.requestDate, '%Y-%m-01'), '%Y-%m-%d') AS monthStart,
            COUNT(*) AS rowCount
        FROM previousRequests pr
        CROSS JOIN configuration c
        WHERE pr.requestDate >= DATE_SUB(c.currentMonthStart, INTERVAL c.trailingMonthCount MONTH)
        GROUP BY STR_TO_DATE(DATE_FORMAT(pr.requestDate, '%Y-%m-01'), '%Y-%m-%d')
    ),
    dogLogCounts AS (
        SELECT
            STR_TO_DATE(DATE_FORMAT(dl.logCreated, '%Y-%m-01'), '%Y-%m-%d') AS monthStart,
            COUNT(*) AS rowCount
        FROM dogLogs dl
        CROSS JOIN configuration c
        WHERE dl.logCreated >= DATE_SUB(c.currentMonthStart, INTERVAL c.trailingMonthCount MONTH)
            AND dl.logIsDeleted = 0
        GROUP BY STR_TO_DATE(DATE_FORMAT(dl.logCreated, '%Y-%m-01'), '%Y-%m-%d')
    ),
    transactionCounts AS (
        SELECT
            STR_TO_DATE(DATE_FORMAT(t.purchaseDate, '%Y-%m-01'), '%Y-%m-%d') AS monthStart,
            COUNT(*) AS rowCount
        FROM transactions t
        CROSS JOIN configuration c
        WHERE t.purchaseDate >= DATE_SUB(c.currentMonthStart, INTERVAL c.trailingMonthCount MONTH)
        GROUP BY STR_TO_DATE(DATE_FORMAT(t.purchaseDate, '%Y-%m-01'), '%Y-%m-%d')
    )
SELECT
    DATE_FORMAT(ms.monthStart, '%Y-%m') AS 'Month',
    'previousRequests' AS 'Table',
    COALESCE(prc.rowCount, 0) AS 'Rows Created'
FROM monthSeries ms
LEFT JOIN previousRequestCounts prc
    ON prc.monthStart = ms.monthStart

UNION ALL

SELECT
    DATE_FORMAT(ms.monthStart, '%Y-%m') AS 'Month',
    'dogLogs' AS 'Table',
    COALESCE(dlc.rowCount, 0) AS 'Rows Created'
FROM monthSeries ms
LEFT JOIN dogLogCounts dlc
    ON dlc.monthStart = ms.monthStart

UNION ALL

SELECT
    DATE_FORMAT(ms.monthStart, '%Y-%m') AS 'Month',
    'transactions' AS 'Table',
    COALESCE(tc.rowCount, 0) AS 'Rows Created'
FROM monthSeries ms
LEFT JOIN transactionCounts tc
    ON tc.monthStart = ms.monthStart
ORDER BY `Month`, `Table`;


/*
 * DOG LOG ACTION MIX (LAST 30 DAYS, EXCLUDES DELETED LOGS)
 */
WITH
    configuration AS (
        SELECT DATE_SUB(CURRENT_DATE, INTERVAL 29 DAY) AS windowStart
    ),
    recentLogs AS (
        SELECT
            dl.logActionTypeId,
            dl.logCustomActionName,
            dl.dogUUID,
            dl.logCreatedBy,
            dl.logIsDeleted
        FROM dogLogs dl
        INNER JOIN configuration c
            ON dl.logCreated >= c.windowStart
        WHERE dl.logIsDeleted = 0
    ),
    aggregatedLogs AS (
        SELECT
            CASE
                WHEN lat.allowsCustom = 1 AND dl.logCustomActionName <> '' THEN CONCAT(lat.readableValue, ': ', dl.logCustomActionName)
                ELSE lat.readableValue
            END AS actionLabel,
            COUNT(*) AS totalLogs,
            COUNT(DISTINCT dl.dogUUID) AS uniqueDogs,
            COUNT(DISTINCT dl.logCreatedBy) AS uniqueCreators
        FROM recentLogs dl
        INNER JOIN logActionType lat
            ON lat.logActionTypeId = dl.logActionTypeId
        GROUP BY CASE
            WHEN lat.allowsCustom = 1 AND dl.logCustomActionName <> '' THEN CONCAT(lat.readableValue, ': ', dl.logCustomActionName)
            ELSE lat.readableValue
        END
    ),
    totals AS (
        SELECT SUM(al.totalLogs) AS overallLogs
        FROM aggregatedLogs al
    )
SELECT
    al.actionLabel AS 'Action',
    al.totalLogs AS 'Total Logs',
    al.uniqueDogs AS 'Unique Dogs',
    al.uniqueCreators AS 'Unique Creators',
    ROUND(al.totalLogs / NULLIF(t.overallLogs, 0) * 100, 2) AS 'Share of Logs (%)'
FROM aggregatedLogs al
CROSS JOIN totals t
ORDER BY al.totalLogs DESC
LIMIT 25;


/*
 * REQUEST LATENCY DISTRIBUTION (LAST 30 DAYS, EXCLUDES WATCHDOG ENDPOINT)
 */
WITH
    configuration AS (
        SELECT DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS windowStart
    ),
    recentRequests AS (
        SELECT
            pr.requestDate,
            pr.responseDate,
            TIMESTAMPDIFF(MICROSECOND, pr.requestDate, pr.responseDate) / 1000 AS latencyMilliseconds,
            pr.responseStatus
        FROM previousRequests pr
        INNER JOIN configuration c
            ON pr.requestDate >= c.windowStart
        WHERE pr.requestOriginalURL != '/watchdog'
            AND pr.responseDate IS NOT NULL
            AND pr.responseStatus IS NOT NULL
    ),
    orderedLatencies AS (
        SELECT
            rr.latencyMilliseconds,
            rr.responseStatus,
            ROW_NUMBER() OVER (ORDER BY rr.latencyMilliseconds) AS rowNumber,
            COUNT(*) OVER () AS totalRows
        FROM recentRequests rr
    )
SELECT
    COUNT(*) AS 'Sample Size',
    ROUND(AVG(ol.latencyMilliseconds), 2) AS 'Average Latency (ms)',
    MAX(CASE WHEN ol.rowNumber = CEIL(ol.totalRows * 0.5) THEN ol.latencyMilliseconds END) AS 'Median Latency (ms)',
    MAX(CASE WHEN ol.rowNumber = CEIL(ol.totalRows * 0.95) THEN ol.latencyMilliseconds END) AS 'P95 Latency (ms)',
    MAX(ol.latencyMilliseconds) AS 'Max Latency (ms)',
    ROUND(SUM(CASE WHEN ol.responseStatus BETWEEN 200 AND 299 THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0) * 100, 2) AS 'Success Rate (%)'
FROM orderedLatencies ol;


/*
 * DAILY ACTIVE ENTITIES SNAPSHOT (USERS, FAMILIES, DOGS) - LAST 30 DAYS
 */
WITH RECURSIVE
    configuration AS (
        SELECT
            DATE_SUB(CURRENT_DATE, INTERVAL 29 DAY) AS windowStart,
            29 AS trailingDayCount
    ),
    calendar AS (
        SELECT
            c.windowStart AS calendarDate,
            0 AS step
        FROM configuration c

        UNION ALL

        SELECT
            DATE_ADD(cal.calendarDate, INTERVAL 1 DAY) AS calendarDate,
            cal.step + 1 AS step
        FROM calendar cal
        INNER JOIN configuration c
            ON cal.step < c.trailingDayCount
    )
SELECT
    DATE(cal.calendarDate) AS 'Date',
    (SELECT COUNT(DISTINCT pr.requestUserId)
     FROM previousRequests pr
     WHERE pr.requestDate >= cal.calendarDate
        AND pr.requestDate < DATE_ADD(cal.calendarDate, INTERVAL 1 DAY)
        AND pr.requestOriginalURL != '/watchdog') AS 'Active Users',
    (SELECT COUNT(DISTINCT pr.requestFamilyId)
     FROM previousRequests pr
     WHERE pr.requestDate >= cal.calendarDate
        AND pr.requestDate < DATE_ADD(cal.calendarDate, INTERVAL 1 DAY)
        AND pr.requestOriginalURL != '/watchdog') AS 'Active Families',
    (SELECT COUNT(DISTINCT dl.dogUUID)
     FROM dogLogs dl
     WHERE dl.logCreated >= cal.calendarDate
        AND dl.logCreated < DATE_ADD(cal.calendarDate, INTERVAL 1 DAY)
        AND dl.logIsDeleted = 0) AS 'Active Dogs'
FROM calendar cal
ORDER BY cal.calendarDate;