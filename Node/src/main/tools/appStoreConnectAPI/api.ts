import { AppStoreServerAPI, Environment } from 'app-store-server-api';
import { ENV } from '../../config/env.js';

const productionApi = new AppStoreServerAPI(
  ENV.ASC_KEY,
  ENV.ASC_KEY_ID,
  ENV.ASC_ISSUER_ID,
  ENV.APP_BUNDLE_ID,
  Environment.Production,
);

// sometimes we may need to send production api requests from the development server (e.g. TestFlight)
const developmentApi = new AppStoreServerAPI(
  ENV.ASC_KEY,
  ENV.ASC_KEY_ID,
  ENV.ASC_ISSUER_ID,
  ENV.APP_BUNDLE_ID,
  Environment.Sandbox,
);

export { productionApi, developmentApi };
