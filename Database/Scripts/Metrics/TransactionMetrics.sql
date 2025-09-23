/*
 * SUBSCRIPTION SNAPSHOT
 */
WITH
    configuration AS (
        SELECT
            'Production' AS targetEnvironment,
            CURRENT_TIMESTAMP AS currentTimestamp,
            DATE_ADD(CURRENT_TIMESTAMP, INTERVAL 7 DAY) AS expiringSoonThreshold,
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS thirtyDayLookbackStart
    ),
    rankedTransactions AS (
        SELECT
            t.transactionId,
            t.webOrderLineItemId,
            t.originalTransactionId,
            t.productId,
            t.autoRenewProductId,
            t.autoRenewStatus,
            t.expiresDate,
            t.purchaseDate,
            t.numberOfFamilyMembers,
            t.transactionReason,
            tl.familyId,
            tl.userId,
            ROW_NUMBER() OVER (
                PARTITION BY t.webOrderLineItemId
                ORDER BY t.expiresDate DESC, t.transactionId DESC
            ) AS subscriptionRank
        FROM transactions t
        CROSS JOIN configuration c
        LEFT JOIN transactionLinks tl ON tl.transactionId = t.transactionId
        WHERE t.environment = c.targetEnvironment
            AND t.revocationReason IS NULL
    ),
    latestSubscriptionTransactions AS (
        SELECT
            rt.transactionId,
            rt.webOrderLineItemId,
            rt.originalTransactionId,
            rt.productId,
            rt.autoRenewProductId,
            rt.autoRenewStatus,
            rt.expiresDate,
            rt.purchaseDate,
            rt.numberOfFamilyMembers,
            rt.transactionReason,
            rt.familyId,
            rt.userId
        FROM rankedTransactions rt
        WHERE rt.subscriptionRank = 1
    )
SELECT
    COUNT(*) AS 'Tracked Subscriptions',
    SUM(CASE WHEN lst.expiresDate >= c.currentTimestamp THEN 1 ELSE 0 END) AS 'Active Subscriptions',
    SUM(CASE WHEN lst.expiresDate >= c.currentTimestamp AND lst.autoRenewStatus = 1 THEN 1 ELSE 0 END) AS 'Active Renewing',
    SUM(CASE WHEN lst.expiresDate >= c.currentTimestamp AND lst.autoRenewStatus = 0 THEN 1 ELSE 0 END) AS 'Active Not Renewing',
    SUM(CASE WHEN lst.expiresDate BETWEEN c.currentTimestamp AND c.expiringSoonThreshold THEN 1 ELSE 0 END) AS 'Expiring Within 7 Days',
    SUM(CASE WHEN lst.expiresDate < c.currentTimestamp AND lst.expiresDate >= c.thirtyDayLookbackStart THEN 1 ELSE 0 END) AS 'Expired Last 30 Days',
    SUM(CASE WHEN lst.expiresDate < c.thirtyDayLookbackStart THEN 1 ELSE 0 END) AS 'Expired More Than 30 Days Ago',
    COUNT(DISTINCT lst.familyId) AS 'Families With Subscription',
    SUM(CASE WHEN lst.familyId IS NULL THEN 1 ELSE 0 END) AS 'Unlinked Transactions'
FROM latestSubscriptionTransactions lst
CROSS JOIN configuration c;



/*
 * ACTIVE PLAN MIX AND UTILIZATION
 */
