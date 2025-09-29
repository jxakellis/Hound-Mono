import express from 'express';
import { addAppVersionToLogRequest } from '../../logging/logRequest.js';
import {
  formatUnknownString, formatNumber,
} from '../../format/formatObject.js';
import { HoundError, ERROR_CODES } from '../../config/errors.js';

import { HTTP_STATUS, SERVER } from '../../config/constants.js';

const VERSION_DELIMITER = '.';
const DECIMAL_RADIX = 10;
const DEFAULT_VERSION_COMPONENT = 0;
const VERSION_GREATER_THAN_MINIMUM = 1;
const VERSION_LESS_THAN_MINIMUM = -1;
const VERSION_EQUAL_TO_MINIMUM = 0;

function parseVersionComponents(version: string): number[] | undefined {
  const sanitizedVersion = version.trim();

  if (sanitizedVersion.length === 0) {
    return undefined;
  }

  const components = sanitizedVersion.split(VERSION_DELIMITER);

  if (components.length === 0) {
    return undefined;
  }

  const parsedComponents = components.map((component) => {
    const sanitizedComponent = component.trim();

    if (sanitizedComponent.length === 0) {
      return Number.NaN;
    }

    const parsed = Number.parseInt(sanitizedComponent, DECIMAL_RADIX);

    return Number.isNaN(parsed) ? Number.NaN : parsed;
  });

  if (parsedComponents.some((component) => Number.isNaN(component))) {
    return undefined;
  }

  return parsedComponents;
}

function compareVersions(version: string, minimumVersion: string): number | undefined {
  const versionComponents = parseVersionComponents(version);
  const minimumVersionComponents = parseVersionComponents(minimumVersion);

  if (versionComponents === undefined || minimumVersionComponents === undefined) {
    return undefined;
  }

  const longestComponentLength = Math.max(versionComponents.length, minimumVersionComponents.length);

  for (let componentIndex = 0; componentIndex < longestComponentLength; componentIndex += 1) {
    const versionComponent = versionComponents[componentIndex] ?? DEFAULT_VERSION_COMPONENT;
    const minimumComponent = minimumVersionComponents[componentIndex] ?? DEFAULT_VERSION_COMPONENT;

    if (versionComponent > minimumComponent) {
      return VERSION_GREATER_THAN_MINIMUM;
    }

    if (versionComponent < minimumComponent) {
      return VERSION_LESS_THAN_MINIMUM;
    }
  }

  return VERSION_EQUAL_TO_MINIMUM;
}

function isVersionAtLeast(version: string, minimumVersion: string): boolean {
  const comparisonResult = compareVersions(version, minimumVersion);

  if (comparisonResult === undefined) {
    return false;
  }

  return comparisonResult >= VERSION_EQUAL_TO_MINIMUM;
}

async function validateAppVersion(req: express.Request, res: express.Response, next: express.NextFunction): Promise<void> {
  try {
    /* cspell: disable-next-line */
    const appVersion = formatUnknownString(req.headers['houndheader-appversion']);

    const minimumCompatibleVersion = SERVER.OLDEST_COMPATIBLE_APP_VERSION_WITH_API;

    if (appVersion === undefined || appVersion === null) {
      throw new HoundError(
        `App version of ${appVersion} is incompatible. Minimum supported version: ${minimumCompatibleVersion}`,
        validateAppVersion,
        ERROR_CODES.GENERAL.APP_VERSION_OUTDATED,
      );
    }

    const requestId = formatNumber(res.locals.hound.requestId);

    // We want to add app version even before its validated
    if (requestId !== undefined && requestId !== null) {
      addAppVersionToLogRequest(requestId, appVersion);
    }

    if (isVersionAtLeast(appVersion, minimumCompatibleVersion) === false) {
      throw new HoundError(
        `App version of ${appVersion} is incompatible. Minimum supported version: ${minimumCompatibleVersion}`,
        validateAppVersion,
        ERROR_CODES.GENERAL.APP_VERSION_OUTDATED,
      );
    }
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error, HTTP_STATUS.UPGRADE_REQUIRED);
  }

  return next();
}

export { validateAppVersion };
