import { type JWSRenewalInfoDecodedPayload, type JWSTransactionDecodedPayload } from 'app-store-server-api';
import { type Queryable, type SQLPrimitiveType, databaseQuery } from '../../../main/database/databaseQuery.js';

import { extractTransactionIdFromAppStoreReceiptURL } from '../../../main/tools/appStoreConnectAPI/extractTransactionId.js';
import { queryAllSubscriptionsForTransactionId } from '../../../main/tools/appStoreConnectAPI/queryTransactions.js';
import { getFamilyForUserId } from '../../get/family/getFamily.js';
import { getTransactionsOwners } from '../../get/transactions/getTransactions.js';
import { SUBSCRIPTION, LENGTH } from '../../../main/config/constants.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { formatDate, formatNumber, formatUnknownString } from '../../../main/format/formatObject.js';
import { createTransactionLinksIfNotExists } from './createTransactionLink.js';
import { clearRenewalStatusFromOldTransactions } from '../../../controllers/update/transactions/updateTransactions.js';

async function upsertTransactionIfValid(
  databaseConnection: Queryable,
  userId: string,
  transactions: {
    renewalInfo: JWSRenewalInfoDecodedPayload | undefined;
    transactionInfo: JWSTransactionDecodedPayload;
  }[],
): Promise<void> {
  // https://developer.apple.com/documentation/appstoreservernotifications/jwstransactiondecodedpayload
  // appAccountToken; A UUID that associates the transaction with a user on your own service. If your app doesn’t provide an appAccountToken, this string is empty. For more information, see appAccountToken(_:).
  // autoRenewStatus; The product identifier of the subscription that will renew when the current subscription expires. autoRenewProductId == productId when a subscription is created
  // autoRenewStatus; The renewal status for an auto-renewable subscription.
  // bundleId; The bundle identifier of the app.
  // environment; The server environment, either Sandbox or Production.
  // expiresDate; The UNIX time, in milliseconds, the subscription expires or renews.
  // inAppOwnershipType; A string that describes whether the transaction was purchased by the user, or is available to them through Family Sharing.
  // isUpgraded; A Boolean value that indicates whether the user upgraded to another subscription.
  // offerIdentifier; The identifier that contains the offer code or the promotional offer identifier.
  // offerType; A value that represents the promotional offer type. The offer types 2 and 3 have an offerIdentifier.
  // originalPurchaseDate; The UNIX time, in milliseconds, that represents the purchase date of the original transaction identifier.
  // originalTransactionId; The transaction identifier of the original purchase.
  // productId; The product identifier of the in-app purchase.
  // purchaseDate; The UNIX time, in milliseconds, that the App Store charged the user’s account for a purchase, restored product, subscription, or subscription renewal after a lapse.
  // quantity; The number of consumable products the user purchased.
  // revocationDate; The UNIX time, in milliseconds, that the App Store refunded the transaction or revoked it from Family Sharing.
  // revocationReason; The reason that the App Store refunded the transaction or revoked it from Family Sharing.
  // signedDate; The UNIX time, in milliseconds, that the App Store signed the JSON Web Signature (JWS) data.
  // storefront; The three-letter code that represents the country or region associated with the App Store storefront for the purchase.
  // storefrontId; An Apple-defined value that uniquely identifies the App Store storefront associated with the purchase.
  // The identifier of the subscription group the subscription belongs to.
  // The unique identifier of the transaction.
  // The reason for the purchase transaction, which indicates whether it’s a customer’s purchase or a renewal for an auto-renewable subscription that the system initiates.
  // type; The type of the in-app purchase.
  // The unique identifier of subscription purchase events across devices, including subscription renewals.

  // Allow transactions from other environments. We just mark their origin in the database. This allows App Store connect to test the production version of the app with sandbox transactions

  if (transactions.length === 0) {
    return;
  }

  const family = await getFamilyForUserId(databaseConnection, userId);

  if (family === undefined || family === null) {
    throw new HoundError('family missing', upsertTransactionIfValid, ERROR_CODES.VALUE.MISSING);
  }
  if (family.familyHeadUserId !== userId) {
    throw new HoundError('You are not the family head. Only the family head can modify the family subscription', upsertTransactionIfValid, ERROR_CODES.PERMISSION.INVALID.FAMILY);
  }

  const mappedTransactions = transactions.map((transaction) => {
    const { transactionInfo } = transaction;
    if (transactionInfo.inAppOwnershipType !== 'PURCHASED') {
      throw new HoundError(`inAppOwnershipType must be 'PURCHASED', not '${transactionInfo.inAppOwnershipType}'`, upsertTransactionIfValid, ERROR_CODES.VALUE.INVALID);
    }

    const correspondingProduct = SUBSCRIPTION.SUBSCRIPTION_OPTIONS.find((subscription) => subscription.productId === transactionInfo.productId);

    if (correspondingProduct === undefined || correspondingProduct === null) {
      throw new HoundError('correspondingProduct missing', upsertTransactionIfValid, ERROR_CODES.VALUE.MISSING);
    }

    const transactionId = formatNumber(transactionInfo.transactionId);
    const originalTransactionId = formatNumber(transactionInfo.originalTransactionId);
    const { appAccountToken } = transactionInfo;

    if (transactionId === undefined || transactionId === null) {
      throw new HoundError('transactionId missing', upsertTransactionIfValid, ERROR_CODES.VALUE.MISSING);
    }
    if (originalTransactionId === undefined || originalTransactionId === null) {
      throw new HoundError('originalTransactionId missing', upsertTransactionIfValid, ERROR_CODES.VALUE.MISSING);
    }
    if (appAccountToken === undefined || appAccountToken === null) {
      throw new HoundError('appAccountToken missing', upsertTransactionIfValid, ERROR_CODES.VALUE.MISSING);
    }

    return {
      transactionId, originalTransactionId, appAccountToken, numberOfFamilyMembers: correspondingProduct.numberOfFamilyMembers, transaction,
    };
  });

  const existingOwners = await getTransactionsOwners(databaseConnection, mappedTransactions);

  existingOwners.forEach((existingOwner) => {
    if (existingOwner.userId !== undefined && existingOwner.userId !== userId) {
      throw new HoundError(
        `Transaction belongs to a different user ${userId} ${existingOwner.userId} ${existingOwner.transactionId}`,
        upsertTransactionIfValid,
        ERROR_CODES.FAMILY.SUBSCRIPTION.DIFFERENT_ACCOUNT,
      );
    }
  });

  const params2D: SQLPrimitiveType[][] = mappedTransactions.map((mt) => [
    mt.appAccountToken,
    mt.numberOfFamilyMembers,
    // We undefined-coalesce the values here in the case they don't exist
    mt.transaction.renewalInfo?.autoRenewProductId ?? mt.transaction.transactionInfo.productId,
    mt.transaction.renewalInfo?.autoRenewStatus ?? 1,
    mt.transaction.transactionInfo.environment,
    formatDate(mt.transaction.transactionInfo.expiresDate),
    mt.transaction.transactionInfo.inAppOwnershipType,
    formatUnknownString(mt.transaction.transactionInfo.offerIdentifier, LENGTH.APP_STORE.OFFER_IDENTIFIER), mt.transaction.transactionInfo.offerType,
    mt.originalTransactionId, mt.transaction.transactionInfo.productId,
    formatDate(mt.transaction.transactionInfo.purchaseDate), mt.transaction.transactionInfo.quantity, mt.transaction.transactionInfo.revocationReason,
    mt.transaction.transactionInfo.subscriptionGroupIdentifier,
    mt.transaction.transactionInfo.transactionId, mt.transaction.transactionInfo.transactionReason, mt.transaction.transactionInfo.webOrderLineItemId,
    // We pass through the true, non undefined-coalesced, values here for the UPDATE statement
    mt.transaction.renewalInfo?.autoRenewProductId, mt.transaction.renewalInfo?.autoRenewProductId,
    mt.transaction.renewalInfo?.autoRenewStatus, mt.transaction.renewalInfo?.autoRenewStatus,
    mt.transaction.transactionInfo.revocationReason,
  ]);

  // We attempt to insert the transaction.
  // If we encounter a duplicate key error, attempt to update values that could have possible been updated since the transaction was last created
  // We only update these values if they have been provided a value, as its possible to invoke this function with undefined, e.g. autoRenewProductId, and then we default it to a value, e.g. productId
  await databaseQuery(
    databaseConnection,
    `INSERT INTO transactions
      (
        appAccountToken,
        numberOfFamilyMembers,
        autoRenewProductId, autoRenewStatus,
        environment, expiresDate, inAppOwnershipType,
        offerIdentifier, offerType,
        originalTransactionId, productId,
        purchaseDate, quantity, revocationReason,
        subscriptionGroupIdentifier,
        transactionId, transactionReason, webOrderLineItemId
        )
        VALUES ?
        ON DUPLICATE KEY UPDATE
        autoRenewProductId = COALESCE(VALUES(autoRenewProductId), autoRenewProductId),
        autoRenewStatus = COALESCE(VALUES(autoRenewStatus), autoRenewStatus),
        revocationReason = VALUES(revocationReason)`,
    [params2D],
  );

  await createTransactionLinksIfNotExists(databaseConnection, mappedTransactions.map((mt) => mt.transactionId), userId, family.familyId);
}

