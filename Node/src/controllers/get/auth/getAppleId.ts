import https from 'https';
import jwt from 'jsonwebtoken';
import { KJUR } from 'jsrsasign';
import { ENV } from '../../../main/config/env.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';

export interface AppleIdentity {
  sub: string;
  email?: string;
  emailVerified?: boolean;
}

async function fetchAppleKeys(): Promise<{ keys: Array<Record<string, string>> }> {
  return new Promise((resolve, reject) => {
    https.get('https://appleid.apple.com/auth/keys', (res) => {
      let data = '';
      res.on('data', (chunk) => {
        data += chunk;
      });
      res.on('end', () => {
        try {
          resolve(JSON.parse(data) as { keys: Array<Record<string, string>> });
        }
        catch (err) {
          reject(err);
        }
      });
    }).on('error', (err) => {
      reject(err);
    });
  });
}

export async function verifyAppleIdToken(idToken: string): Promise<AppleIdentity> {
  const decoded = jwt.decode(idToken, { complete: true });
  if (decoded === null || typeof decoded === 'string') {
    throw new HoundError('Invalid Apple token payload', verifyAppleIdToken, ERROR_CODES.PERMISSION.INVALID_SIGNIN_METHOD);
  }

  const kid = (decoded.header as Record<string, string>).kid;
  const alg = (decoded.header as Record<string, string>).alg;

  const jwks = await fetchAppleKeys();
  const jwk = jwks.keys.find((k) => k.kid === kid);
  if (jwk === undefined) {
    throw new HoundError('Invalid Apple ID token', verifyAppleIdToken, ERROR_CODES.PERMISSION.INVALID_SIGNIN_METHOD);
  }

  const valid = KJUR.jws.JWS.verify(idToken, jwk, [alg]);
  if (valid === false) {
    throw new HoundError('Invalid Apple ID token', verifyAppleIdToken, ERROR_CODES.PERMISSION.INVALID_SIGNIN_METHOD);
  }

  const payload = decoded.payload as Record<string, unknown>;

  if (payload.iss !== 'https://appleid.apple.com') {
    throw new HoundError('Unexpected Apple token issuer', verifyAppleIdToken, ERROR_CODES.PERMISSION.INVALID_SIGNIN_METHOD);
  }

  if (payload.aud !== ENV.APP_BUNDLE_ID) {
    throw new HoundError('Unexpected Apple token audience', verifyAppleIdToken, ERROR_CODES.PERMISSION.INVALID_SIGNIN_METHOD);
  }

  const nowSec = Math.floor(Date.now() / 1000);
  if (typeof payload.exp !== 'number' || payload.exp <= nowSec) {
    throw new HoundError('Apple token expired', verifyAppleIdToken, ERROR_CODES.PERMISSION.TOKEN.EXPIRED);
  }

  const sub = payload.sub;
  if (typeof sub !== 'string') {
    throw new HoundError('Apple token missing sub', verifyAppleIdToken, ERROR_CODES.PERMISSION.INVALID_SIGNIN_METHOD);
  }

  const email = payload.email as string | undefined;
  const emailVerified = payload.email_verified as boolean | undefined;

  return {
    sub,
    email,
    emailVerified,
  };
}