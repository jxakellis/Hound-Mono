const ERROR_CODES = {
  GENERAL: {
    APP_VERSION_OUTDATED: { RAW: 'ER_GENERAL_APP_VERSION_OUTDATED' },
    ENVIRONMENT_INVALID: { RAW: 'ER_GENERAL_ENVIRONMENT_INVALID' },
    PARSE_FORM_DATA_FAILED: { RAW: 'ER_GENERAL_PARSE_FORM_DATA_FAILED' },
    PARSE_JSON_FAILED: { RAW: 'ER_GENERAL_PARSE_JSON_FAILED' },
    POOL_CONNECTION_FAILED: { RAW: 'ER_GENERAL_POOL_CONNECTION_FAILED' },
    POOL_TRANSACTION_FAILED: { RAW: 'ER_GENERAL_POOL_TRANSACTION_FAILED' },
    APPLE_SERVER_FAILED: { RAW: 'ER_GENERAL_APPLE_SERVER_FAILED' },
    APPLE_SIGNED_PAYLOAD_NO_KEY_MATCH: { RAW: 'ER_GENERAL_APPLE_SIGNED_PAYLOAD_NO_KEY_MATCH' },
  },
  VALUE: {
    MISSING: { RAW: 'ER_VALUE_MISSING' },
    INVALID: { RAW: 'ER_VALUE_INVALID' },
  },
  PERMISSION: {
    NO: {
      USER: { RAW: 'ER_PERMISSION_NO_USER' },
      FAMILY: { RAW: 'ER_PERMISSION_NO_FAMILY' },
      DOG: { RAW: 'ER_PERMISSION_NO_DOG' },
      LOG: { RAW: 'ER_PERMISSION_NO_LOG' },
      REMINDER: { RAW: 'ER_PERMISSION_NO_REMINDER' },
      TRIGGER: { RAW: 'ER_PERMISSION_NO_TRIGGER' },
      CONTACT: { RAW: 'ER_PERMISSION_NO_CONTACT' },
    },
    INVALID: {
      FAMILY: { RAW: 'ER_PERMISSION_INVALID_FAMILY' },
      SESSION: { RAW: 'ER_PERMISSION_INVALID_SESSION' },
      SIGNIN_METHOD: { RAW: 'ER_PERMISSION_INVALID_SIGNIN_METHOD' },
    },
    TOKEN: {
      EXPIRED: { RAW: 'ER_PERMISSION_TOKEN_EXPIRED' },
    },
  },
  USER: {
    EMAIL_IN_USE: { RAW: 'ER_USER_EMAIL_IN_USE' },
    NAME_REQUIRED: { RAW: 'ER_USER_NAME_REQUIRED' },
  },
  FAMILY: {
    LIMIT: {
      FAMILY_MEMBER_TOO_LOW: { RAW: 'ER_FAMILY_LIMIT_FAMILY_MEMBER_TOO_LOW' },
      DOG_TOO_LOW: { RAW: 'ER_FAMILY_LIMIT_DOG_TOO_LOW' },
      LOG_TOO_LOW: { RAW: 'ER_FAMILY_LIMIT_LOG_TOO_LOW' },
      REMINDER_TOO_LOW: { RAW: 'ER_FAMILY_LIMIT_REMINDER_TOO_LOW' },
      TRIGGER_TOO_LOW: { RAW: 'ER_FAMILY_LIMIT_TRIGGER_TOO_LOW' },
      FAMILY_MEMBER_EXCEEDED: { RAW: 'ER_FAMILY_LIMIT_FAMILY_MEMBER_EXCEEDED' },
    },
    DELETED: {
      DOG: { RAW: 'ER_FAMILY_DELETED_DOG' },
      LOG: { RAW: 'ER_FAMILY_DELETED_LOG' },
      REMINDER: { RAW: 'ER_FAMILY_DELETED_REMINDER' },
      TRIGGER: { RAW: 'ER_FAMILY_DELETED_TRIGGER' },
      CONTACT: { RAW: 'ER_FAMILY_DELETED_CONTACT' },
    },
    JOIN: {
      FAMILY_CODE_INVALID: { RAW: 'ER_FAMILY_JOIN_FAMILY_CODE_INVALID' },
      FAMILY_LOCKED: { RAW: 'ER_FAMILY_JOIN_FAMILY_LOCKED' },
      IN_FAMILY_ALREADY: { RAW: 'ER_FAMILY_JOIN_IN_FAMILY_ALREADY' },
    },
    LEAVE: {
      SUBSCRIPTION_ACTIVE: { RAW: 'ER_FAMILY_LEAVE_SUBSCRIPTION_ACTIVE' },
      STILL_FAMILY_MEMBERS: { RAW: 'ER_FAMILY_LEAVE_STILL_FAMILY_MEMBERS' },
    },
    SUBSCRIPTION: {
      DIFFERENT_ACCOUNT: { RAW: 'ER_FAMILY_SUBSCRIPTION_DIFFERENT_ACCOUNT' },
    },
  },
};

class HoundError extends Error {
  sourceFunctions: (string[] | undefined);

  debugInfo: (string | undefined);

  constructor(customMessage?: string, sourceFunction?: { name: string }, code?: { RAW: string }, rootError?: unknown, debugInfo?: string) {
    // We want the message to be the customMessage (if supplied), otherwise try to extract it fromError, otherwise result to default
    let message = customMessage;

    if (rootError !== undefined && rootError !== null && rootError instanceof Error) {
      if (message === undefined || message === null) {
        message = rootError.message;
      }
      else {
        message += `->APPENDING NEXT MESSAGE->${rootError.message}`;
      }
    }

    message = message ?? 'Unknown Message';

    super(message);

    this.houndDeclarationCode = code?.RAW;

    this.sourceFunctions = this.sourceFunctions ?? [];
    if (sourceFunction !== undefined && sourceFunction !== null) {
      this.sourceFunctions.push(sourceFunction?.name);
    }

    // Attempt to initialize this.debugInfo to debugInfo
    if (debugInfo !== undefined && debugInfo !== null) {
      if (this.debugInfo === undefined || this.debugInfo === null) {
        this.debugInfo = debugInfo;
      }
      else {
        this.debugInfo += `->APPENDING NEXT->${debugInfo}`;
      }
    }
    // debugInfo can be null, but thats fine

    // Attempt to set other parameters, using the parameters first, then fromError seconds if no value found
    if (rootError !== undefined && rootError !== null && rootError instanceof Error) {
      // code and sourceFunction are set by us. Therefore, our manual values take priority
      this.houndDeclarationCode = this.houndDeclarationCode ?? rootError.houndDeclarationCode;
      this.sourceFunctions.push(rootError.name);
      // cause, name, and stack aren't set by us. Therefore, override their values with fromError
      this.cause = rootError.cause;
      this.name = rootError.name;
      this.stack = rootError.stack;
    }
  }

  toJSON(): {code: string, message: string, sourceFunctions: string, stack: string, debugInfo?: string} {
    return {
      sourceFunctions: this.sourceFunctions?.toString() ?? 'Unknown Source Functions', // , 100),
      code: this.houndDeclarationCode ?? 'Unknown Code',
      // Remove all newlines, remove all carriage returns, and make all >1 length spaces into 1 length spaces
      message: this.message.replace('/\r?\n|\r/g', '').replace(/\s+/g, ' ') ?? 'Unknown Message',
      stack: this.stack ?? 'Unknown Stack',
      debugInfo: this.debugInfo,
    };
  }
}

export {
  ERROR_CODES, HoundError,
};
