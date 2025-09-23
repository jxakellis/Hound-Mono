/*
 * MOST RECENT APP EXPERIENCE FEEDBACK
 */
SELECT
    sfae.surveyFeedbackAppExperienceNumberOfStars AS 'Rating (Stars)',
    sfae.surveyFeedbackAppExperienceFeedback AS 'Feedback',
    sf.surveyFeedbackDate AS 'Submitted At',
    sf.surveyFeedbackDeviceMetricAppVersion AS 'App Version',
    sf.userId AS 'User Id'
FROM surveyFeedbackAppExperience sfae
INNER JOIN surveyFeedback sf ON sf.surveyFeedbackId = sfae.surveyFeedbackId
WHERE sf.surveyFeedbackType = 'appExperience'
ORDER BY sf.surveyFeedbackDate DESC
LIMIT 100;

/*
 * MOST RECENT SUBSCRIPTION CANCELLATIONS
 */
SELECT
    sfcs.surveyFeedbackUserCancellationReason AS 'Cancellation Reason',
    sfcs.surveyFeedbackUserCancellationFeedback AS 'Feedback',
    sf.surveyFeedbackDate AS 'Submitted At',
    sf.surveyFeedbackDeviceMetricAppVersion AS 'App Version',
    sf.userId AS 'User Id'
FROM surveyFeedbackCancelSubscription sfcs
INNER JOIN surveyFeedback sf ON sf.surveyFeedbackId = sfcs.surveyFeedbackId
WHERE sf.surveyFeedbackType = 'cancelSubscription'
ORDER BY sf.surveyFeedbackDate DESC