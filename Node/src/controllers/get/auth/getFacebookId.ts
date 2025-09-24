import { ENV } from '../../../main/config/env.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { formatNumber, formatUnknownString } from '../../../main/format/formatObject.js';

const FACEBOOK_GRAPH_BASE_URL = 'https://graph.facebook.com';
const FACEBOOK_GRAPH_VERSION = 'v19.0';
const FACEBOOK_GRAPH_TIMEOUT_MS = 5000;
const FACEBOOK_PROFILE_FIELDS = 'id,email,first_name,last_name';

type FacebookDebugResponse = {
    data?: {
        app_id?: string
        user_id?: string
        is_valid?: boolean
        expires_at?: number
    }
};

type FacebookProfileResponse = {
    id?: string
    email?: string
    first_name?: string
    last_name?: string
};

type FacebookErrorResponse = {
    error?: {
        message?: string
    }
};

export interface FacebookIdentity {
  sub: string
  email?: string
  emailVerified?: boolean
  givenName?: string
  familyName?: string
}

function buildGraphUrl(endpoint: string, params: Record<string, string>): URL {
  const url = new URL(`${FACEBOOK_GRAPH_BASE_URL}/${FACEBOOK_GRAPH_VERSION}/${endpoint}`);
  Object.entries(params).forEach(([key, value]) => {
    url.searchParams.append(key, value);
  });
  return url;
}

async function fetchDebugInformation(
  accessToken: string,
): Promise<FacebookDebugResponse> {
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
      const message = (json as FacebookErrorResponse).error?.message ?? 'Invalid Facebook token';
      throw new HoundError(message, fetchDebugInformation, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
    }

    return json as FacebookDebugResponse;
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
      return await response.json() as FacebookProfileResponse;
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
  const debugResponse = await fetchDebugInformation(accessToken);
  const debugData = debugResponse.data;

  if (debugData === undefined || debugData === null) {
    throw new HoundError('Invalid Facebook token payload', verifyFacebookAccessToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  if (debugData.is_valid !== true) {
    throw new HoundError('Facebook token marked invalid', verifyFacebookAccessToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  if (debugData.app_id !== ENV.FB_APP_ID) {
    throw new HoundError('Unexpected Facebook app identifier', verifyFacebookAccessToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  const userId = debugData.user_id;
  if (userId === undefined || userId === null) {
    throw new HoundError('Facebook token missing user identifier', verifyFacebookAccessToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
  }

  const expiresAt = formatNumber(debugData.expires_at);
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

  const profile = await fetchProfile(accessToken);
  if (profile !== undefined && profile !== null) {
    if (profile.id !== undefined && profile.id !== null && profile.id !== userId) {
      throw new HoundError('Facebook profile user identifier mismatch', verifyFacebookAccessToken, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD);
    }

    email = formatUnknownString(profile.email);
    givenName = formatUnknownString(profile.first_name);
    familyName = formatUnknownString(profile.last_name);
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
