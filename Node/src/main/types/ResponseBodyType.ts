import type { StringKeyDict } from './StringKeyDict.js';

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
