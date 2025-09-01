import crypto from 'crypto';
import jwt from 'jsonwebtoken';
import { formatDict, formatUnknownString } from '../../format/formatObject.js';
import { ENV } from '../../config/env.js';
import { DURATION } from '../../config/constants.js';

const refreshTokenColumns = `
rt.refreshTokenId,
rt.userId,
rt.tokenHash,
rt.createdAt,
rt.expiresAt,
rt.revokedAt,
rt.replacedBy
`;

type RefreshTokenRow = {
    // NOTE: database booleans (tinyint(1)) are returned as 0 or 1 numbers, not booleans. therefore, we have to use number instead of boolean
    refreshTokenId: string;
    userId: string;
    tokenHash: string;
    createdAt: Date;
    expiresAt: Date;
    revokedAt?: Date;
    replacedBy?: string;
};

function signUserIdToAccessToken(userId: string): string {
  const options: jwt.SignOptions = {
    algorithm: 'HS256',
    // this should be a "ms.StringValue" but that type isn't exported to cast to
    expiresIn: ENV.HOUND_ACCESS_TOKEN_EXPIRES_IN_SECS,
    issuer: 'hound',
    audience: ENV.APP_BUNDLE_ID,
  };
  return jwt.sign(
    { userId },
    ENV.HOUND_JWT_SECRET,
    options,
  );
}

function extractUserIdFromAccessToken(token: string): string | undefined {
  try {
    const decoded = jwt.verify(token, ENV.HOUND_JWT_SECRET, {
      issuer: 'hound',
      audience: ENV.APP_BUNDLE_ID,
    });
    const dict = formatDict(decoded);
    const userId = formatUnknownString(dict?.['userId']);
    return userId;
  }
  catch (error) {
    return undefined;
  }
}

function generateRefreshTokenString(): string {
  return `${crypto.randomUUID()}${crypto.randomUUID()}`;
}

function hashRefreshToken(token: string): string {
  return crypto.createHash('sha256').update(token).digest('hex');
}

export {
  type RefreshTokenRow,
  refreshTokenColumns,
  signUserIdToAccessToken,
  extractUserIdFromAccessToken,
  generateRefreshTokenString,
  hashRefreshToken,
};
