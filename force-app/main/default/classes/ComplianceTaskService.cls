/**
 * High Risk path — two responsibilities:
 *   1. publishVerificationEvents: called from the Queueable to fire Verification_Event__e.
 *      Payload contains only the record Id and risk tier (no PII) to comply with DPDP
 *      storage-limitation requirements on the 72-hour event bus retention window.
 *   2. createComplianceTasks: called from the platform event trigger to create the
 *      audit task series for manual review.
 */
public with sharing class ComplianceTaskService {
    private static final String CLASS_NAME = 'ComplianceTaskService';

    private static final List<String> AUDIT_SUBJECTS = new List<String>{
        'Verify NPI with NPPES Registry',
        'Confirm State License Validity',
        'Review Malpractice History',
        'Validate DEA Registration',
        'Confirm Board Certifications'
    };

    public static void publishVerificationEvents(
        List<Provider_Application__c> applications,
        IExceptionLogger logger
    ) {
        List<Verification_Event__e> events = new List<Verification_Event__e>();
        for (Provider_Application__c app : applications) {
            events.add(
                new Verification_Event__e(
                    Provider_Application_Id__c = app.Id,
                    Risk_Tier__c = app.Risk_Tier__c
                )
            );
        }

        List<Database.SaveResult> results = EventBus.publish(events);
        // Log any events that failed to publish without failing the batch
        logger.logException(
            results,
            'ERROR',
            CLASS_NAME,
            'publishVerificationEvents',
            UserInfo.getUserId()
        );
    }

    public static void createComplianceTasks(List<Verification_Event__e> events) {
        if (events == null || events.isEmpty()) {
            return;
        }

        fflib_ISObjectUnitOfWork uow = Application.UnitOfWork.newInstance();

        for (Verification_Event__e evt : events) {
            for (String subject : AUDIT_SUBJECTS) {
                uow.registerNew(
                    new Compliance_Task__c(
                        Subject__c = subject,
                        Provider_Application__c = evt.Provider_Application_Id__c
                    )
                );
            }
        }

        try {
            uow.commitWork();
        } catch (Exception ex) {
            IExceptionLogger logger = Application.newExceptionLogger();
            logger.logException(
                null,
                ex,
                'ERROR',
                CLASS_NAME,
                'createComplianceTasks',
                UserInfo.getUserId()
            );
        }
    }
}