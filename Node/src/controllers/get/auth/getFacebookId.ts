/* import { ENV } from '../../../main/config/env.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import {
  formatBoolean,
  formatDict,
  formatNumber,
  formatUnknownString,
} from '../../../main/format/formatObject.js';

const FACEBOOK_GRAPH_BASE_URL = 'https://graph.facebook.com';
const FACEBOOK_GRAPH_VERSION = 'v19.0';
const FACEBOOK_GRAPH_TIMEOUT_MS = 5000;
const FACEBOOK_PROFILE_FIELDS = 'id,email,first_name,last_name';
const MINIMUM_FACEBOOK_TOKEN_LENGTH = 1;

type FacebookDebugData = {
  appId?: string
  userId?: string
  isValid?: boolean
  expiresAt?: number
};

type FacebookProfileResponse = {
  id?: string
  email?: string
  firstName?: string
  lastName?: string
};

export interface FacebookIdentity {
  sub: string
  email?: string
  emailVerified?: boolean
  givenName?: string
  familyName?: string
}

function extractFacebookErrorMessage(payload: unknown): string | undefined {
  const root = formatDict(payload);
  if (root === undefined || root === null) {
    return undefined;
  }

  const error = formatDict(root['error']);
  if (error === undefined || error === null) {
    return undefined;
  }

  return formatUnknownString(error['message']);
}

function parseDebugData(payload: unknown): FacebookDebugData | undefined {
  const root = formatDict(payload);
  if (root === undefined || root === null) {
    return undefined;
  }

  const data = formatDict(root['data']);
  if (data === undefined || data === null) {
    return undefined;
  }

  const appId = formatUnknownString(data['app_id']);
  const userId = formatUnknownString(data['user_id']);
  const isValid = formatBoolean(data['is_valid']);
  const expiresAtRaw = formatNumber(data['expires_at']);

  let expiresAt: number | undefined;
  if (expiresAtRaw !== undefined && expiresAtRaw !== null) {
    const normalized = Math.floor(expiresAtRaw);
    expiresAt = Number.isFinite(normalized) ? normalized : undefined;
  }

  return {
    appId,
    userId,
    isValid,
    expiresAt,
  };
}

function parseProfileResponse(payload: unknown): FacebookProfileResponse | undefined {
  const root = formatDict(payload);
  if (root === undefined || root === null) {
    return undefined;
  }

  return {
    id: formatUnknownString(root['id']),
    email: formatUnknownString(root['email']),
    firstName: formatUnknownString(root['first_name']),
    lastName: formatUnknownString(root['last_name']),
  };
}

function buildGraphUrl(endpoint: string, params: Record<string, string>): URL {
  const url = new URL(`${FACEBOOK_GRAPH_BASE_URL}/${FACEBOOK_GRAPH_VERSION}/${endpoint}`);
  Object.entries(params).forEach(([key, value]) => {
    url.searchParams.append(key, value);
  });
  return url;
}

async function fetchDebugInformation(accessToken: string): Promise<FacebookDebugData | undefined> {
  const controller = new AbortController();
  const timeoutId = setTimeout(() => controller.abort(), FACEBOOK_GRAPH_TIMEOUT_MS);

  try {
    const url = buildGraphUrl('debug_token', {
      input_token: accessToken,
      access_token: `${ENV.FB_APP_ID}|${ENV.FB_APP_SECRET}`,
    });

    const response = await fetch(url, { signal: controller.signal });
    let json: unknown;
    try {
      json = await response.json();
    }
    catch (error) {
      throw new HoundError('Unable to parse Facebook debug token response', fetchDebugInformation, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD, error);
    }

    if (!response.ok) {
      const message = extractFacebookErrorMessage(json) ?? 'Invalid Facebook token';
      throw new HoundError(message, fetchDebugInformation, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
    }

    return parseDebugData(json);
  }
  catch (error) {
    if (error instanceof HoundError) {
      throw error;
    }
    throw new HoundError('Unable to reach Facebook Graph API', fetchDebugInformation, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD, error);
  }
  finally {
    clearTimeout(timeoutId);
  }
}

async function fetchProfile(accessToken: string): Promise<FacebookProfileResponse | undefined> {
  const controller = new AbortController();
  const timeoutId = setTimeout(() => controller.abort(), FACEBOOK_GRAPH_TIMEOUT_MS);

  try {
    const url = buildGraphUrl('me', {
      fields: FACEBOOK_PROFILE_FIELDS,
      access_token: accessToken,
    });

    const response = await fetch(url, { signal: controller.signal });
    if (!response.ok) {
      return undefined;
    }

    try {
      const payload = await response.json();
      return parseProfileResponse(payload);
    }
    catch {
      return undefined;
    }
  }
  catch {
    return undefined;
  }
  finally {
    clearTimeout(timeoutId);
  }
}

export async function verifyFacebookAccessToken(accessToken: string): Promise<FacebookIdentity> {
  const normalizedToken = accessToken.trim();
  if (normalizedToken.length < MINIMUM_FACEBOOK_TOKEN_LENGTH) {
    throw new HoundError('Facebook token missing', verifyFacebookAccessToken, ERROR_CODES.VALUE.MISSING);
  }

  const debugData = await fetchDebugInformation(normalizedToken);

  if (debugData === undefined) {
    throw new HoundError('Invalid Facebook token payload', verifyFacebookAccessToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  if (debugData.isValid !== true) {
    throw new HoundError('Facebook token marked invalid', verifyFacebookAccessToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  if (debugData.appId !== ENV.FB_APP_ID) {
    throw new HoundError('Unexpected Facebook app identifier', verifyFacebookAccessToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  const { userId, expiresAt } = debugData;
  if (userId === undefined || userId === null) {
    throw new HoundError('Facebook token missing user identifier', verifyFacebookAccessToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  if (expiresAt !== undefined && expiresAt !== null) {
    const nowSeconds = Math.floor(Date.now() / 1000);
    if (expiresAt <= nowSeconds) {
      throw new HoundError('Facebook token expired', verifyFacebookAccessToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
    }
  }

  let email: string | undefined;
  let emailVerified = false;
  let givenName: string | undefined;
  let familyName: string | undefined;

  const profile = await fetchProfile(normalizedToken);
  if (profile !== undefined && profile !== null) {
    if (profile.id !== undefined && profile.id !== null && profile.id !== userId) {
      throw new HoundError('Facebook profile user identifier mismatch', verifyFacebookAccessToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
    }

    email = formatUnknownString(profile.email);
    givenName = formatUnknownString(profile.firstName);
    familyName = formatUnknownString(profile.lastName);
    emailVerified = email !== undefined && email !== null;
  }

  return {
    sub: userId,
    email,
    emailVerified,
    givenName,
    familyName,
  };
}
 */
