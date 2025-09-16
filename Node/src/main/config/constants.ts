import { type TransactionsRow } from '../types/rows/TransactionsRow.js';

// TODO the backend should only track LATEST_IOS_APP_VERSION and OLDEST_COMPATIBLE_IOS_APP_VERSION. then, it should perform the same calculation on the app version from the frontend to see if its >= OLDEST_COMPATIBLE_IOS_APP_VERSION,
// if it isn't, then we send the normal app version outdated error. further, OLDEST_COMPATIBLE_IOS_APP_VERSION should also be passed on the latest version API call
// this way on the frontend, when the app version outdated screen shows, it can not only tell the user their current version older than the oldest compatible version and that means they should update to the latest version
const SERVER = {
  // App versions of the iOS Hound app that work properly with the server.
  // A version would be depreciated if an endpoint path is changed or endpoint data return format is changed
  COMPATIBLE_IOS_APP_VERSIONS: ['4.2.1', '4.3.0'],
  LATEST_IOS_APP_VERSION: '4.3.0',
  // KEEP THIS THE SAME AS THE FRONTEND
  // Accept small discrepancies when comparing dates to avoid false mismatches when the server / database truncates sub-second values.
  DATE_EQUALITY_TOLERANCE_MS: 1000,
};

const HTTP_STATUS = {
  SUCCESS: 200,
  CLIENT_ERROR: 400,
  UNAUTHORIZED: 401,
  // NO_CONTENT: 204,
};

const LIMIT = {
  /// If we have too many jobs scheduled at once, it could slow performance.
  // Additionally, there could be uncaught jobs getting duplicated that won't get noticed with a high limit
  NUMBER_OF_SCHEDULED_JOBS_ALLOWED: 1000000,
  // IMPORTANT: If you modify this value, change the value on Constant.Limit.mutationObjectsPerRequest
  NUMBER_OF_MUTATION_OBJECTS_PER_REQUEST: 1000,
  // IMPORTANT: If you modify this value, change the value on Hound app's DogConstant
  NUMBER_OF_LOGS_PER_DOG: 100000,
  // IMPORTANT: If you modify this value, change the value on Hound app's DogConstant
  NUMBER_OF_REMINDERS_PER_DOG: 100,
  // IMPORTANT: If you modify this value, change the value on Hound app's DogConstant
  NUMBER_OF_TRIGGERS_PER_DOG: 25,
  // IMPORTANT: If you modify this value, change the value on Hound app's DogConstant
  NUMBER_OF_DOGS_PER_FAMILY: 10,
  // Hard cap on the number of log-related notifications sent in a single request
  NUMBER_OF_LOG_NOTIFICATIONS_PER_REQUEST: 25,
};

const NOTIFICATION = {
  LENGTH: {
    /*
      Tested different title & body length APN to see how much of the notification was displayed

      180 title & 0 body:     31 char title & 0 body
      0 title & 180 body:     0 char title & 128 char body
      180 title & 180 body:   31 char title & 128 char body
      29 title & 123 body:    29 char title & 123 char body
      30 title & 123 body:    30 char title & 123 char body
      29 title & 124 body:    29 char title & 124 char body
      30 title & 124 body:    30 char title & 124 char body
      31 title & 128 body:    31 char title & 128 char body
      32 title & 128 body:    32 char title & 128 char body

      NOTE: If the notification changes from showing 'now' next to it and shows '1m ago' (or similar),
      this increased text length (indicating time since notification arrived) can cause the title to be shortened (the time text expands)
      */
    ALERT_TITLE_LIMIT: 32,
    ALERT_BODY_LIMIT: 128,
  },
  CATEGORY: {
    USER: {
      TERMINATE: 'user.terminate',
      KICKED: 'user.kicked',
    },
    FAMILY: {
      JOIN: 'family.join',
      LEAVE: 'family.leave',
      LOCK: 'family.lock',
    },
    LOG: {
      CREATED: 'log.created',
      LIKED: 'log.liked',
    },
    REMINDER: {
      ALARM: 'reminder.alarm',
    },
  } as const,
};

const DURATION = {
  APN_NOTIFICATION_EXPIRY_SECS: 60 * 60,
  APN_REQUEST_TIMEOUT_MS: 5 * 1000,
};