WITH
    configuration AS (
        SELECT
            'Production' AS targetEnvironment,
            CURRENT_TIMESTAMP AS currentTimestamp
    ),
    productConfiguration AS (
        SELECT 'com.jonathanxakellis.hound.twofamilymemberstwodogs.monthly' AS productId, '2 Members / 2 Dogs Monthly' AS productLabel, 2 AS includedFamilyMembers, 2 AS includedDogs, 2.99 AS monthlyPrice
        UNION ALL SELECT 'com.jonathanxakellis.hound.fourfamilymembersfourdogs.monthly', '4 Members / 4 Dogs Monthly', 4, 4, 4.90
        UNION ALL SELECT 'com.jonathanxakellis.hound.sixfamilymemberssixdogs.monthly', '6 Members / 6 Dogs Monthly', 6, 6, 6.99
        UNION ALL SELECT 'com.jonathanxakellis.hound.tenfamilymemberstendogs.monthly', '10 Members / 10 Dogs Monthly', 10, 10, 9.99
        UNION ALL SELECT 'com.jonathanxakellis.hound.sixfamilymembers.onemonth', '6 Members / 6 Dogs One Month', 6, 6, 6.99
        UNION ALL SELECT 'com.jonathanxakellis.hound.sixfamilymembers.sixmonth', '6 Members / 6 Dogs Six Month', 6, 6, 27.99 / 6
        UNION ALL SELECT 'com.jonathanxakellis.hound.sixfamilymembers.oneyear', '6 Members / 6 Dogs One Year', 6, 6, 34.99 / 12
    ),
    rankedTransactions AS (
        SELECT
            t.transactionId,
            t.webOrderLineItemId,
            t.productId,
            t.autoRenewStatus,
            t.expiresDate,
            t.numberOfFamilyMembers,
            t.familyId,
            ROW_NUMBER() OVER (
                PARTITION BY t.webOrderLineItemId
                ORDER BY t.expiresDate DESC, t.transactionId DESC
            ) AS subscriptionRank
        FROM (
            SELECT
                t.transactionId,
                t.webOrderLineItemId,
                t.productId,
                t.autoRenewStatus,
                t.expiresDate,
                t.numberOfFamilyMembers,
                tl.familyId
            FROM transactions t
            CROSS JOIN configuration c
            LEFT JOIN transactionLinks tl ON tl.transactionId = t.transactionId
            WHERE t.environment = c.targetEnvironment
                AND t.revocationReason IS NULL
        ) t
    ),
    latestSubscriptionTransactions AS (
        SELECT
            rt.transactionId,
            rt.webOrderLineItemId,
            rt.productId,
            rt.autoRenewStatus,
            rt.expiresDate,
            rt.numberOfFamilyMembers,
            rt.familyId
        FROM rankedTransactions rt
        WHERE rt.subscriptionRank = 1
    ),
    activeSubscriptions AS (
        SELECT
            lst.transactionId,
            lst.webOrderLineItemId,
            lst.productId,
            lst.autoRenewStatus,
            lst.numberOfFamilyMembers,
            lst.familyId
        FROM latestSubscriptionTransactions lst
        CROSS JOIN configuration c
        WHERE lst.expiresDate >= c.currentTimestamp
    ),
    familyMemberCounts AS (
        SELECT
            fm.familyId,
            COUNT(*) AS activeMemberCount
        FROM familyMembers fm
        GROUP BY fm.familyId
    ),
    activeDogCounts AS (
        SELECT
            d.familyId,
            COUNT(*) AS activeDogCount
        FROM dogs d
        WHERE d.dogIsDeleted = 0
        GROUP BY d.familyId
    )
SELECT
    pc.productLabel AS 'Product',
    COUNT(*) AS 'Active Subscriptions',
    SUM(CASE WHEN ast.autoRenewStatus = 1 THEN 1 ELSE 0 END) AS 'Auto-Renew Enabled',
    pc.includedFamilyMembers AS 'Plan Family Seats',
    pc.includedDogs AS 'Plan Dog Seats',
    ROUND(AVG(COALESCE(fmc.activeMemberCount, 0)), 2) AS 'Avg Active Members',
    ROUND(AVG(COALESCE(fdc.activeDogCount, 0)), 2) AS 'Avg Active Dogs',
    SUM(CASE WHEN COALESCE(fmc.activeMemberCount, 0) > pc.includedFamilyMembers THEN 1 ELSE 0 END) AS 'Families Over Member Capacity',
    SUM(CASE WHEN COALESCE(fdc.activeDogCount, 0) > pc.includedDogs THEN 1 ELSE 0 END) AS 'Families Over Dog Capacity',
    ROUND(AVG(
        CASE
            WHEN ast.numberOfFamilyMembers > 0 THEN LEAST(COALESCE(fmc.activeMemberCount, 0) / ast.numberOfFamilyMembers, 1) * 100
            ELSE NULL
        END
    ), 2) AS 'Avg Member Utilization (%)',
    ROUND(AVG(
        CASE
            WHEN pc.includedDogs > 0 THEN LEAST(COALESCE(fdc.activeDogCount, 0) / pc.includedDogs, 1) * 100
            ELSE NULL
        END
    ), 2) AS 'Avg Dog Utilization (%)',
    ROUND(SUM(pc.monthlyPrice), 2) AS 'Monthly Revenue Contribution'
