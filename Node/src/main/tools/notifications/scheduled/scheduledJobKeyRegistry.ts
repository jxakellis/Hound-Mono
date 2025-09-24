import { schedule, getScheduledJobCount } from './schedule.js';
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

type RegisterScheduledJobOptions = {
  runAt?: Date
};

type UnregisterScheduledJobOptions = {
  reason?: string
  jobFound?: boolean
};

type CancelScheduledJobOptions = {
  reason?: string
};

const JOB_KEY_SEGMENT_SEPARATOR = '|';
const JOB_KEY_VALUE_SEPARATOR = '=';

const registeredJobMetadata: Map<string, ScheduledJobKeyMetadata> = new Map();

function formatIdentifierSummary(identifiers: ScheduledJobKeyIdentifiers): string {
  return Object.entries(identifiers)
    .map(([identifierKey, identifierValue]) => `${identifierKey}=${identifierValue}`)
    .join(', ');
}

function formatScheduledJobSummary(metadata: ScheduledJobKeyMetadata): string {
  const identifierSummary = formatIdentifierSummary(metadata.identifiers);

  if (identifierSummary.length === 0) {
    return metadata.subsystem;
  }

  return `${metadata.subsystem} (${identifierSummary})`;
}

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

function registerScheduledJob(
  jobKey: string,
  metadata: ScheduledJobKeyMetadata,
  options?: RegisterScheduledJobOptions,
): void {
  const previouslyRegistered = registeredJobMetadata.has(jobKey);

  registeredJobMetadata.set(jobKey, metadata);

  const runAtSegment = options?.runAt !== undefined ? ` scheduled for ${options.runAt.toISOString()}` : '';
  const replacementSegment = previouslyRegistered === true ? ' (replacing existing registration)' : '';
  const summary = formatScheduledJobSummary(metadata);
  const metadataCount = registeredJobMetadata.size;
  const scheduledJobCount = getScheduledJobCount();

  scheduleLogger.debug(
    `Registered ${summary} as ${jobKey}${runAtSegment}${replacementSegment}. Active metadata entries: ${metadataCount}. Scheduler job count: ${scheduledJobCount}.`,
  );
}

function unregisterScheduledJob(jobKey: string, options?: UnregisterScheduledJobOptions): void {
  const metadata = registeredJobMetadata.get(jobKey);

  registeredJobMetadata.delete(jobKey);

  const summary = metadata !== undefined ? formatScheduledJobSummary(metadata) : jobKey;
  const reasonSegment = options?.reason !== undefined ? ` Reason: ${options.reason}.` : '';
  let jobPresenceSegment = '';

  if (options?.jobFound === true) {
    jobPresenceSegment = ' Scheduled job was active.';
  }
  else if (options?.jobFound === false) {
    jobPresenceSegment = ' No active scheduled job found.';
  }
  const metadataCount = registeredJobMetadata.size;

  if (metadata === undefined) {
    scheduleLogger.debug(
      `Unregister requested for ${jobKey}.${reasonSegment}${jobPresenceSegment} Remaining metadata entries: ${metadataCount}.`,
    );
    return;
  }

  scheduleLogger.debug(
    `Unregistered ${summary} (${jobKey}).${reasonSegment}${jobPresenceSegment} Remaining metadata entries: ${metadataCount}.`,
  );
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

function cancelScheduledJob(jobKey: string, options?: CancelScheduledJobOptions): void {
  const job = schedule.scheduledJobs[jobKey];

  if (job === undefined || job === null) {
    unregisterScheduledJob(jobKey, { reason: options?.reason, jobFound: false });
    return;
  }

  job.cancel();
  unregisterScheduledJob(jobKey, { reason: options?.reason, jobFound: true });
}

function cancelScheduledJobs(criteria: ScheduledJobKeyCriteria, options?: CancelScheduledJobOptions): void {
  getScheduledJobKeys(criteria).forEach((jobKey) => cancelScheduledJob(jobKey, options));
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
  type RegisterScheduledJobOptions,
  type UnregisterScheduledJobOptions,
  type CancelScheduledJobOptions,
  createScheduledJobKey,
  registerScheduledJob,
  unregisterScheduledJob,
  getScheduledJobKeys,
  cancelScheduledJob,
  cancelScheduledJobs,
  formatScheduledJobSummary,
  getScheduledJobMetadata,
};
