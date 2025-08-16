import { type TransactionsRow } from '../types/rows/TransactionsRow.js';

const SERVER = {
  // App versions of the iOS Hound app that work properly with the server.
  // A version would be depreciated if an endpoint path is changed or endpoint data return format is changed
  COMPATIBLE_IOS_APP_VERSIONS: ['4.1.0', '4.2.0'],
  LATEST_IOS_APP_VERSION: '4.2.0',
};

const LIMIT = {
  /// If we have too many jobs scheduled at once, it could slow performance.
  // Additionally, there could be uncaught jobs getting duplicated that won't get noticed with a high limit
  NUMBER_OF_SCHEDULED_JOBS_ALLOWED: 1000000,
  // A user can have <= the number listed below of logs for each dog. E.g. if 100,000 then the family can have <= 100,000 logs per dog
  // IMPORTANT: If you modify this value, change the value on Hound app's DogConstant
  NUMBER_OF_LOGS_PER_DOG: 100000,
  // TODO EFFICENCY when checking this limit, instead of querying all logs/remidners for a given dog/family/whatever, we should only queyr the NUMBER of them that exist (and not the actual billion records)
  // A user can have <= the number listed below of reminders for each dog. E.g. if 10 then the family can have <= 10 reminders per dog
  // IMPORTANT: If you modify this value, change the value on Hound app's DogConstant
  NUMBER_OF_REMINDERS_PER_DOG: 100,
  // A user can have <= the number listed below of triggers for each dog. E.g. if 10 then the family can have <= 10 triggers per dog
  // IMPORTANT: If you modify this value, change the value on Hound app's DogConstant
  NUMBER_OF_TRIGGERS_PER_DOG: 25,
  // A family can have <= the number listed below of dogs. E.g. if 10 then the family can have <= 10 dogs
  // IMPORTANT: If you modify this value, change the value on Hound app's DogConstant
  NUMBER_OF_DOGS_PER_FAMILY: 10,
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
      // user terminated the Hound app (disabling their loud notifications)
      TERMINATE: 'NOTIFICATION_CATEGORY_USER_TERMINATE',
      // user was kicked from their family
      KICKED: 'NOTIFICATION_CATEGORY_USER_KICKED',
    },
    // for notifications about a family's status
    FAMILY: {
      // Family member joined the family
      JOIN: 'NOTIFICATION_CATEGORY_FAMILY_JOIN',
      // Family member left the family
      LEAVE: 'NOTIFICATION_CATEGORY_FAMILY_LEAVE',
      // Family member locked the family
      LOCK: 'NOTIFICATION_CATEGORY_FAMILY_LOCK',
    },
    // for notifications about logs
    LOG: {
      /*
       NOTE: If you add more categories for this section, you will have to update the rest of the Hound code to recognize this.
       Components specific rely upon checking for LOG.CREATED exactly instead of checking for LOG.*
      */
      // Family member created a log of care
      CREATED: 'NOTIFICATION_CATEGORY_LOG_CREATED',
      // Family member liked a log
      LIKED: 'NOTIFICATION_CATEGORY_LOG_LIKED',
    },
    // for notifications about reminder's alarms
    REMINDER: {
      /*
       NOTE: If you add more categories for this section, you will have to update the rest of the Hound code to recognize this.
       Components specific rely upon checking for REMINDER.ALARM exactly instead of checking for REMINDER.*
      */
      ALARM: 'NOTIFICATION_CATEGORY_REMINDER_ALARM',
    },
  },
};

const DEFAULT_SUBSCRIPTION_USER_ID = '0123456789012345678901234567890123456789012345678901234567890123';
const DEFAULT_SUBSCRIPTION_PURCHASE_DATE = new Date('0000-01-01T00:00:00+0000');
const DEFAULT_SUBSCRIPTION_EXPIRES_DATE = new Date('3000-01-01T00:00:00+0000');
const DEFAULT_SUBSCRIPTION_PRODUCT_ID = 'com.jonathanxakellis.hound.default';
const DEFAULT_SUBSCRIPTION_NUMBER_OF_FAMILY_MEMBERS = 1;

