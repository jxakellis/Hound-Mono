/*
 * SIGN-UP VOLUME SUMMARY
 */
WITH windowConfiguration AS (
    SELECT
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 1 DAY) AS singleDayWindowStart,
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 7 DAY) AS sevenDayWindowStart,
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS thirtyDayWindowStart,
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 90 DAY) AS ninetyDayWindowStart,
        DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 365 DAY) AS threeHundredSixtyFiveDayWindowStart
)
SELECT
    COUNT(*) AS 'Total Users',
    SUM(CASE WHEN u.userAccountCreationDate >= wc.singleDayWindowStart THEN 1 ELSE 0 END) AS 'New Users Last 24 Hours',
    SUM(CASE WHEN u.userAccountCreationDate >= wc.sevenDayWindowStart THEN 1 ELSE 0 END) AS 'New Users Last 7 Days',
    SUM(CASE WHEN u.userAccountCreationDate >= wc.thirtyDayWindowStart THEN 1 ELSE 0 END) AS 'New Users Last 30 Days',
    SUM(CASE WHEN u.userAccountCreationDate >= wc.ninetyDayWindowStart THEN 1 ELSE 0 END) AS 'New Users Last 90 Days',
    SUM(CASE WHEN u.userAccountCreationDate >= wc.threeHundredSixtyFiveDayWindowStart THEN 1 ELSE 0 END) AS 'New Users Last 365 Days',
    ROUND(SUM(CASE WHEN u.userAccountCreationDate >= wc.sevenDayWindowStart THEN 1 ELSE 0 END) / 7, 2) AS 'Avg Daily Sign Ups (7 Day)',
    ROUND(SUM(CASE WHEN u.userAccountCreationDate >= wc.thirtyDayWindowStart THEN 1 ELSE 0 END) / 30, 2) AS 'Avg Daily Sign Ups (30 Day)',
    SUM(CASE WHEN u.userEmailVerified = 1 THEN 1 ELSE 0 END) AS 'Users With Verified Email',
    SUM(CASE WHEN u.userLatestRequestDate >= wc.thirtyDayWindowStart THEN 1 ELSE 0 END) AS 'Users Active Last 30 Days'
FROM users u
CROSS JOIN windowConfiguration wc;


/*
 * DAILY SIGN-UP TREND WITH ACTIVATION SIGNALS (LAST 60 DAYS)
 */
WITH RECURSIVE
    configuration AS (
        SELECT
            DATE_SUB(CURRENT_DATE, INTERVAL 59 DAY) AS trendWindowStart,
            14 AS activationWindowDays
    ),
    daySeries AS (
        SELECT 0 AS dayOffset
        UNION ALL
        SELECT dayOffset + 1
        FROM daySeries
        WHERE dayOffset < 59
    ),
    calendar AS (
        SELECT DATE_ADD(c.trendWindowStart, INTERVAL ds.dayOffset DAY) AS calendarDate
        FROM configuration c
        CROSS JOIN daySeries ds
    ),
    signUps AS (
        SELECT
            DATE(u.userAccountCreationDate) AS signUpDate,
            COUNT(*) AS totalSignUps,
            SUM(CASE WHEN u.userEmailVerified = 1 THEN 1 ELSE 0 END) AS verifiedSignUps
        FROM users u
        CROSS JOIN configuration c
        WHERE u.userAccountCreationDate >= c.trendWindowStart
        GROUP BY DATE(u.userAccountCreationDate)
    ),
    familyCreations AS (
        SELECT
            DATE(f.familyAccountCreationDate) AS familyCreatedDate,
            COUNT(*) AS familiesCreated
        FROM families f
        CROSS JOIN configuration c
        WHERE f.familyAccountCreationDate >= c.trendWindowStart
        GROUP BY DATE(f.familyAccountCreationDate)
    ),
    activationSignals AS (
        SELECT
            DATE(nu.userAccountCreationDate) AS signUpDate,
            SUM(CASE WHEN EXISTS (
                    SELECT 1
                    FROM dogs d
                    WHERE d.dogCreatedBy = nu.userId
                        AND d.dogIsDeleted = 0
                        AND d.dogCreated >= nu.userAccountCreationDate
                        AND d.dogCreated <= DATE_ADD(nu.userAccountCreationDate, INTERVAL c.activationWindowDays DAY)
                ) THEN 1 ELSE 0 END) AS usersAddingDog,
            SUM(CASE WHEN EXISTS (
                    SELECT 1
                    FROM dogLogs dl
                    WHERE dl.logCreatedBy = nu.userId
                        AND dl.logIsDeleted = 0
                        AND dl.logCreated >= nu.userAccountCreationDate
                        AND dl.logCreated <= DATE_ADD(nu.userAccountCreationDate, INTERVAL c.activationWindowDays DAY)
                ) THEN 1 ELSE 0 END) AS usersLoggingActivity,
            SUM(CASE WHEN EXISTS (
                    SELECT 1
                    FROM previousRequests pr
                    WHERE pr.requestUserId = nu.userId
                        AND pr.requestDate >= nu.userAccountCreationDate
                        AND pr.requestDate <= DATE_ADD(nu.userAccountCreationDate, INTERVAL c.activationWindowDays DAY)
                        AND pr.requestOriginalURL != '/watchdog'
                ) THEN 1 ELSE 0 END) AS usersMakingRequest
        FROM users nu
        CROSS JOIN configuration c
        WHERE nu.userAccountCreationDate >= c.trendWindowStart
        GROUP BY DATE(nu.userAccountCreationDate)
    )
