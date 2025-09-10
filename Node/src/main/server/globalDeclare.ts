import { type PoolConnection } from 'mysql2';
import { type TransactionsRow } from '../types/rows/TransactionsRow.js';
import type { StringKeyDict } from '../types/StringKeyDict.js';
import type { DogsRow } from '../types/rows/DogsRow.js';
import type { DogLogsRow } from '../types/rows/DogLogsRow.js';
import type { DogRemindersRow } from '../types/rows/DogRemindersRow.js';
import type { DogTriggersRow } from '../types/rows/DogTriggersRow.js';
import type { SuccessBodyType } from '../types/ResponseBodyType.js';
import type { DogContactsRow } from '../types/rows/DogContactsRow.js';

declare global {
    interface Error {
        houndDeclarationCode?: string;
    }
}

declare module 'express-serve-static-core' {
    export interface Locals {
        hound: {
            requestId?: number
            databaseConnection?: PoolConnection
            hasActiveDatabaseTransaction: boolean
            numberOfQueries?: number
            authenticated: {
                authUserId?: string
                authFamilyId?: string
                authFamilyActiveSubscription?: TransactionsRow,
                authDogs: { authDog: DogsRow, unauthNewDogDict: (StringKeyDict | undefined) }[]
                authLogs: { authLog: DogLogsRow, unauthNewLogDict: (StringKeyDict | undefined) }[]
                authReminders: { authReminder: DogRemindersRow, unauthNewReminderDict: (StringKeyDict | undefined) }[]
                authTriggers: { authTrigger: DogTriggersRow, unauthNewTriggerDict: (StringKeyDict | undefined) }[]
                authContacts: { authContact: DogContactsRow, unauthNewContactDict: (StringKeyDict | undefined) }[]
            },
            unauthenticated: {
                unauthDogsDict: StringKeyDict[]
                unauthLogsDict: StringKeyDict[]
                unauthRemindersDict: StringKeyDict[]
                unauthTriggersDict: StringKeyDict[]
                unauthContactsDict: StringKeyDict[]
                unauthSurveyFeedbackDict: StringKeyDict
            }
            hasSentResponse: boolean
            sendSuccessResponse(body: SuccessBodyType, status?: number): Promise<void>
            sendFailureResponse(error?: unknown, status?: number): Promise<void>
        }
    }
}

declare global {
    interface Array<T> {
        safeIndex(index: number): T | undefined;
    }
}

// eslint-disable-next-line no-extend-native
Array.prototype.safeIndex = function safeIndex<T>(index: number): T | undefined {
  return this[index];
};

export {};