const LENGTH = {
  // Keep in sync with iOS/HoundConstants/Sources/HoundConstants/LengthConstant.swift
  ERROR: {
    SOURCE_FUNCTIONS: 500,
    NAME: 500,
    MESSAGE: 500,
    CODE: 500,
    STACK: 2500,
    DEBUG_INFO: 2500,
  },
  REQUEST: {
    IP: 32,
    METHOD: 6,
    ORIGINAL_URL: 500,
    BODY: 2000,
    APP_VERSION: 10,
    USER_ID: 64,
    FAMILY_ID: 64,
  },
  RESPONSE: {
    BODY: 500,
  },
  SURVEY: {
    USER_CANCELLATION_FEEDBACK: 1000,
    APP_EXPERIENCE_FEEDBACK: 1000,
    DEVICE_MODEL: 100,
    DEVICE_SYSTEM_VERSION: 10,
    DEVICE_APP_VERSION: 10,
    DEVICE_LOCALE: 100,
  },
  FAMILY: {
    CODE: 8,
  },
  USER: {
    IDENTIFIER: 64,
    FIRST_NAME: 32,
    LAST_NAME: 32,
    NOTIFICATION_TOKEN: 256,
  },
  TIME_ZONE: 100,
  DOG: {
    UUID: 36,
    NAME: 32,
    SEX: 16,
    MICROCHIP_NUMBER: 64,
    LICENSE_NUMBER: 64,
    RABIES_VACCINE_NUMBER: 64,
    NOTES: 500,
    BREED: 32,
  },
  LOG: {
    UUID: 36,
    NOTE: 500,
    CUSTOM_ACTION_NAME: 32,
  },
  REMINDER: {
    UUID: 36,
    CUSTOM_ACTION_NAME: 32,
  },
  TRIGGER: {
    UUID: 36,
  },
  DOG_CONTACT: {
    UUID: 36,
    NAME: 64,
    POLICY_NUMBER: 64,
    ADDRESS: 128,
    CITY: 64,
    STATE: 32,
    ZIP: 16,
    PHONE: 32,
    EMAIL: 64,
    WEBSITE: 128,
    NOTES: 500,
  },
  APP_STORE: {
    OFFER_IDENTIFIER: 64,
  },
  APP_STORE_NOTIFICATION: {
    TYPE: 100,
    VERSION: 3,
  },
};

const DEFAULT_SUBSCRIPTION_PURCHASE_DATE = new Date('0000-01-01T00:00:00+0000');
const DEFAULT_SUBSCRIPTION_EXPIRES_DATE = new Date('3000-01-01T00:00:00+0000');
const DEFAULT_SUBSCRIPTION_PRODUCT_ID = 'com.jonathanxakellis.hound.default';
const DEFAULT_SUBSCRIPTION_NUMBER_OF_FAMILY_MEMBERS = 1;
const DEFAULT_SUBSCRIPTION_OPTION: TransactionsRow = {
  originalTransactionId: -1,
  transactionId: -1,
  productId: DEFAULT_SUBSCRIPTION_PRODUCT_ID,
  purchaseDate: DEFAULT_SUBSCRIPTION_PURCHASE_DATE,
  expiresDate: DEFAULT_SUBSCRIPTION_EXPIRES_DATE,
  numberOfFamilyMembers: DEFAULT_SUBSCRIPTION_NUMBER_OF_FAMILY_MEMBERS,
  autoRenewStatus: 1,
  autoRenewProductId: DEFAULT_SUBSCRIPTION_PRODUCT_ID,
  revocationReason: undefined,
  offerIdentifier: undefined,
  isActive: undefined,
};

