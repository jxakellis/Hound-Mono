import { OAuth2Client } from 'google-auth-library';
import { ENV } from '../../../main/config/env.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';

const oauthClient = new OAuth2Client(ENV.GID_CLIENT_ID);

// Return minimal identity you care about
export interface GoogleIdentity {
  sub: string;
  email?: string;
  emailVerified?: boolean;
  givenName?: string;
  familyName?: string;
}

export async function verifyGoogleIdToken(idToken: string): Promise<GoogleIdentity> {
  const ticket = await oauthClient.verifyIdToken({
    idToken,
    audience: ENV.GID_CLIENT_ID,
  });

  const payload = ticket.getPayload();
  if (payload === undefined || payload === null) {
    throw new HoundError('Invalid Google token payload', verifyGoogleIdToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  // Extra hardening beyond the library’s checks
  const { iss } = payload;
  if (iss !== 'accounts.google.com' && iss !== 'https://accounts.google.com') {
    throw new HoundError(`Unexpected Google token issuer: ${iss}`, verifyGoogleIdToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  const nowSec = Math.floor(Date.now() / 1000);
  if (typeof payload.exp !== 'number' || payload.exp <= nowSec) {
    throw new HoundError('Google token expired', verifyGoogleIdToken, ERROR_CODES.PERMISSION.TOKEN.EXPIRED);
  }

  if (payload.sub === undefined || payload.sub === null) {
    throw new HoundError('Google token missing sub', verifyGoogleIdToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  return {
    sub: payload.sub,
    email: payload.email,
    emailVerified: payload.email_verified,
    givenName: payload.given_name,
    familyName: payload.family_name,
  };
}
