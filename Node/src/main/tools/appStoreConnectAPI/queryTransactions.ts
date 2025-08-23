import {
  SortParameter, decodeTransactions, decodeRenewalInfo, decodeTransaction, type HistoryResponse, type JWSTransactionDecodedPayload, type StatusResponse, type JWSRenewalInfoDecodedPayload,
} from 'app-store-server-api';
import { productionApi, developmentApi } from './api.js';
import { logServerError } from '../../logging/logServerError.js';
import { formatUnknownString, formatBoolean } from '../../format/formatObject.js';
import { HoundError } from '../../config/errors.js';
import { ENV } from '../../config/env.js';

async function queryTransactionHistoryFromAppStoreServerAPI(transactionId: string, revision?: string): Promise<{ transactionInfo: JWSTransactionDecodedPayload}[]> {
  let response: HistoryResponse;
  try {
    // If we have no revision, it must be completely excluded from the body
    response = await productionApi.getTransactionHistory(transactionId, revision !== undefined && revision !== null
      ? {
        sort: SortParameter.Descending,
        revision,
      }
      : {
        sort: SortParameter.Descending,
      });
  }
  catch (productionError) {
    logServerError(
      new HoundError(
        'productionApi.getTransactionHistory',
        queryTransactionHistoryFromAppStoreServerAPI,
        undefined,
        productionError,
      ),
    );

    try {
      response = await developmentApi.getTransactionHistory(transactionId, revision !== undefined && revision !== null
        ? {
          sort: SortParameter.Descending,
          revision,
        }
        : {
          sort: SortParameter.Descending,
        });
    }
    catch (developmentError) {
      logServerError(
        new HoundError(
          'developmentApi.getTransactionHistory',
          queryTransactionHistoryFromAppStoreServerAPI,
          undefined,
          developmentError,
        ),
      );
      return [];
    }
  }

  if (response.bundleId !== ENV.APP_BUNDLE_ID) {
    return [];
  }

  let transactions: { transactionInfo: JWSTransactionDecodedPayload}[];
  try {
    transactions = (await decodeTransactions(response.signedTransactions)).map((transactionInfo) => ({ transactionInfo }));
  }
  catch (error) {
    logServerError(
      new HoundError(
        'decodeTransactions',
        queryTransactionHistoryFromAppStoreServerAPI,
        undefined,
        error,
      ),
    );
    return [];
  }

  transactions = transactions.filter((transaction) => transaction.transactionInfo.type === 'Auto-Renewable Subscription');

  if (formatBoolean(response.hasMore) === true) {
    const nextTransactions: { transactionInfo: JWSTransactionDecodedPayload}[] = await queryTransactionHistoryFromAppStoreServerAPI(transactionId, response.revision);
    transactions = transactions.concat(nextTransactions);
    return transactions;
  }

  return transactions;
}