const SUBSCRIPTION_OPTIONS: TransactionsRow[] = [
  DEFAULT_SUBSCRIPTION_OPTION,
  {
    originalTransactionId: -1,
    transactionId: -1,
    productId: 'com.jonathanxakellis.hound.twofamilymemberstwodogs.monthly',
    purchaseDate: DEFAULT_SUBSCRIPTION_PURCHASE_DATE,
    expiresDate: DEFAULT_SUBSCRIPTION_EXPIRES_DATE,
    numberOfFamilyMembers: 2,
    autoRenewStatus: 1,
    autoRenewProductId: 'com.jonathanxakellis.hound.twofamilymemberstwodogs.monthly',
    revocationReason: undefined,
    offerIdentifier: undefined,
    isActive: undefined,
  },
  {
    originalTransactionId: -1,
    transactionId: -1,
    productId: 'com.jonathanxakellis.hound.fourfamilymembersfourdogs.monthly',
    purchaseDate: DEFAULT_SUBSCRIPTION_PURCHASE_DATE,
    expiresDate: DEFAULT_SUBSCRIPTION_EXPIRES_DATE,
    numberOfFamilyMembers: 4,
    autoRenewStatus: 1,
    autoRenewProductId: 'com.jonathanxakellis.hound.fourfamilymembersfourdogs.monthly',
    revocationReason: undefined,
    offerIdentifier: undefined,
    isActive: undefined,
  },
  {
    originalTransactionId: -1,
    transactionId: -1,
    productId: 'com.jonathanxakellis.hound.sixfamilymemberssixdogs.monthly',
    purchaseDate: DEFAULT_SUBSCRIPTION_PURCHASE_DATE,
    expiresDate: DEFAULT_SUBSCRIPTION_EXPIRES_DATE,
    numberOfFamilyMembers: 6,
    autoRenewStatus: 1,
    autoRenewProductId: 'com.jonathanxakellis.hound.sixfamilymemberssixdogs.monthly',
    revocationReason: undefined,
    offerIdentifier: undefined,
    isActive: undefined,
  },
  {
    originalTransactionId: -1,
    transactionId: -1,
    productId: 'com.jonathanxakellis.hound.tenfamilymemberstendogs.monthly',
    purchaseDate: DEFAULT_SUBSCRIPTION_PURCHASE_DATE,
    expiresDate: DEFAULT_SUBSCRIPTION_EXPIRES_DATE,
    numberOfFamilyMembers: 10,
    autoRenewStatus: 1,
    autoRenewProductId: 'com.jonathanxakellis.hound.tenfamilymemberstendogs.monthly',
    revocationReason: undefined,
    offerIdentifier: undefined,
    isActive: undefined,
  },
  {
    originalTransactionId: -1,
    transactionId: -1,
    productId: 'com.jonathanxakellis.hound.sixfamilymembers.onemonth',
    purchaseDate: DEFAULT_SUBSCRIPTION_PURCHASE_DATE,
    expiresDate: DEFAULT_SUBSCRIPTION_EXPIRES_DATE,
    numberOfFamilyMembers: 6,
    autoRenewStatus: 1,
    autoRenewProductId: 'com.jonathanxakellis.hound.sixfamilymembers.onemonth',
    revocationReason: undefined,
    offerIdentifier: undefined,
    isActive: undefined,
  },
  {
    originalTransactionId: -1,
    transactionId: -1,
    productId: 'com.jonathanxakellis.hound.sixfamilymembers.sixmonth',
    purchaseDate: DEFAULT_SUBSCRIPTION_PURCHASE_DATE,
    expiresDate: DEFAULT_SUBSCRIPTION_EXPIRES_DATE,
    numberOfFamilyMembers: 6,
    autoRenewStatus: 1,
    autoRenewProductId: 'com.jonathanxakellis.hound.sixfamilymembers.sixmonth',
    revocationReason: undefined,
    offerIdentifier: undefined,
    isActive: undefined,
  },
  {
    originalTransactionId: -1,
    transactionId: -1,
    productId: 'com.jonathanxakellis.hound.sixfamilymembers.oneyear',
    purchaseDate: DEFAULT_SUBSCRIPTION_PURCHASE_DATE,
    expiresDate: DEFAULT_SUBSCRIPTION_EXPIRES_DATE,
    numberOfFamilyMembers: 6,
    autoRenewStatus: 1,
    autoRenewProductId: 'com.jonathanxakellis.hound.sixfamilymembers.oneyear',
    revocationReason: undefined,
    offerIdentifier: undefined,
    isActive: undefined,
  },
];

const SUBSCRIPTION = {
  DEFAULT_SUBSCRIPTION_PRODUCT_ID,
  DEFAULT_SUBSCRIPTION_NUMBER_OF_FAMILY_MEMBERS,
  DEFAULT_SUBSCRIPTION_OPTION,
  SUBSCRIPTION_OPTIONS,
};

export {
  SERVER,
  HTTP_STATUS,
  LIMIT,
  NOTIFICATION,
  DURATION,
  LENGTH,
  SUBSCRIPTION,
};