SELECT
    cal.calendarDate AS 'Date',
    COALESCE(su.totalSignUps, 0) AS 'New Users',
    COALESCE(su.verifiedSignUps, 0) AS 'Verified Emails',
    COALESCE(fc.familiesCreated, 0) AS 'Families Created',
    COALESCE(act.usersAddingDog, 0) AS 'Users Adding Dog (14d)',
    COALESCE(act.usersLoggingActivity, 0) AS 'Users Logging Activity (14d)',
    COALESCE(act.usersMakingRequest, 0) AS 'Users Making API Request (14d)',
    ROUND(AVG(COALESCE(su.totalSignUps, 0)) OVER (ORDER BY cal.calendarDate ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 2) AS '7 Day Avg Sign Ups'
FROM calendar cal
LEFT JOIN signUps su ON su.signUpDate = cal.calendarDate
LEFT JOIN familyCreations fc ON fc.familyCreatedDate = cal.calendarDate
LEFT JOIN activationSignals act ON act.signUpDate = cal.calendarDate
ORDER BY cal.calendarDate;


/*
 * SIGN-UP METHOD DISTRIBUTION
 */
WITH
    windowConfiguration AS (
        SELECT DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS thirtyDayWindowStart
    ),
    classifiedUsers AS (
        SELECT
            u.userId,
            CASE
                WHEN u.appleSub IS NOT NULL AND u.googleSub IS NOT NULL THEN 'Linked Apple & Google'
                WHEN u.appleSub IS NOT NULL THEN 'Sign In with Apple'
                WHEN u.googleSub IS NOT NULL THEN 'Sign In with Google'
                ELSE 'Unknown'
            END AS signUpMethod,
            CASE WHEN u.userEmail IS NOT NULL THEN 1 ELSE 0 END AS providedEmail,
            CASE WHEN u.userEmailVerified = 1 THEN 1 ELSE 0 END AS verifiedEmail,
            CASE WHEN u.userAccountCreationDate >= wc.thirtyDayWindowStart THEN 1 ELSE 0 END AS isRecent
        FROM users u
        CROSS JOIN windowConfiguration wc
    ),
    totals AS (
        SELECT
            COUNT(*) AS totalUsers,
            SUM(isRecent) AS recentUsers
        FROM classifiedUsers
    )
SELECT
    cu.signUpMethod AS 'Sign Up Method',
    COUNT(*) AS 'Total Users',
    ROUND(COUNT(*) / NULLIF((SELECT totalUsers FROM totals), 0) * 100, 2) AS 'Share of Total Users (%)',
    SUM(cu.isRecent) AS 'New Users Last 30 Days',
    ROUND(SUM(cu.isRecent) / NULLIF((SELECT recentUsers FROM totals), 0) * 100, 2) AS 'Share of 30 Day Sign Ups (%)',
    ROUND(SUM(cu.providedEmail) / NULLIF(COUNT(*), 0) * 100, 2) AS 'Email Provided Rate (%)',
    ROUND(SUM(cu.verifiedEmail) / NULLIF(COUNT(*), 0) * 100, 2) AS 'Email Verification Rate (%)',
    ROUND(SUM(CASE WHEN cu.isRecent = 1 THEN cu.verifiedEmail ELSE 0 END) / NULLIF(SUM(cu.isRecent), 0) * 100, 2) AS '30 Day Verification Rate (%)'
FROM classifiedUsers cu
GROUP BY cu.signUpMethod
ORDER BY COUNT(*) DESC;


/*
 * NEW USER ACTIVATION FUNNEL (LAST 30 DAYS)
 */
WITH
    configuration AS (
        SELECT
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS signUpWindowStart,
            14 AS activationWindowDays
    ),
    newUsers AS (
        SELECT
            u.userId,
            u.userAccountCreationDate,
            u.userEmailVerified
        FROM users u
        CROSS JOIN configuration c
        WHERE u.userAccountCreationDate >= c.signUpWindowStart
    ),
    activationProgress AS (
        SELECT
            nu.userId,
            nu.userAccountCreationDate,
            nu.userEmailVerified,
            CASE WHEN EXISTS (
                SELECT 1
                FROM families f
                WHERE f.familyHeadUserId = nu.userId
                    AND f.familyAccountCreationDate >= nu.userAccountCreationDate
                    AND f.familyAccountCreationDate <= DATE_ADD(nu.userAccountCreationDate, INTERVAL c.activationWindowDays DAY)
            ) THEN 1 ELSE 0 END AS createdFamily,
            CASE WHEN EXISTS (
                SELECT 1
                FROM dogs d
                WHERE d.dogCreatedBy = nu.userId
                    AND d.dogIsDeleted = 0
                    AND d.dogCreated >= nu.userAccountCreationDate
                    AND d.dogCreated <= DATE_ADD(nu.userAccountCreationDate, INTERVAL c.activationWindowDays DAY)
            ) THEN 1 ELSE 0 END AS addedDog,
            CASE WHEN EXISTS (
                SELECT 1
                FROM dogLogs dl
                WHERE dl.logCreatedBy = nu.userId
                    AND dl.logIsDeleted = 0
                    AND dl.logCreated >= nu.userAccountCreationDate
                    AND dl.logCreated <= DATE_ADD(nu.userAccountCreationDate, INTERVAL c.activationWindowDays DAY)
            ) THEN 1 ELSE 0 END AS loggedActivity,
            CASE WHEN EXISTS (
                SELECT 1
                FROM previousRequests pr
                WHERE pr.requestUserId = nu.userId
                    AND pr.requestDate >= nu.userAccountCreationDate
                    AND pr.requestDate <= DATE_ADD(nu.userAccountCreationDate, INTERVAL c.activationWindowDays DAY)
                    AND pr.requestOriginalURL != '/watchdog'
            ) THEN 1 ELSE 0 END AS madeRequest
        FROM newUsers nu
        CROSS JOIN configuration c
    )
SELECT
    COUNT(*) AS 'New Users (30d)',
    SUM(CASE WHEN ap.userEmailVerified = 1 THEN 1 ELSE 0 END) AS 'Verified Email',
    ROUND(SUM(CASE WHEN ap.userEmailVerified = 1 THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0) * 100, 2) AS 'Email Verification Rate (%)',
    SUM(ap.createdFamily) AS 'Created Family (14d)',
    ROUND(SUM(ap.createdFamily) / NULLIF(COUNT(*), 0) * 100, 2) AS 'Family Conversion Rate (%)',
    SUM(ap.addedDog) AS 'Added Dog (14d)',
    ROUND(SUM(ap.addedDog) / NULLIF(SUM(ap.createdFamily), 0) * 100, 2) AS 'Dog Conversion From Family (%)',
    SUM(ap.loggedActivity) AS 'Logged Activity (14d)',
    ROUND(SUM(ap.loggedActivity) / NULLIF(SUM(ap.addedDog), 0) * 100, 2) AS 'Log Conversion From Dog (%)',
    SUM(ap.madeRequest) AS 'Made API Request (14d)',
    ROUND(SUM(ap.madeRequest) / NULLIF(COUNT(*), 0) * 100, 2) AS 'Request Conversion Rate (%)'
FROM activationProgress ap;


/*
 * TIME TO FIRST KEY ACTION (HOURS, LAST 90 DAYS OF SIGN UPS)
 */
WITH
    configuration AS (
        SELECT
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 90 DAY) AS signUpWindowStart,
            30 AS observationWindowDays
    ),
    newUsers AS (
        SELECT
            u.userId,
            u.userAccountCreationDate,
            c.observationWindowDays
        FROM users u
        CROSS JOIN configuration c
        WHERE u.userAccountCreationDate >= c.signUpWindowStart
    ),
    familyFirstActions AS (
        SELECT
            nu.userId,
            MIN(f.familyAccountCreationDate) AS firstFamilyCreated
        FROM newUsers nu
        LEFT JOIN families f
            ON f.familyHeadUserId = nu.userId
            AND f.familyAccountCreationDate >= nu.userAccountCreationDate
            AND f.familyAccountCreationDate <= DATE_ADD(nu.userAccountCreationDate, INTERVAL nu.observationWindowDays DAY)
        GROUP BY nu.userId
    ),
    firstDogActions AS (
        SELECT
            nu.userId,
            MIN(d.dogCreated) AS firstDogCreated
        FROM newUsers nu
        LEFT JOIN dogs d
            ON d.dogCreatedBy = nu.userId
            AND d.dogIsDeleted = 0
            AND d.dogCreated >= nu.userAccountCreationDate
            AND d.dogCreated <= DATE_ADD(nu.userAccountCreationDate, INTERVAL nu.observationWindowDays DAY)
        GROUP BY nu.userId
    ),
    firstLogActions AS (
        SELECT
            nu.userId,
            MIN(dl.logCreated) AS firstLogCreated
        FROM newUsers nu
        LEFT JOIN dogLogs dl
            ON dl.logCreatedBy = nu.userId
            AND dl.logIsDeleted = 0
            AND dl.logCreated >= nu.userAccountCreationDate
            AND dl.logCreated <= DATE_ADD(nu.userAccountCreationDate, INTERVAL nu.observationWindowDays DAY)
        GROUP BY nu.userId
    ),
    firstRequestActions AS (
        SELECT
            nu.userId,
            MIN(pr.requestDate) AS firstRequestDate
        FROM newUsers nu
        LEFT JOIN previousRequests pr
            ON pr.requestUserId = nu.userId
            AND pr.requestDate >= nu.userAccountCreationDate
            AND pr.requestDate <= DATE_ADD(nu.userAccountCreationDate, INTERVAL nu.observationWindowDays DAY)
            AND pr.requestOriginalURL != '/watchdog'
        GROUP BY nu.userId
    ),
    activationTimings AS (
        SELECT
            nu.userId,
            TIMESTAMPDIFF(HOUR, nu.userAccountCreationDate, ffa.firstFamilyCreated) AS hoursToFamily,
            TIMESTAMPDIFF(HOUR, nu.userAccountCreationDate, fda.firstDogCreated) AS hoursToDog,
            TIMESTAMPDIFF(HOUR, nu.userAccountCreationDate, fla.firstLogCreated) AS hoursToLog,
            TIMESTAMPDIFF(HOUR, nu.userAccountCreationDate, fra.firstRequestDate) AS hoursToRequest
        FROM newUsers nu
        LEFT JOIN familyFirstActions ffa ON ffa.userId = nu.userId
        LEFT JOIN firstDogActions fda ON fda.userId = nu.userId
        LEFT JOIN firstLogActions fla ON fla.userId = nu.userId
        LEFT JOIN firstRequestActions fra ON fra.userId = nu.userId
    )