FROM activeSubscriptions ast
JOIN productConfiguration pc ON pc.productId = ast.productId
LEFT JOIN familyMemberCounts fmc ON fmc.familyId = ast.familyId
LEFT JOIN activeDogCounts fdc ON fdc.familyId = ast.familyId
GROUP BY pc.productLabel, pc.includedFamilyMembers, pc.includedDogs
ORDER BY SUM(pc.monthlyPrice) DESC;



/*
 * MONTHLY REVENUE OUTLOOK BY AUTO-RENEW STATUS
 */
WITH
    configuration AS (
        SELECT
            'Production' AS targetEnvironment,
            CURRENT_TIMESTAMP AS currentTimestamp
    ),
    productConfiguration AS (
        SELECT 'com.jonathanxakellis.hound.twofamilymemberstwodogs.monthly' AS productId, 2.99 AS monthlyPrice
        UNION ALL SELECT 'com.jonathanxakellis.hound.fourfamilymembersfourdogs.monthly', 4.90
        UNION ALL SELECT 'com.jonathanxakellis.hound.sixfamilymemberssixdogs.monthly', 6.99
        UNION ALL SELECT 'com.jonathanxakellis.hound.tenfamilymemberstendogs.monthly', 9.99
        UNION ALL SELECT 'com.jonathanxakellis.hound.sixfamilymembers.onemonth', 6.99
        UNION ALL SELECT 'com.jonathanxakellis.hound.sixfamilymembers.sixmonth', 27.99 / 6
        UNION ALL SELECT 'com.jonathanxakellis.hound.sixfamilymembers.oneyear', 34.99 / 12
    ),
    rankedTransactions AS (
        SELECT
            t.transactionId,
            t.webOrderLineItemId,
            t.productId,
            t.autoRenewStatus,
            t.expiresDate,
            ROW_NUMBER() OVER (
                PARTITION BY t.webOrderLineItemId
                ORDER BY t.expiresDate DESC, t.transactionId DESC
            ) AS subscriptionRank
        FROM (
            SELECT
                t.transactionId,
                t.webOrderLineItemId,
                t.productId,
                t.autoRenewStatus,
                t.expiresDate
            FROM transactions t
            CROSS JOIN configuration c
            WHERE t.environment = c.targetEnvironment
                AND t.revocationReason IS NULL
        ) t
    ),
    latestSubscriptionTransactions AS (
        SELECT
            rt.transactionId,
            rt.webOrderLineItemId,
            rt.productId,
            rt.autoRenewStatus,
            rt.expiresDate
        FROM rankedTransactions rt
        WHERE rt.subscriptionRank = 1
    ),
    activeSubscriptions AS (
        SELECT
            lst.productId,
            lst.autoRenewStatus
        FROM latestSubscriptionTransactions lst
        CROSS JOIN configuration c
        WHERE lst.expiresDate >= c.currentTimestamp
    )
SELECT
    CASE
        WHEN ast.autoRenewStatus IS NULL THEN 'Total'
        WHEN ast.autoRenewStatus = 1 THEN 'Auto-Renew Enabled'
        ELSE 'Auto-Renew Disabled'
    END AS 'Auto-Renew Status',
    COUNT(*) AS 'Active Subscriptions',
    ROUND(SUM(pc.monthlyPrice), 2) AS 'Expected Monthly Revenue'
FROM activeSubscriptions ast
JOIN productConfiguration pc ON pc.productId = ast.productId
GROUP BY ast.autoRenewStatus WITH ROLLUP;



/*
 * PURCHASE AND RENEWAL TREND (LAST 12 WEEKS)
 */
