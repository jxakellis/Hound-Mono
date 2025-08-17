// src/config/env.ts
import 'dotenv/config';
import {
  cleanEnv, str, num, bool,
} from 'envalid';

export const ENV = cleanEnv(process.env, {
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
  // How often the database connections are tested as being connected (in milliseconds)
  DB_MAINTENANCE_INTERVAL: num(),
  // Maximum number of connections to create in a pool
  DB_POOL_CONN_LIMIT: num(),
  // Maximum number of connection requests to queue before returning an error (0 for no limit)
  DB_POOL_QUEUE_LIMIT: num(),
  // How long the database connection can stay idle before being killed (in seconds)
  DB_CONNECTION_WAIT_TIMEOUT: num(),
  // Time in milliseconds before a connection attempt is abandoned.
  DB_CONNECT_TIMEOUT_MS: num(),
  // How long to cache the results of database types (in milliseconds)
  DB_CACHE_TYPE_TTL_MS: num(),
  // How long to cache the results of apple keys api call (in ms)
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

  // JWT Token Auth
  HOUND_JWT_SECRET: str(),
});