const SUBSCRIPTIONS: TransactionsRow[] = [
  {
    userId: DEFAULT_SUBSCRIPTION_USER_ID,
    transactionId: -1,
    productId: DEFAULT_SUBSCRIPTION_PRODUCT_ID,
    purchaseDate: DEFAULT_SUBSCRIPTION_PURCHASE_DATE,
    expiresDate: DEFAULT_SUBSCRIPTION_EXPIRES_DATE,
    numberOfFamilyMembers: DEFAULT_SUBSCRIPTION_NUMBER_OF_FAMILY_MEMBERS,
    autoRenewStatus: 1,
    autoRenewProductId: DEFAULT_SUBSCRIPTION_PRODUCT_ID,
    revocationReason: undefined,
    offerIdentifier: undefined,
  },
  {
    userId: DEFAULT_SUBSCRIPTION_USER_ID,
    transactionId: -1,
    productId: 'com.jonathanxakellis.hound.twofamilymemberstwodogs.monthly',
    purchaseDate: DEFAULT_SUBSCRIPTION_PURCHASE_DATE,
    expiresDate: DEFAULT_SUBSCRIPTION_EXPIRES_DATE,
    numberOfFamilyMembers: 2,
    autoRenewStatus: 1,
    autoRenewProductId: 'com.jonathanxakellis.hound.twofamilymemberstwodogs.monthly',
    revocationReason: undefined,
    offerIdentifier: undefined,
  },
  {
    userId: DEFAULT_SUBSCRIPTION_USER_ID,
    transactionId: -1,
    productId: 'com.jonathanxakellis.hound.fourfamilymembersfourdogs.monthly',
    purchaseDate: DEFAULT_SUBSCRIPTION_PURCHASE_DATE,
    expiresDate: DEFAULT_SUBSCRIPTION_EXPIRES_DATE,
    numberOfFamilyMembers: 4,
    autoRenewStatus: 1,
    autoRenewProductId: 'com.jonathanxakellis.hound.fourfamilymembersfourdogs.monthly',
    revocationReason: undefined,
    offerIdentifier: undefined,
  },
  {
    userId: DEFAULT_SUBSCRIPTION_USER_ID,
    transactionId: -1,
    productId: 'com.jonathanxakellis.hound.sixfamilymemberssixdogs.monthly',
    purchaseDate: DEFAULT_SUBSCRIPTION_PURCHASE_DATE,
    expiresDate: DEFAULT_SUBSCRIPTION_EXPIRES_DATE,
    numberOfFamilyMembers: 6,
    autoRenewStatus: 1,
    autoRenewProductId: 'com.jonathanxakellis.hound.sixfamilymemberssixdogs.monthly',
    revocationReason: undefined,
    offerIdentifier: undefined,
  },
  {
    userId: DEFAULT_SUBSCRIPTION_USER_ID,
    transactionId: -1,
    productId: 'com.jonathanxakellis.hound.tenfamilymemberstendogs.monthly',
    purchaseDate: DEFAULT_SUBSCRIPTION_PURCHASE_DATE,
    expiresDate: DEFAULT_SUBSCRIPTION_EXPIRES_DATE,
    numberOfFamilyMembers: 10,
    autoRenewStatus: 1,
    autoRenewProductId: 'com.jonathanxakellis.hound.tenfamilymemberstendogs.monthly',
    revocationReason: undefined,
    offerIdentifier: undefined,
  },
  {
    userId: DEFAULT_SUBSCRIPTION_USER_ID,
    transactionId: -1,
    productId: 'com.jonathanxakellis.hound.sixfamilymembers.onemonth',
    purchaseDate: DEFAULT_SUBSCRIPTION_PURCHASE_DATE,
    expiresDate: DEFAULT_SUBSCRIPTION_EXPIRES_DATE,
    numberOfFamilyMembers: 6,
    autoRenewStatus: 1,
    autoRenewProductId: 'com.jonathanxakellis.hound.sixfamilymembers.onemonth',
    revocationReason: undefined,
    offerIdentifier: undefined,
  },
  {
    userId: DEFAULT_SUBSCRIPTION_USER_ID,
    transactionId: -1,
    productId: 'com.jonathanxakellis.hound.sixfamilymembers.sixmonth',
    purchaseDate: DEFAULT_SUBSCRIPTION_PURCHASE_DATE,
    expiresDate: DEFAULT_SUBSCRIPTION_EXPIRES_DATE,
    numberOfFamilyMembers: 6,
    autoRenewStatus: 1,
    autoRenewProductId: 'com.jonathanxakellis.hound.sixfamilymembers.sixmonth',
    revocationReason: undefined,
    offerIdentifier: undefined,
  },
  {
    userId: DEFAULT_SUBSCRIPTION_USER_ID,
    transactionId: -1,
    productId: 'com.jonathanxakellis.hound.sixfamilymembers.oneyear',
    purchaseDate: DEFAULT_SUBSCRIPTION_PURCHASE_DATE,
    expiresDate: DEFAULT_SUBSCRIPTION_EXPIRES_DATE,
    numberOfFamilyMembers: 6,
    autoRenewStatus: 1,
    autoRenewProductId: 'com.jonathanxakellis.hound.sixfamilymembers.oneyear',
    revocationReason: undefined,
    offerIdentifier: undefined,
  },
];

const SUBSCRIPTION = {
  DEFAULT_SUBSCRIPTION_PRODUCT_ID,
  DEFAULT_SUBSCRIPTION_NUMBER_OF_FAMILY_MEMBERS,
  // The in app purchase offerings for subscriptions (default indicates free / no payment)
  SUBSCRIPTIONS,
};

export {
  SERVER, LIMIT, NOTIFICATION, SUBSCRIPTION,
};
