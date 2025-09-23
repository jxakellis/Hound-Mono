import type { Server as HTTPServer } from 'http';
import { Server as HTTPSServer } from 'https';

import { serverLogger } from '../logging/loggers.js';
import { restoreAlarmNotificationsForAllFamilies } from '../tools/notifications/scheduled/alarm/restoreAlarmNotifications.js';
import { restoreDogBirthdayNotificationsForAllFamilies } from '../tools/notifications/scheduled/birthday/restoreDogBirthdayNotifications.js';
import { verifyDatabasePools } from '../database/databaseConnections.js';
import { ENV } from '../config/env.js';

async function configureServer(server: HTTPServer | HTTPSServer): Promise<NodeJS.Timeout> {
  return new Promise((resolve) => {
    // We can only create an HTTPS server on the AWS instance. Otherwise we create a HTTP server.
    server.listen(ENV.SERVER_PORT, async () => {
      const protocol = server instanceof HTTPSServer ? 'HTTPS' : 'HTTP';
      serverLogger.info(`Running ${protocol} server on port ${ENV.SERVER_PORT}; ${ENV.NODE_ENV} database`);

      await restoreAlarmNotificationsForAllFamilies();
      await restoreDogBirthdayNotificationsForAllFamilies();

      // Invoke this interval every DATABASE_MAINTENANCE_INTERVAL, tests database connections and delete certain things
      const databaseMaintenanceIntervalObject = setInterval(async () => {
        serverLogger.info(`Performing ${ENV.DB_MAINTENANCE_INTERVAL_MS / 1000} second maintenance for ${ENV.NODE_ENV} database`);

        await verifyDatabasePools();
      }, ENV.DB_MAINTENANCE_INTERVAL_MS);

      resolve(databaseMaintenanceIntervalObject);
    });
  });
}

export { configureServer };
