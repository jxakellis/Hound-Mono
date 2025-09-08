import { OAuth2Client } from 'google-auth-library';
import { ENV } from '../../../main/config/env.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { formatNumber } from '../../../main/format/formatObject.js';

const oauthClient = new OAuth2Client();

export interface GoogleIdentity {
  sub: string;
  email?: string;
  emailVerified?: boolean;
  givenName?: string;
  familyName?: string;
}

export async function verifyGoogleIdToken(idToken: string): Promise<GoogleIdentity> {
  let ticket;
  try {
    ticket = await oauthClient.verifyIdToken({
      idToken,
      audience: [ENV.GID_CLIENT_ID, ENV.GID_SERVER_CLIENT_ID],
    });
  }
  catch (error) {
    throw new HoundError('Invalid Google ID token', verifyGoogleIdToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD, error);
  }

  const payload = ticket.getPayload();
  if (payload === undefined || payload === null) {
    throw new HoundError('Invalid Google token payload', verifyGoogleIdToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  if (payload.aud !== ENV.GID_CLIENT_ID && payload.aud !== ENV.GID_SERVER_CLIENT_ID) {
    throw new HoundError('Unexpected Google token audience', verifyGoogleIdToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  // Extra hardening beyond the library’s checks
  const { iss } = payload;
  if (iss !== 'accounts.google.com' && iss !== 'https://accounts.google.com') {
    throw new HoundError(`Unexpected Google token issuer: ${iss}`, verifyGoogleIdToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  const nowSec = Math.floor(Date.now() / 1000);
  const exp = formatNumber(payload.exp);
  if (exp === undefined || exp === null || exp <= nowSec) {
    // don't pass ERROR_CODES.PERMISSION.TOKEN.EXPIRED
    // this isn't that the hound token expired, but that the underlying idToken has expired
    // Thus, the user needs to sign in again with their provider to get a new 3rd party idtoken
    throw new HoundError('Google token expired', verifyGoogleIdToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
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
