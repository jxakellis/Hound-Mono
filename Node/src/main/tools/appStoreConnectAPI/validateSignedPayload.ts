import {
  decodeNotificationPayload, decodeTransaction, decodeRenewalInfo,
  type DecodedNotificationPayload, type NotificationData, type JWSTransactionDecodedPayload, type JWSRenewalInfoDecodedPayload,
} from 'app-store-server-api';
import { HoundError, ERROR_CODES } from '../../config/errors.js';
import { logServerError } from '../../logging/logServerError.js';
import { formatUnknownString } from '../../format/formatObject.js';
import { ENV } from '../../config/env.js';

async function validateNotificationSignedPayload(signedPayload: string): Promise<DecodedNotificationPayload | undefined> {
  let payload: DecodedNotificationPayload;
  try {
    payload = await decodeNotificationPayload(signedPayload);
  }
  catch (error) {
    logServerError(
      new HoundError(
        'error from decodeNotificationPayload',
        validateNotificationSignedPayload,
        undefined,
        error,
      ),
    );
    return undefined;
  }

  if (formatUnknownString(payload.data.bundleId) !== ENV.APP_BUNDLE_ID) {
    return undefined;
  }

  return payload;
}

async function validateTransactionSignedPayload(signedTransactionInfo: string): Promise<JWSTransactionDecodedPayload | undefined> {
  let payload: JWSTransactionDecodedPayload;
  try {
    payload = await decodeTransaction(signedTransactionInfo);
  }
  catch (error) {
    logServerError(
      new HoundError(
        'error from decodeTransactions',
        validateTransactionSignedPayload,
        undefined,
        error,
      ),
    );
    return undefined;
  }

  if (payload.bundleId !== ENV.APP_BUNDLE_ID) {
    return undefined;
  }

  return payload;
}

async function validateRenewalInfoSignedPayload(signedRenewalInfo: string): Promise<JWSRenewalInfoDecodedPayload | undefined> {
  let payload: JWSRenewalInfoDecodedPayload;
  try {
    payload = await decodeRenewalInfo(signedRenewalInfo);
  }
  catch (error) {
    logServerError(
      new HoundError(
        'error from decodeRenewalInfo',
        validateRenewalInfoSignedPayload,
        undefined,
        error,
      ),
    );
    return undefined;
  }

  return payload;
}

async function validateSignedPayload(signedPayload: string): Promise<{
  notification: DecodedNotificationPayload;
  data: NotificationData;
  renewalInfo: JWSRenewalInfoDecodedPayload;
  transactionInfo: JWSTransactionDecodedPayload;
}> {
  const notification = await validateNotificationSignedPayload(signedPayload);

  if (notification === undefined || notification === null) {
    throw new HoundError('notification missing', validateSignedPayload, ERROR_CODES.VALUE.MISSING);
  }

  const { data } = notification;

  const transactionInfo = await validateTransactionSignedPayload(data.signedTransactionInfo);
  const renewalInfo = await validateRenewalInfoSignedPayload(data.signedRenewalInfo);

  if (transactionInfo === undefined || transactionInfo === null) {
    throw new HoundError('transactionInfo missing', validateSignedPayload, ERROR_CODES.VALUE.MISSING);
  }
  if (renewalInfo === undefined || renewalInfo === null) {
    throw new HoundError('renewalInfo missing', validateSignedPayload, ERROR_CODES.VALUE.MISSING);
  }

  return {
    notification, data, renewalInfo, transactionInfo,
  };
}

export {
  validateSignedPayload,
};
