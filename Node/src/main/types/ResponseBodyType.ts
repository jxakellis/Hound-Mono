import type { StringKeyDict } from './StringKeyDict.js';

// TODO FUTURE DEPREC <= 4.2.0 we can't fully depreciate this. we will have to still support formats to tell old users to update
// this means
//      We keep our existing/new format of { requestId, data: {}, error: {} }
//      then we add the only part of the legacy format we need { code: "ER_GENERAL_APP_VERSION_OUTDATED" }
//      then drop all other legacy shit { result, message, etc... }
//      so final will be { requestId, data: {}, error: {}, code: "ER_GENERAL_APP_VERSION_OUTDATED" }
type LegacyResponseBodyType = {
    message: string
    code: string
    sourceFunctions: string
    name: string
    stack: undefined
    debugInfo: undefined
} | {
    result: unknown
};

type SuccessBodyType = {
    data: StringKeyDict
    legacy: LegacyResponseBodyType
}

type ResponseBodyType = {
    // all
    requestId?: number
    // success
    data?: StringKeyDict
    // failure
    error?: {
        message: string
        code: string
        sourceFunctions: string
        name: string
        // make this explicity undefined so we dont accidently include it
        stack: undefined
        debugInfo: undefined
    }
} & LegacyResponseBodyType

export { type SuccessBodyType, type ResponseBodyType };