WITH
    configuration AS (
        SELECT
            'Production' AS targetEnvironment,
            DATE_SUB(CURRENT_DATE, INTERVAL 84 DAY) AS twelveWeekWindowStart
    ),
    recentTransactions AS (
        SELECT
            DATE_SUB(DATE(t.purchaseDate), INTERVAL WEEKDAY(t.purchaseDate) DAY) AS weekStartDate,
            t.transactionReason
        FROM transactions t
        CROSS JOIN configuration c
        WHERE t.environment = c.targetEnvironment
            AND t.purchaseDate >= c.twelveWeekWindowStart
            AND t.revocationReason IS NULL
    )
SELECT
    rt.weekStartDate AS 'Week Starting',
    SUM(CASE WHEN rt.transactionReason = 'PURCHASE' THEN 1 ELSE 0 END) AS 'Initial Purchases',
    SUM(CASE WHEN rt.transactionReason = 'RENEWAL' THEN 1 ELSE 0 END) AS 'Renewals',
    COUNT(*) AS 'Total Transactions'
FROM recentTransactions rt
GROUP BY rt.weekStartDate
ORDER BY rt.weekStartDate;



/*
 * CANCELLATION INTENT SUMMARY (LAST 90 DAYS)
 */
WITH
    configuration AS (
        SELECT
            'Production' AS targetEnvironment,
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 90 DAY) AS ninetyDayLookbackStart
    ),
    recentNotifications AS (
        SELECT
            asn.renewalInfoOriginalTransactionId,
            asn.renewalInfoExpirationIntent,
            asn.renewalInfoAutoRenewStatus,
            asn.renewalInfoIsInBillingRetryPeriod,
            asn.signedDate,
            ROW_NUMBER() OVER (
                PARTITION BY asn.renewalInfoOriginalTransactionId
                ORDER BY asn.signedDate DESC
            ) AS notificationRank
        FROM appStoreServerNotifications asn
        CROSS JOIN configuration c
        WHERE asn.dataEnvironment = c.targetEnvironment
            AND asn.renewalInfoOriginalTransactionId IS NOT NULL
            AND asn.signedDate >= c.ninetyDayLookbackStart
            AND asn.renewalInfoExpirationIntent IS NOT NULL
    )
SELECT
    CASE recentNotifications.renewalInfoExpirationIntent
        WHEN 1 THEN 'Customer Canceled'
        WHEN 2 THEN 'Billing Error'
        WHEN 3 THEN 'Price Increase Not Accepted'
        WHEN 4 THEN 'Product Not Available'
        ELSE CONCAT('Other (', recentNotifications.renewalInfoExpirationIntent, ')')
    END AS 'Expiration Intent',
    COUNT(*) AS 'Occurrences',
    SUM(CASE WHEN recentNotifications.renewalInfoAutoRenewStatus = 0 THEN 1 ELSE 0 END) AS 'Auto-Renew Disabled Count',
    SUM(CASE WHEN recentNotifications.renewalInfoIsInBillingRetryPeriod = 1 THEN 1 ELSE 0 END) AS 'In Billing Retry Period'
FROM recentNotifications
WHERE notificationRank = 1
GROUP BY recentNotifications.renewalInfoExpirationIntent
ORDER BY COUNT(*) DESC;



/*
 * OFFER UTILIZATION (LAST 90 DAYS)
 */
WITH
    configuration AS (
        SELECT
            'Production' AS targetEnvironment,
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 90 DAY) AS ninetyDayLookbackStart
    ),
    recentTransactions AS (
        SELECT
            t.offerType,
            t.offerIdentifier,
            t.didUtilizeOfferIdentifier,
            t.originalTransactionId
        FROM transactions t
        CROSS JOIN configuration c
        WHERE t.environment = c.targetEnvironment
            AND t.purchaseDate >= c.ninetyDayLookbackStart
            AND t.revocationReason IS NULL
    )
SELECT
    COUNT(*) AS 'Transactions Evaluated',
    SUM(CASE WHEN rt.offerType IS NOT NULL THEN 1 ELSE 0 END) AS 'Transactions With Offer Type',
    SUM(CASE WHEN rt.offerIdentifier IS NOT NULL THEN 1 ELSE 0 END) AS 'Transactions With Offer Identifier',
    SUM(CASE WHEN rt.didUtilizeOfferIdentifier = 1 THEN 1 ELSE 0 END) AS 'Offer Identifier Joined Family',
    COUNT(DISTINCT CASE WHEN rt.offerType IS NOT NULL THEN rt.originalTransactionId END) AS 'Unique Subscriptions With Offers'
