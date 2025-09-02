const appStoreServerNotificationsColumns = `
assn.notificationType,
assn.subtype,
assn.notificationUUID,
assn.version,
assn.signedDate,
assn.dataAppAppleId,
assn.dataBundleId,
assn.dataBundleVersion,
assn.dataEnvironment,
assn.dataStatus,
assn.renewalInfoAutoRenewProductId,
assn.renewalInfoAutoRenewStatus,
assn.renewalInfoEnvironment,
assn.renewalInfoExpirationIntent,
assn.renewalInfoGracePeriodExpiresDate,
assn.renewalInfoIsInBillingRetryPeriod,
assn.renewalInfoOfferIdentifier,
assn.renewalInfoOfferType,
assn.renewalInfoOriginalTransactionId,
assn.renewalInfoPriceIncreaseStatus,
assn.renewalInfoProductId,
assn.renewalInfoRecentSubscriptionStartDate,
assn.renewalInfoRenewalDate,
assn.renewalInfoSignedDate,
assn.transactionInfoAppAccountToken,
assn.transactionInfoBundleId,
assn.transactionInfoEnvironment,
assn.transactionInfoExpiresDate,
assn.transactionInfoInAppOwnershipType,
assn.transactionInfoIsUpgraded,
assn.transactionInfoOfferIdentifier,
assn.transactionInfoOfferType,
assn.transactionInfoOriginalPurchaseDate,
assn.transactionInfoOriginalTransactionId,
assn.transactionInfoProductId,
assn.transactionInfoPurchaseDate,
assn.transactionInfoQuantity,
assn.transactionInfoRevocationDate,
assn.transactionInfoRevocationReason,
assn.transactionInfoSignedDate,
assn.transactionInfoSubscriptionGroupIdentifier,
assn.transactionInfoTransactionId,
assn.transactionInfoType,
assn.transactionInfoWebOrderLineItemId
`;

type AppStoreServerNotificationsRow = {
    // NOTE: database booleans (tinyint(1)) are returned as 0 or 1 numbers, not booleans. therefore, we have to use number instead of boolean
    notificationType: string | null | undefined
    subtype: string | null | undefined
    notificationUUID: string,
    version: string | null | undefined
    signedDate: Date | null | undefined
    dataAppAppleId: string | null | undefined
    dataBundleId: string | null | undefined
    dataBundleVersion: number | null | undefined
    dataEnvironment: string | null | undefined
    dataStatus: number | null | undefined
    renewalInfoAutoRenewProductId: string | null | undefined
    renewalInfoAutoRenewStatus: number | null | undefined
    renewalInfoEnvironment: string | null | undefined
    renewalInfoExpirationIntent: number | null | undefined
    renewalInfoGracePeriodExpiresDate: Date | null | undefined
    renewalInfoIsInBillingRetryPeriod: number | null | undefined
    renewalInfoOfferIdentifier: string | null | undefined
    renewalInfoOfferType: number | null | undefined
    renewalInfoOriginalTransactionId: number | null | undefined
    renewalInfoPriceIncreaseStatus: number | null | undefined
    renewalInfoProductId: string | null | undefined
    renewalInfoRecentSubscriptionStartDate: Date | null | undefined
    renewalInfoRenewalDate: Date | null | undefined
    renewalInfoSignedDate: Date | null | undefined
    transactionInfoAppAccountToken: string | null | undefined
    transactionInfoBundleId: string | null | undefined
    transactionInfoEnvironment: string | null | undefined
    transactionInfoExpiresDate: Date,
    transactionInfoInAppOwnershipType: string | null | undefined
    transactionInfoIsUpgraded: number | null | undefined
    transactionInfoOfferIdentifier: string | null | undefined
    transactionInfoOfferType: number | null,
    transactionInfoOriginalPurchaseDate: Date | null,
    transactionInfoOriginalTransactionId: number | null,
    transactionInfoProductId: string | null | undefined
    transactionInfoPurchaseDate: Date | null | undefined
    transactionInfoQuantity: number
    transactionInfoRevocationDate: Date | null | undefined
    transactionInfoRevocationReason: number
    transactionInfoSignedDate: Date | null | undefined
    transactionInfoSubscriptionGroupIdentifier: number | null | undefined
    transactionInfoTransactionId: number | null | undefined
    transactionInfoType: string | null | undefined
    transactionInfoWebOrderLineItemId: number | null,
};

export { type AppStoreServerNotificationsRow, appStoreServerNotificationsColumns };
