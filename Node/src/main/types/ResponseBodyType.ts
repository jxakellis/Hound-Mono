type ResponseBodyType = {
    message: string
    code: string
    sourceFunctions: string
    name: string
    stack: undefined
    debugInfo: undefined
    // THE RESPONSE SHOULD NEVER INCLUDE THE STACK. THAT IS CONFIDENTIAL
    requestId?: number
} | {
    result: unknown
    requestId?: number
};

export { type ResponseBodyType };
