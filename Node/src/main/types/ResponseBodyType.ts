import type { StringKeyDict } from './StringKeyDict.js';

type SuccessBodyType = {
    data: StringKeyDict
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
}

export { type SuccessBodyType, type ResponseBodyType };
