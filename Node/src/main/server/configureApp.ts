import express from 'express';

import { logRequest } from '../logging/logRequest.js';
import { watchdogRouter } from '../../routes/watchdog.js';
import { appStoreServerNotificationsRouter } from '../../routes/appStoreServerNotifications.js';
import { affiliateTransactionsRouter } from '../../routes/affiliateTransactions.js';
import { HoundError, ERROR_CODES } from '../config/errors.js';
import { appRouter } from '../../routes/app/app.js';
import { logServerError } from '../logging/logServerError.js';
import { configureResLocals } from './configureResLocals.js';
import { formatUnknownString } from '../format/formatObject.js';
import { HTTP_STATUS, LENGTH } from '../config/constants.js';

async function validateMethod(req: express.Request, res: express.Response, next: express.NextFunction): Promise<void> {
  const method = formatUnknownString(req.method, LENGTH.REQUEST.METHOD);
  if (method !== 'GET' && method !== 'PATCH' && method !== 'POST' && method !== 'PUT' && method !== 'DELETE') {
    const houndError = new HoundError('method invalid', logRequest, ERROR_CODES.VALUE.INVALID);
    return res.locals.hound.sendFailureResponse(houndError);
  }
  return next();
}

function parseFormData(req: express.Request, res: express.Response, next: express.NextFunction): void {
  express.urlencoded({
    extended: true,
    limit: '4mb',
  })(req, res, (error) => {
    if (error !== null && error !== undefined) {
      const houndError = new HoundError(
        'Unable to parse form data',
        parseFormData,
        ERROR_CODES.GENERAL.PARSE_FORM_DATA_FAILED,
        error,
      );
      return res.locals.hound.sendFailureResponse(houndError);
    }
    return next();
  });
}

function parseJSON(req: express.Request, res: express.Response, next: express.NextFunction): void {
  express.json({
    limit: '4mb',
  })(req, res, (error) => {
    if (error !== null && error !== undefined) {
      const houndError = new HoundError(
        'Unable to parse json',
        parseJSON,
        ERROR_CODES.GENERAL.PARSE_JSON_FAILED,
        error,
      );
      return res.locals.hound.sendFailureResponse(houndError);
    }
    return next();
  });
}

function configureApp(app: express.Application): void {
  app.use(configureResLocals);

  app.use(validateMethod);

  app.use(parseFormData);
  app.use(express.urlencoded({ extended: false }));
  app.use(parseJSON);

  app.use(logRequest);

  app.use('/watchdog', watchdogRouter);
  app.use('/appStoreServerNotifications', appStoreServerNotificationsRouter);
  app.use('/affiliateTransactions', affiliateTransactionsRouter);
  app.use('/app', appRouter);

  app.use(
    '*',
    async (req: express.Request, res: express.Response) => (res.locals.hound.sendFailureResponse(
      new HoundError('Path not found', app.use, ERROR_CODES.VALUE.INVALID),
      HTTP_STATUS.NOT_FOUND,
    )),
  );

  app.use(
    async (
      error: unknown,
      req: express.Request,
      res: express.Response,
      // eslint-disable-next-line @typescript-eslint/no-unused-vars
      _next: express.NextFunction,
    ): Promise<void> => {
      const houndError = error instanceof HoundError
        ? error
        : new HoundError(undefined, configureApp, undefined, error);
      await logServerError(houndError);
      res.locals.hound.sendFailureResponse(houndError);
    },
  );
}

export { configureApp };