SELECT
    COUNT(*) AS 'New Users (90d)',
    SUM(CASE WHEN hoursToFamily IS NOT NULL THEN 1 ELSE 0 END) AS 'Users Creating Family',
    ROUND(AVG(hoursToFamily), 2) AS 'Avg Hours to Family',
    ROUND(SUM(CASE WHEN hoursToFamily <= 24 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN hoursToFamily IS NOT NULL THEN 1 ELSE 0 END), 0) * 100, 2) AS 'Family Within 24h (%)',
    SUM(CASE WHEN hoursToDog IS NOT NULL THEN 1 ELSE 0 END) AS 'Users Adding Dog',
    ROUND(AVG(hoursToDog), 2) AS 'Avg Hours to First Dog',
    ROUND(SUM(CASE WHEN hoursToDog <= 24 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN hoursToDog IS NOT NULL THEN 1 ELSE 0 END), 0) * 100, 2) AS 'Dog Within 24h (%)',
    SUM(CASE WHEN hoursToLog IS NOT NULL THEN 1 ELSE 0 END) AS 'Users Logging Activity',
    ROUND(AVG(hoursToLog), 2) AS 'Avg Hours to First Dog Log',
    ROUND(SUM(CASE WHEN hoursToLog <= 24 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN hoursToLog IS NOT NULL THEN 1 ELSE 0 END), 0) * 100, 2) AS 'Dog Log Within 24h (%)',
    SUM(CASE WHEN hoursToRequest IS NOT NULL THEN 1 ELSE 0 END) AS 'Users Making API Request',
    ROUND(AVG(hoursToRequest), 2) AS 'Avg Hours to First Request',
    ROUND(SUM(CASE WHEN hoursToRequest <= 24 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN hoursToRequest IS NOT NULL THEN 1 ELSE 0 END), 0) * 100, 2) AS 'Request Within 24h (%)'
FROM activationTimings;