FROM recentTransactions rt;



/*
 * FAMILIES WITHOUT ACTIVE SUBSCRIPTION (TOP 100 BY RECENT ACTIVITY)
 */
WITH
    configuration AS (
        SELECT
            'Production' AS targetEnvironment,
            CURRENT_TIMESTAMP AS currentTimestamp,
            DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 30 DAY) AS thirtyDayLookbackStart
    ),
    rankedTransactions AS (
        SELECT
            t.transactionId,
            t.webOrderLineItemId,
            t.expiresDate,
            tl.familyId,
            ROW_NUMBER() OVER (
                PARTITION BY t.webOrderLineItemId
                ORDER BY t.expiresDate DESC, t.transactionId DESC
            ) AS subscriptionRank
        FROM transactions t
        CROSS JOIN configuration c
        LEFT JOIN transactionLinks tl ON tl.transactionId = t.transactionId
        WHERE t.environment = c.targetEnvironment
            AND t.revocationReason IS NULL
    ),
    latestSubscriptionTransactions AS (
        SELECT
            rt.webOrderLineItemId,
            rt.expiresDate,
            rt.familyId
        FROM rankedTransactions rt
        WHERE rt.subscriptionRank = 1
    ),
    activeSubscriptions AS (
        SELECT
            lst.familyId
        FROM latestSubscriptionTransactions lst
        CROSS JOIN configuration c
        WHERE lst.expiresDate >= c.currentTimestamp
            AND lst.familyId IS NOT NULL
        GROUP BY lst.familyId
    ),
    familiesWithoutSubscription AS (
        SELECT
            f.familyId,
            f.familyHeadUserId,
            f.familyAccountCreationDate
        FROM families f
        LEFT JOIN activeSubscriptions ast ON ast.familyId = f.familyId
        WHERE ast.familyId IS NULL
    ),
    familyMemberCounts AS (
        SELECT
            fm.familyId,
            COUNT(*) AS activeMemberCount
        FROM familyMembers fm
        GROUP BY fm.familyId
    ),
    recentDogActivity AS (
        SELECT
            d.familyId,
            COUNT(*) AS recentDogLogs
        FROM dogLogs dl
        JOIN dogs d ON d.dogUUID = dl.dogUUID
        CROSS JOIN configuration c
        WHERE dl.logIsDeleted = 0
            AND d.dogIsDeleted = 0
            AND dl.logCreated >= c.thirtyDayLookbackStart
        GROUP BY d.familyId
    ),
    recentRequests AS (
        SELECT
            pr.requestFamilyId AS familyId,
            COUNT(*) AS recentRequestCount,
            MAX(pr.requestDate) AS mostRecentRequestDate
        FROM previousRequests pr
        CROSS JOIN configuration c
        WHERE pr.requestFamilyId IS NOT NULL
            AND pr.requestDate >= c.thirtyDayLookbackStart
            AND pr.requestOriginalURL != '/watchdog'
        GROUP BY pr.requestFamilyId
    )
SELECT
    fws.familyId AS 'Family Id',
    fws.familyHeadUserId AS 'Family Head User Id',
    fws.familyAccountCreationDate AS 'Family Created',
    COALESCE(fmc.activeMemberCount, 0) AS 'Active Members',
    COALESCE(rda.recentDogLogs, 0) AS 'Dog Logs Last 30 Days',
    COALESCE(rr.recentRequestCount, 0) AS 'Requests Last 30 Days',
    rr.mostRecentRequestDate AS 'Most Recent Request'
FROM familiesWithoutSubscription fws
LEFT JOIN familyMemberCounts fmc ON fmc.familyId = fws.familyId
LEFT JOIN recentDogActivity rda ON rda.familyId = fws.familyId
LEFT JOIN recentRequests rr ON rr.familyId = fws.familyId
ORDER BY (COALESCE(rda.recentDogLogs, 0) + COALESCE(rr.recentRequestCount, 0)) DESC,
    fws.familyAccountCreationDate DESC
LIMIT 100;
