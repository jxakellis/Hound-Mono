import https from 'https';
import jwt from 'jsonwebtoken';
import { KEYUTIL, KJUR, RSAKey } from 'jsrsasign';
import { ENV } from '../../../main/config/env.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { HTTP_STATUS } from '../../../main/config/constants.js';
import {
  formatArray, formatBoolean, formatDict, formatNumber, formatUnknownString,
} from '../../../main/format/formatObject.js';

export interface AppleIdentity {
  sub: string;
  email?: string;
  emailVerified?: boolean;
}

type AppleJwk = {
  kty: 'RSA';
  kid: string;
  n: string;
  e: string;
  alg?: string;
  use?: string;
};

let cachedAppleKeys: { keys: Array<AppleJwk> } | undefined;
let cachedAppleKeysFetchedAt = 0;

function formatAppleJwk(raw?: unknown): AppleJwk | undefined {
  const dict = formatDict(raw);
  if (dict === undefined || dict === null) {
    return undefined;
  }
  const kty = formatUnknownString(dict['kty']);
  const kid = formatUnknownString(dict['kid']);
  const n = formatUnknownString(dict['n']);
  const e = formatUnknownString(dict['e']);
  const alg = formatUnknownString(dict['alg']);
  const use = formatUnknownString(dict['use']);
  if (kty !== 'RSA' || kid === undefined || kid === null || n === undefined || n === null || e === undefined || e === null) {
    return undefined;
  }
  const jwk: AppleJwk = {
    kty: 'RSA',
    kid,
    n,
    e,
  };
  if (alg !== undefined && alg !== null) {
    jwk.alg = alg;
  }
  if (use !== undefined && use !== null) {
    jwk.use = use;
  }
  return jwk;
}

async function fetchAppleKeys(): Promise<{ keys: Array<AppleJwk> }> {
  if (cachedAppleKeys !== undefined && cachedAppleKeys !== null && Date.now() - cachedAppleKeysFetchedAt < ENV.DB_CACHE_APPLE_KEYS_TTL_MS) {
    return cachedAppleKeys;
  }
  return new Promise((resolve, reject) => {
    https
      .get('https://appleid.apple.com/auth/keys', (res) => {
        const { statusCode } = res;
        if (statusCode !== HTTP_STATUS.SUCCESS) {
          res.resume();
          reject(new HoundError('Unable to fetch Apple ID keys', fetchAppleKeys, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD));
          return;
        }
        let data = '';
        res.on('data', (chunk) => {
          data += chunk;
        });
        res.on('end', () => {
          try {
            const parsed = formatDict(JSON.parse(data));
            const rawKeys = formatArray(parsed?.['keys']);
            if (parsed === undefined || parsed === null || rawKeys === undefined || rawKeys === null) {
              throw new Error('keys missing');
            }
            const keys: AppleJwk[] = [];
            rawKeys.forEach((key) => {
              const formatted = formatAppleJwk(key);
              if (formatted !== undefined && formatted !== null) {
                keys.push(formatted);
              }
            });
            if (keys.length === 0) {
              throw new Error('no valid keys');
            }
            const json = { keys };
            cachedAppleKeys = json;
            cachedAppleKeysFetchedAt = Date.now();
            resolve(json);
          }
          catch (err) {
            reject(new HoundError('Unable to parse Apple ID keys', fetchAppleKeys, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD, err));
          }
        });
      })
      .on('error', (err) => {
        reject(new HoundError('Unable to fetch Apple ID keys', fetchAppleKeys, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD, err));
      });
  });
}

export async function verifyAppleIdToken(idToken: string): Promise<AppleIdentity> {
  const decoded = jwt.decode(idToken, { complete: true });
  if (decoded === null || decoded === undefined) {
    throw new HoundError('Invalid Apple token payload', verifyAppleIdToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  const { kid } = decoded.header;
  const { alg } = decoded.header;
  if (alg !== 'RS256') {
    throw new HoundError('Unexpected Apple token algorithm', verifyAppleIdToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  let jwks;
  try {
    jwks = await fetchAppleKeys();
  }
  catch (error) {
    throw error instanceof HoundError
      ? error
      : new HoundError('Unable to fetch Apple ID keys', verifyAppleIdToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD, error);
  }
  const jwk = jwks.keys.find((k) => k['kid'] === kid);
  if (jwk === undefined || jwk === null) {
    throw new HoundError('Invalid Apple ID token', verifyAppleIdToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  const publicKeyCandidate = KEYUTIL.getKey(jwk);
  if (!(publicKeyCandidate instanceof RSAKey)) {
    throw new HoundError('Invalid Apple ID key', verifyAppleIdToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }
  const valid = KJUR.jws.JWS.verify(idToken, publicKeyCandidate, [alg]);
  if (valid === false) {
    throw new HoundError('Invalid Apple ID token', verifyAppleIdToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  const payload = formatDict(decoded.payload);
  if (payload === undefined || payload === null) {
    throw new HoundError('Invalid Apple token payload', verifyAppleIdToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }
  if (payload['iss'] !== 'https://appleid.apple.com') {
    throw new HoundError('Unexpected Apple token issuer', verifyAppleIdToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  if (payload['aud'] !== ENV.APP_BUNDLE_ID) {
    throw new HoundError('Unexpected Apple token audience', verifyAppleIdToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  const nowSec = Math.floor(Date.now() / 1000);
  const exp = formatNumber(payload['exp']);
  if (exp === undefined || exp === null || exp <= nowSec) {
    // don't pass ERROR_CODES.PERMISSION.TOKEN.EXPIRED
    // this isn't that the hound token expired, but that the underlying idToken has expired
    // Thus, the user needs to sign in again with their provider to get a new 3rd party idtoken
    throw new HoundError('Apple token expired', verifyAppleIdToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  const sub = formatUnknownString(payload['sub']);
  if (sub === undefined || sub === null) {
    throw new HoundError('Apple token missing sub', verifyAppleIdToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  const email = formatUnknownString(payload['email']);
  const emailVerified = formatBoolean(payload['email_verified']);

  return {
    sub,
    email,
    emailVerified,
  };
}
