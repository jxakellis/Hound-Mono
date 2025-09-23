import { schedule } from './schedule.js';
import { scheduleLogger } from '../../../logging/loggers.js';

const SCHEDULED_JOB_SUBSYSTEM = {
  ALARM: 'Alarm',
  DOG_BIRTHDAY: 'DogBirthday',
} as const;

type ScheduledJobSubsystem = typeof SCHEDULED_JOB_SUBSYSTEM[keyof typeof SCHEDULED_JOB_SUBSYSTEM];

type ScheduledJobKeyIdentifiers = Record<string, string>;

type ScheduledJobKeyMetadata = {
  subsystem: ScheduledJobSubsystem
  identifiers: ScheduledJobKeyIdentifiers
};

type ScheduledJobKeyCriteria = {
  subsystem?: ScheduledJobSubsystem
  identifiers?: Partial<ScheduledJobKeyIdentifiers>
};

const JOB_KEY_SEGMENT_SEPARATOR = '|';
const JOB_KEY_VALUE_SEPARATOR = '=';

const registeredJobMetadata: Map<string, ScheduledJobKeyMetadata> = new Map();

function encodeSegmentValue(value: string): string {
  return encodeURIComponent(value);
}

function createScheduledJobKey(metadata: ScheduledJobKeyMetadata): string {
  const identifierSegments = Object.entries(metadata.identifiers)
    .filter(([, value]) => value !== undefined && value !== null)
    .map(([key, value]) => `${key}${JOB_KEY_VALUE_SEPARATOR}${encodeSegmentValue(value)}`)
    .sort((left, right) => left.localeCompare(right));

  return [`subsystem${JOB_KEY_VALUE_SEPARATOR}${metadata.subsystem}`, ...identifierSegments].join(JOB_KEY_SEGMENT_SEPARATOR);
}

function registerScheduledJob(jobKey: string, metadata: ScheduledJobKeyMetadata): void {
  registeredJobMetadata.set(jobKey, metadata);
}

function unregisterScheduledJob(jobKey: string): void {
  registeredJobMetadata.delete(jobKey);
}

function jobMetadataMatchesCriteria(
  metadata: ScheduledJobKeyMetadata,
  criteria: ScheduledJobKeyCriteria,
): boolean {
  if (criteria.subsystem !== undefined && metadata.subsystem !== criteria.subsystem) {
    return false;
  }

  if (criteria.identifiers !== undefined) {
    const identifiersMatch = Object.entries(criteria.identifiers)
      .every(([identifierKey, identifierValue]) => (
        identifierValue === undefined || metadata.identifiers[identifierKey] === identifierValue
      ));

    if (identifiersMatch === false) {
      return false;
    }
  }

  return true;
}

function getScheduledJobKeys(criteria: ScheduledJobKeyCriteria): string[] {
  const matches: string[] = [];

  registeredJobMetadata.forEach((metadata, jobKey) => {
    if (jobMetadataMatchesCriteria(metadata, criteria) === true) {
      matches.push(jobKey);
    }
  });

  return matches;
}

function cancelScheduledJob(jobKey: string): void {
  const job = schedule.scheduledJobs[jobKey];

  if (job === undefined || job === null) {
    unregisterScheduledJob(jobKey);
    return;
  }

  scheduleLogger.debug(`Cancelling scheduled job ${jobKey}`);
  job.cancel();
  unregisterScheduledJob(jobKey);
}

function cancelScheduledJobs(criteria: ScheduledJobKeyCriteria): void {
  getScheduledJobKeys(criteria).forEach((jobKey) => cancelScheduledJob(jobKey));
}

function getScheduledJobMetadata(jobKey: string): ScheduledJobKeyMetadata | undefined {
  return registeredJobMetadata.get(jobKey);
}

export {
  SCHEDULED_JOB_SUBSYSTEM,
  type ScheduledJobSubsystem,
  type ScheduledJobKeyIdentifiers,
  type ScheduledJobKeyMetadata,
  type ScheduledJobKeyCriteria,
  createScheduledJobKey,
  registerScheduledJob,
  unregisterScheduledJob,
  getScheduledJobKeys,
  cancelScheduledJob,
  cancelScheduledJobs,
  getScheduledJobMetadata,
};