async function upsertTransactionForAppStoreServerNotif(
  databaseConnection: Queryable,
  userId: string,
  renewalInfo: JWSRenewalInfoDecodedPayload | undefined,
  transactionInfo: JWSTransactionDecodedPayload,
): Promise<void> {
  await upsertTransactionIfValid(
    databaseConnection,
    userId,
    [{ renewalInfo, transactionInfo }],
  );
  await clearRenewalStatusFromOldTransactions(databaseConnection, userId);
}

async function upsertTransactionForAppStoreReceiptURL(databaseConnection: Queryable, userId: string, appStoreReceiptURL: string): Promise<void> {
  const transactionId = extractTransactionIdFromAppStoreReceiptURL(appStoreReceiptURL);

  if (transactionId === undefined || transactionId === null) {
    throw new HoundError('transactionId couldn\'t be constructed with extractTransactionIdFromAppStoreReceiptURL', upsertTransactionForAppStoreReceiptURL, ERROR_CODES.VALUE.MISSING);
  }

  const subscriptions = await queryAllSubscriptionsForTransactionId(transactionId.toString());

  if (subscriptions.length === 0) {
    throw new HoundError('subscriptions couldn\'t be queried with querySubscriptionStatusesFromAppStoreAPI', upsertTransactionForAppStoreReceiptURL, ERROR_CODES.VALUE.MISSING);
  }

  await upsertTransactionIfValid(
    databaseConnection,
    userId,
    subscriptions.map(({ renewalInfo, transactionInfo }) => ({ renewalInfo, transactionInfo })),
  );
  await clearRenewalStatusFromOldTransactions(databaseConnection, userId);
}

export { upsertTransactionForAppStoreServerNotif, upsertTransactionForAppStoreReceiptURL };
