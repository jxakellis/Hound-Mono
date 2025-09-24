// for all scheduled items. Cannot create multiple separate schedulers.
import schedule from 'node-schedule';
import events from 'events';
import { LIMIT } from '../../../config/constants.js';

const eventEmitter: typeof events = events.EventEmitter;

eventEmitter.defaultMaxListeners = LIMIT.NUMBER_OF_SCHEDULED_JOBS_ALLOWED;

function getScheduledJobCount(): number {
  return Object.keys(schedule.scheduledJobs).length;
}

function hasSchedulerCapacity(): boolean {
  return getScheduledJobCount() < LIMIT.NUMBER_OF_SCHEDULED_JOBS_ALLOWED;
}

export { schedule, getScheduledJobCount, hasSchedulerCapacity };
