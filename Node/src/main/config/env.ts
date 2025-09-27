// src/config/env.ts
import 'dotenv/config';
import {
  cleanEnv, str, num, bool,
} from 'envalid';

/**
 * Normalize any PEM (private key or certificate) into RFC 7468-ish form:
 * - Accepts: single-line, literal "\n", or base64-encoded
 * - Ensures BEGIN/END lines are present and body is wrapped at 64 chars
 * - Adds trailing newline
 */
function normalizePem(raw: string, label: string): string {
  let s = raw.trim();

  // Expand literal "\n"
  if (s.includes('\\n')) s = s.replace(/\\n/g, '\n');

  // If it's all on one line with BEGIN/END stuck to body, insert newlines
  if (/^-----BEGIN [A-Z0-9 -]+-----[^-]+-----END [A-Z0-9 -]+-----$/.test(s)) {
    s = s
      .replace(/(-----BEGIN [A-Z0-9 -]+-----)/, '$1\n')
      .replace(/(-----END [A-Z0-9 -]+-----)$/, '\n$1');
  }

  // Validate markers
  const mBegin = s.match(/^-----BEGIN ([A-Z0-9 -]+)-----/m);
  const mEnd = s.match(/-----END ([A-Z0-9 -]+)-----\s*$/m);
  if (mBegin === null || mBegin === undefined || mEnd === null || mEnd === undefined || mBegin[1] !== mEnd[1]) {
    throw new Error(`PEM for ${label} is not valid (BEGIN/END mismatch or missing).`);
  }

  const beginLine = `-----BEGIN ${mBegin[1]}-----`;
  const endLine = `-----END ${mEnd[1]}-----`;

  // Extract body between markers, strip whitespace, re-wrap at 64 chars
  const bodyRaw = s
    .slice(s.indexOf(beginLine) + beginLine.length, s.lastIndexOf(endLine))
    .replace(/[\r\n\s]/g, '');

  if (bodyRaw.length === 0) throw new Error(`PEM for ${label} has empty body.`);

  const bodyWrapped = (bodyRaw.match(/.{1,64}/g) ?? []).join('\n');
  return `${beginLine}\n${bodyWrapped}\n${endLine}\n`;
}

const INITIAL_ENV = cleanEnv(process.env, {
  NODE_ENV: str({ choices: ['Production', 'Development'] }),
  // Set to false if running dev server on local computer instead of AWS
  SERVER_USE_HTTPS: bool(),
  SERVER_HTTPS_KEY: str(),
  SERVER_HTTPS_CERT: str(),
  // HTTPS uses port 443
  SERVER_PORT: num(),

  // DB
  // Prod DB
  DB_PROD_HOST: str(),
  DB_PROD_USER: str(),
  DB_PROD_PASSWORD: str(),
  DB_PROD_DATABASE: str(),
  // Dev DB
  DB_DEV_HOST: str(),
  DB_DEV_USER: str(),
  DB_DEV_PASSWORD: str(),
  DB_DEV_DATABASE: str(),
  // How often the database connections are tested as being connected
  DB_MAINTENANCE_INTERVAL_MS: num(),
  // Maximum number of connections to create in a pool
  DB_GENERAL_POOL_CONN_LIMIT: num(),
  DB_REQUEST_POOL_CONN_LIMIT: num(),
  // Maximum number of connection requests to queue before returning an error (0 for no limit)
  DB_POOL_QUEUE_LIMIT: num(),
  DB_GENERAL_POOL_CONN_MAX_IDLE_MS: num(),
  DB_GENERAL_POOL_CONN_VALIDATION_INTERVAL_MS: num(),
  // How long the database connection can stay idle before being killed
  DB_CONNECTION_WAIT_TIMEOUT_SEC: num(),
  // Time in milliseconds before a connection attempt is abandoned.
  DB_CONNECT_TIMEOUT_MS: num(),
  // Maximum time to allow a single statement to run
  DB_STATEMENT_TIMEOUT_SEC: num(),
  // How long to cache the results of database types
  DB_CACHE_TYPE_TTL_MS: num(),
  // How long to cache the results of apple keys api call
  DB_CACHE_APPLE_KEYS_TTL_MS: num(),

  // App
  APP_BUNDLE_ID: str(),

  // App Store Connect
  ASC_APP_SPECIFIC_SHARED_SECRET: str(),
  ASC_KEY_ID: str(),
  ASC_ISSUER_ID: str(),
  ASC_KEY: str(),

  // Apple Push Notifications
  APN_KEY_ID: str(),
  APN_TEAM_ID: str(),
  APN_KEY: str(),

  // Google Sign In
  GID_CLIENT_ID: str(),
  GID_SERVER_CLIENT_ID: str(),

  // Facebook Login
  /* FB_APP_ID: str(),
  FB_APP_SECRET: str(), */

  // JWT Token Auth
  HOUND_JWT_SECRET: str(),
  HOUND_ACCESS_TOKEN_EXPIRES_IN_SECS: num({ default: 12 * 60 * 60 }),
  HOUND_REFRESH_TOKEN_EXPIRES_IN_SECS: num({ default: 30 * 24 * 60 * 60 }),
});

export const ENV = {
  ...INITIAL_ENV,
  SERVER_HTTPS_KEY: normalizePem(INITIAL_ENV.SERVER_HTTPS_KEY, 'server HTTPS key'),
  SERVER_HTTPS_CERT: normalizePem(INITIAL_ENV.SERVER_HTTPS_CERT, 'server HTTPS cert'),
  ASC_KEY: normalizePem(INITIAL_ENV.ASC_KEY, 'App Store Connect key'),
  APN_KEY: normalizePem(INITIAL_ENV.APN_KEY, 'Apple Push Notifications key'),
};
