
-- Most Recent Surveys
SELECT sfae.surveyFeedbackAppExperienceNumberOfStars as stars,
sfae.surveyFeedbackAppExperienceFeedback as feedback,
sf.surveyFeedbackDate,
sf.surveyFeedbackDeviceMetricAppVersion,
sf.userId
FROM surveyFeedbackAppExperience sfae 
JOIN surveyFeedback sf ON sfae.surveyFeedbackId = sf.surveyFeedbackId
ORDER BY sf.surveyFeedbackDate DESC;



-- Most Recent App Cancelations
SELECT sfcs.surveyFeedbackUserCancellationReason as reason,
sfcs.surveyFeedbackUserCancellationFeedback as feedback,
sf.surveyFeedbackDate,
sf.surveyFeedbackDeviceMetricAppVersion,
sf.userId
FROM surveyFeedbackCancelSubscription sfcs 
JOIN surveyFeedback sf ON sfcs.surveyFeedbackId = sf.surveyFeedbackId 
ORDER BY sf.surveyFeedbackDate DESC;