async function querySubscriptionStatusesFromAppStoreAPI(transactionId: string): Promise<{ transactionInfo: JWSTransactionDecodedPayload; renewalInfo: JWSRenewalInfoDecodedPayload }[]> {
  // We can add a status filter(s) to filter subscriptions by their status (e.g. active, expired...), however, for now we get everything.
  let statusResponse: StatusResponse;
  try {
    statusResponse = await productionApi.getSubscriptionStatuses(transactionId);
  }
  catch (productionError) {
    logServerError(
      new HoundError(
        'productionApi.getSubscriptionStatuses',
        querySubscriptionStatusesFromAppStoreAPI,
        undefined,
        productionError,
      ),
    );
    try {
      statusResponse = await developmentApi.getSubscriptionStatuses(transactionId);
    }
    catch (developmentError) {
      logServerError(
        new HoundError(
          'developmentApi.getSubscriptionStatuses',
          querySubscriptionStatusesFromAppStoreAPI,
          undefined,
          developmentError,
        ),
      );
      return [];
    }
  }

  if (formatUnknownString(statusResponse.bundleId) !== ENV.APP_BUNDLE_ID) {
    return [];
  }

  const transactionInfoPromises: Promise<JWSTransactionDecodedPayload>[] = [];
  const renewalInfoPromises: Promise<JWSRenewalInfoDecodedPayload>[] = [];
  const subscriptionGroupIdentifierItems = statusResponse.data;

  subscriptionGroupIdentifierItems.forEach((subscriptionGroupIdentifierItem) => {
    // https://developer.apple.com/documentation/appstoreserverapi/subscriptiongroupidentifieritem
    // each SubscriptionGroupIdentifierItem has a subscriptionGroupIdentifier and lastTransactionsItem array
    const lastTransactionsItems = subscriptionGroupIdentifierItem.lastTransactions;

    lastTransactionsItems.forEach((lastTransactionsItem) => {
      // https://developer.apple.com/documentation/appstoreserverapi/lasttransactionsitem
      // each lastTransactionsItem has an originalTransactionId, status, signedRenewalInfo, and signedTransactionInfo

      transactionInfoPromises.push(decodeTransaction(lastTransactionsItem.signedTransactionInfo));
      renewalInfoPromises.push(decodeRenewalInfo(lastTransactionsItem.signedRenewalInfo));
    });
  });

  let decodedTransactionInfos: JWSTransactionDecodedPayload[] = [];
  try {
    decodedTransactionInfos = decodedTransactionInfos.concat(await Promise.all(transactionInfoPromises));
  }
  catch (error) {
    logServerError(
      new HoundError(
        'decodeTransaction',
        querySubscriptionStatusesFromAppStoreAPI,
        undefined,
        error,
      ),
    );
    return [];
  }

  let decodedRenewalInfos: JWSRenewalInfoDecodedPayload[] = [];
  try {
    decodedRenewalInfos = decodedRenewalInfos.concat(await Promise.all(renewalInfoPromises));
  }
  catch (error) {
    logServerError(
      new HoundError(
        'decodeRenewalInfo',
        querySubscriptionStatusesFromAppStoreAPI,
        undefined,
        error,
      ),
    );
    return [];
  }

  const results: { transactionInfo: JWSTransactionDecodedPayload; renewalInfo: JWSRenewalInfoDecodedPayload }[] = decodedTransactionInfos.map(
    (transactionInfo, index) => ({
      transactionInfo,
      renewalInfo: decodedRenewalInfos[index],
    }),
  );

  return results;
}

async function queryAllSubscriptionsForTransactionId(transactionId: string): Promise<{transactionInfo: JWSTransactionDecodedPayload, renewalInfo?: JWSRenewalInfoDecodedPayload | undefined}[]> {
  const transactions: {
        transactionInfo: JWSTransactionDecodedPayload,
        renewalInfo?: JWSRenewalInfoDecodedPayload,
      }[] = await queryTransactionHistoryFromAppStoreServerAPI(transactionId);

  const randomSingleTransaction = transactions.safeIndex(0);

  if (randomSingleTransaction === undefined || randomSingleTransaction === null) {
    return [];
  }

  const subscriptions = await querySubscriptionStatusesFromAppStoreAPI(randomSingleTransaction.transactionInfo.transactionId);

  if (subscriptions.length === 0) {
    return transactions;
  }

  // We were able to retrieve some subscriptions, link them back to our transactions array and add in their properties
  subscriptions.forEach((subscription) => {
    const subscriptionTransactionId = subscription.transactionInfo.transactionId;
    const subscriptionTransactionIndex = transactions.findIndex((transaction) => transaction.transactionInfo.transactionId === subscriptionTransactionId);
    if (subscriptionTransactionIndex !== -1) {
      transactions[subscriptionTransactionIndex].renewalInfo = subscription.renewalInfo;
    }
  });

  return transactions;
}

export { queryAllSubscriptionsForTransactionId };
