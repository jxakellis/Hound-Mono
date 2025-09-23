import { NOTIFICATION } from '../../../config/constants.js';
import { sendNotificationForUser } from './sendNotification.js';

function sendHoundTerminatedNotification(userId: string): void {
  // don't perform any checks as there are too many. we would have to make sure the user has notifications on, has loud notifications on, has an enabled/upcoming reminder, etc.
  // Maximum possible length of message: 30 (raw) + 0 (variable) = 30 (<= ALERT_TITLE_LIMIT)
  const alertTitle = '⚠️ Oops, you terminated Hound!';
  // Maximum possible length of message: 63 (raw) + 0 (variable) = 63 (<= ALERT_BODY_LIMIT)
  const alertBody = 'Your upcoming alarms won\'t ring properly if Hound isn\'t running';
  sendNotificationForUser(userId, NOTIFICATION.CATEGORY.USER.TERMINATE, alertTitle, alertBody, {});
}

export { sendHoundTerminatedNotification };
